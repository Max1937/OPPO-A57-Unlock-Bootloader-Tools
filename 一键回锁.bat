@echo off
chcp 936 >nul
cd /d "%~dp0"
title OPPO A57 回锁Bootloader V2

echo ============================================
echo   OPPO A57 (A572016) 回锁Bootloader工具
echo ============================================
echo.
echo   前提: 手机进 9008 (QDLoader), 只识别到一个 COM 口
echo   脚本会自动通过 Sahara 上传 firehose loader
echo.
echo   前提: 手机进 9008 (QDLoader)
echo.

python -c "import serial.tools.list_ports as p; xs=[x for x in p.comports() if x.vid==0x05c6 and x.pid==0x9008]; print('9008 端口:', [x.device for x in xs] or '未检测到'); exit(0 if len(xs)==1 else 1)"
if errorlevel 1 (
    echo.
    echo [错误] 未检测到恰好一个 9008 端口
    echo.
    pause
    exit /b 1
)

echo.
python scripts\run_unlock_ace.py --relock

echo.
echo ============================================
echo   回锁结束, 可重启验证 DEVICE STATE
echo ============================================
pause
