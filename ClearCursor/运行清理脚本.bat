@echo off
chcp 65001 > nul
title Cursor 缓存清理工具

echo.
echo ========================================
echo    Cursor 缓存和历史记录清理工具
echo ========================================
echo.
echo 🔧 正在启动清理脚本...
echo.

REM 检查PowerShell是否可用
powershell -Command "Get-ExecutionPolicy" > nul 2>&1
if errorlevel 1 (
    echo ❌ 错误: 无法运行PowerShell
    echo 请确保您的系统支持PowerShell
    pause
    exit /b 1
)

REM 设置执行策略并运行脚本
echo 🚀 正在运行清理脚本...
powershell -ExecutionPolicy Bypass -File "cursor-cleanup.ps1"

REM 检查脚本执行结果
if errorlevel 1 (
    echo.
    echo ❌ 脚本执行过程中出现错误
    echo 请查看日志文件了解详情
) else (
    echo.
    echo ✅ 脚本执行完成
)

echo.
echo 按任意键退出...
pause > nul 