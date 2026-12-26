"""A57 firehose peek/poke 原语。

关键: request() 不做 reset_input_buffer —— Windows 下 PurgeComm 在端口状态
切换时会抛 GetOverlappedResult/PermissionError。
"""
import os, re, time, serial
from serial.tools import list_ports

def find_9008():
    ports=[p for p in list_ports.comports() if p.vid==0x05c6 and p.pid==0x9008]
    if len(ports)!=1:
        raise RuntimeError(f'需要恰好一台 9008 设备, 当前 {len(ports)} 台')
    p=ports[0]
    want=os.environ.get('A57_TARGET_USB_LOCATION')
    if want and p.location!=want:
        raise RuntimeError(f'USB 位置改变: 期望 {want}, 实际 {p.location}')
    return p

class Firehose:
    def __init__(self, port):
        self.port=serial.Serial(port,115200,timeout=0.1,write_timeout=2)
        self.transcript=bytearray()
    def __enter__(self): return self
    def __exit__(self,*a):
        try: self.port.close()
        except Exception: pass
    def request(self, tag, timeout=6.0):
        xml=('<?xml version="1.0"?><data>'+tag+'</data>').encode()
        self.transcript.extend(b'\nHOST: '+xml+b'\n')
        self.port.write(xml)
        self.port.flush()
        reply=bytearray()
        deadline=time.monotonic()+timeout
        while time.monotonic()<deadline:
            reply.extend(self.port.read(self.port.in_waiting or 1))
            if b'<response value="ACK"' in bytes(reply) or b'<response value="NAK"' in bytes(reply):
                break
        self.transcript.extend(reply)
        if b'<response value="ACK"' not in bytes(reply):
            raise RuntimeError('No ACK: '+bytes(reply).decode(errors='replace'))
        return bytes(reply)
    def nop(self):
        return self.request('<nop />')
    def poke(self, addr, data_or_val):
        if isinstance(data_or_val,int):
            n=max(1,(data_or_val.bit_length()+7)//8)
            n=((n+3)//4)*4
            val=data_or_val
        else:
            data=bytes(data_or_val); n=len(data); val=int.from_bytes(data,'little')
        return self.request(f'<poke address64="0x{addr:x}" SizeInBytes="{n}" value="0x{val:x}" />')
    def poke_bytes(self, addr, data):
        data=bytes(data)
        for off in range(0,len(data),8):
            chunk=data[off:off+8]
            val=int.from_bytes(chunk,'little')
            self.request(f'<poke address64="0x{addr+off:x}" SizeInBytes="{len(chunk)}" value="0x{val:x}" />')
    def peek(self, addr, size=4):
        r=self.request(f'<peek address64="0x{addr:x}" SizeInBytes="{size}" />')
        data=bytearray()
        for v in re.findall(rb'<log\s+value="([^"]*)"',r):
            if re.fullmatch(rb'(?:\s*0x[0-9a-fA-F]{2}\s*)+',v):
                data.extend(int(x,16) for x in re.findall(rb'0x([0-9a-fA-F]{2})',v))
        if len(data)<size:
            raise RuntimeError(f'peek 长度不足: 期望 {size}, 得到 {len(data)}')
        return bytes(data[:size])
    def peek32(self, addr):
        return int.from_bytes(self.peek(addr,4),'little')
