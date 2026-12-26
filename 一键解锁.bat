@echo off
chcp 936 >nul
cd /d "%~dp0"
title OPPO A57 解锁Bootloader V2

echo ============================================
echo   OPPO A57 (A572016) 解锁Bootloader工具
echo ============================================
echo.
echo   前提: 手机进 9008 (QDLoader), 只识别到一个 COM 口
echo   脚本会自动通过 Sahara 上传 firehose loader
echo.

python -c "import serial.tools.list_ports as p; xs=[x for x in p.comports() if x.vid==0x05c6 and x.pid==0x9008]; print('9008 端口:', [x.device for x in xs] or '未检测到'); exit(0 if len(xs)==1 else 1)"
if errorlevel 1 (
    echo.
    echo [错误] 未检测到恰好一个 9008 端口, 请检查手机是否进 EDL
    echo.
    pause
    exit /b 1
)

echo.
echo [提示] 按 Ctrl+C 可随时中断
echo.
python scripts\run_unlock_ace.py

echo.
echo ============================================
echo   运行结束，按任意键退出
echo ============================================
pause >nul
exit /b 1
