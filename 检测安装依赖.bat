@echo off
chcp 936 >nul
cd /d "%~dp0"
title 检测并安装 Python 依赖

echo ============================================
echo   检测 Python 与依赖
echo ============================================
echo.

echo 检测 Python...
python -c "import sys; print('      Python', sys.version.split()[0])"
if errorlevel 1 (
    echo.
    echo [错误] 未检测到 Python, 请先安装 Python 3.8+ 并加入 PATH
    echo.
    pause
    exit /b 1
)

echo 检测依赖 (keystone-engine, pyserial)...
python -c "import keystone, serial" >nul 2>&1
if not errorlevel 1 (
    echo      依赖已安装, 无需操作
    echo.
    pause
    exit /b 0
)

echo.
echo [提示] 缺少依赖, 正在自动安装...
python -m pip install keystone-engine pyserial
if errorlevel 1 (
    echo.
    echo [错误] 依赖安装失败, 请手动执行:
    echo   python -m pip install keystone-engine pyserial
    echo.
    pause
    exit /b 1
)
echo.
echo ============================================
echo   依赖已安装完成
echo   请关闭本窗口后重新运行 一键解锁.bat / 一键回锁.bat
echo ============================================
pause
exit /b 0
