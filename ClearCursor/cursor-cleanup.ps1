# ===================================================================
# Cursor 缓存和历史记录清理脚本
# 适用于 Windows 11
# 创建日期: 2024
# 功能: 清理Cursor编辑器的所有本地缓存、历史记录和临时文件
# ===================================================================

# 设置执行策略和错误处理
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
$ErrorActionPreference = "Continue"

# 颜色输出函数
function Write-ColorText {
    param(
        [string]$Text,
        [string]$Color = "White"
    )
    Write-Host $Text -ForegroundColor $Color
}

# 创建日志文件
$LogFile = "$env:USERPROFILE\Desktop\cursor_cleanup_log.txt"
$Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

function Write-Log {
    param([string]$Message)
    $LogEntry = "[$Timestamp] $Message"
    Add-Content -Path $LogFile -Value $LogEntry
    Write-Host $LogEntry
}

# 脚本开始
Write-ColorText "🔧 Cursor 缓存和历史记录清理工具" "Cyan"
Write-ColorText "=================================" "Cyan"
Write-Log "开始清理 Cursor 缓存和历史记录..."

# 检查 Cursor 是否正在运行
Write-ColorText "🔍 检查 Cursor 进程状态..." "Yellow"
$CursorProcesses = Get-Process -Name "Cursor" -ErrorAction SilentlyContinue

if ($CursorProcesses) {
    Write-ColorText "⚠️  检测到 Cursor 正在运行！" "Red"
    Write-ColorText "请先关闭 Cursor 应用程序，然后按任意键继续..." "Red"
    Read-Host
    
    # 再次检查并强制终止
    $CursorProcesses = Get-Process -Name "Cursor" -ErrorAction SilentlyContinue
    if ($CursorProcesses) {
        Write-ColorText "🔥 强制终止 Cursor 进程..." "Red"
        $CursorProcesses | Stop-Process -Force
        Start-Sleep -Seconds 2
        Write-Log "已强制终止 Cursor 进程"
    }
} else {
    Write-ColorText "✅ Cursor 进程未运行，可以安全清理" "Green"
}

# 定义需要清理的目录路径
$CleanupPaths = @{
    "用户数据目录" = "$env:APPDATA\Cursor"
    "本地缓存目录" = "$env:LOCALAPPDATA\Cursor"
    "临时文件目录" = "$env:TEMP\Cursor"
}

# 定义需要清理的子目录和文件
$TargetItems = @(
    # 用户数据相关
    "User Data\Default\History",
    "User Data\Default\Local Storage",
    "User Data\Default\Session Storage",
    "User Data\Default\IndexedDB",
    "User Data\Default\databases",
    "User Data\Default\Local Extension Settings",
    "User Data\Default\Sync Extension Settings",
    "User Data\Default\Web Data",
    "User Data\Default\Cookies",
    "User Data\Default\Login Data",
    "User Data\Default\Top Sites",
    "User Data\Default\Visited Links",
    "User Data\Default\Favicons",
    "User Data\Default\Shortcuts",
    
    # 缓存相关
    "User Data\Default\Cache",
    "User Data\Default\Code Cache",
    "User Data\Default\GPUCache",
    "User Data\Default\DawnCache",
    "User Data\ShaderCache",
    
    # 日志和崩溃报告
    "logs",
    "User Data\CrashPad",
    "User Data\Crashpad",
    
    # AI聊天和对话历史
    "conversations",
    "chat-history",
    "ai-cache",
    "User Data\Default\AI Cache",
    
    # 工作区和项目历史
    "workspaces",
    "recent-files",
    "project-history",
    "User Data\Default\Preferences",
    "User Data\Default\Secure Preferences"
)

# 备份重要配置（可选）
Write-ColorText "💾 是否需要备份配置文件？(y/n)" "Yellow"
$BackupChoice = Read-Host
if ($BackupChoice -eq "y" -or $BackupChoice -eq "Y") {
    $BackupDir = "$env:USERPROFILE\Desktop\Cursor_Backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
    
    # 备份配置文件
    $ConfigFiles = @(
        "$env:APPDATA\Cursor\User Data\Default\Preferences",
        "$env:APPDATA\Cursor\User Data\Default\Keybindings",
        "$env:APPDATA\Cursor\User Data\Default\Extensions"
    )
    
    foreach ($ConfigFile in $ConfigFiles) {
        if (Test-Path $ConfigFile) {
            Copy-Item -Path $ConfigFile -Destination $BackupDir -Recurse -Force -ErrorAction SilentlyContinue
            Write-Log "已备份: $ConfigFile"
        }
    }
    Write-ColorText "✅ 配置文件已备份到: $BackupDir" "Green"
}

# 开始清理过程
Write-ColorText "🧹 开始清理缓存和历史记录..." "Cyan"
$CleanedItems = 0
$TotalSize = 0

foreach ($PathType in $CleanupPaths.Keys) {
    $BasePath = $CleanupPaths[$PathType]
    Write-ColorText "📁 正在清理: $PathType ($BasePath)" "Yellow"
    
    if (Test-Path $BasePath) {
        foreach ($Item in $TargetItems) {
            $FullPath = Join-Path $BasePath $Item
            if (Test-Path $FullPath) {
                try {
                    # 计算文件大小
                    $Size = (Get-ChildItem -Path $FullPath -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
                    if ($Size) {
                        $TotalSize += $Size
                        $SizeMB = [math]::Round($Size / 1MB, 2)
                        Write-ColorText "  🗑️  删除: $Item ($SizeMB MB)" "Gray"
                    }
                    
                    # 删除文件或目录
                    Remove-Item -Path $FullPath -Recurse -Force -ErrorAction SilentlyContinue
                    $CleanedItems++
                    Write-Log "已删除: $FullPath"
                } catch {
                    Write-Log "删除失败: $FullPath - 错误: $($_.Exception.Message)"
                }
            }
        }
    } else {
        Write-ColorText "  ⚠️  路径不存在: $BasePath" "Yellow"
    }
}

# 清理Windows临时文件中的Cursor相关文件
Write-ColorText "🔄 清理系统临时文件..." "Yellow"
$TempPaths = @(
    "$env:TEMP\Cursor*",
    "$env:TEMP\cursor*",
    "$env:LOCALAPPDATA\Temp\Cursor*"
)

foreach ($TempPath in $TempPaths) {
    $TempItems = Get-ChildItem -Path $TempPath -ErrorAction SilentlyContinue
    foreach ($TempItem in $TempItems) {
        try {
            Remove-Item -Path $TempItem.FullName -Recurse -Force -ErrorAction SilentlyContinue
            Write-Log "已删除临时文件: $($TempItem.FullName)"
            $CleanedItems++
        } catch {
            Write-Log "删除临时文件失败: $($TempItem.FullName)"
        }
    }
}

# 清理注册表相关项（可选）
Write-ColorText "🔧 是否清理注册表相关项？(y/n)" "Yellow"
$RegChoice = Read-Host
if ($RegChoice -eq "y" -or $RegChoice -eq "Y") {
    $RegPaths = @(
        "HKCU:\Software\Cursor",
        "HKLM:\Software\Cursor"
    )
    
    foreach ($RegPath in $RegPaths) {
        if (Test-Path $RegPath) {
            try {
                Remove-Item -Path $RegPath -Recurse -Force -ErrorAction SilentlyContinue
                Write-Log "已删除注册表项: $RegPath"
            } catch {
                Write-Log "删除注册表项失败: $RegPath"
            }
        }
    }
}

# 清理完成统计
Write-ColorText "=================================" "Cyan"
Write-ColorText "🎉 清理完成！" "Green"
Write-ColorText "📊 清理统计:" "Cyan"
Write-ColorText "  - 清理项目数: $CleanedItems" "White"
Write-ColorText "  - 释放空间: $([math]::Round($TotalSize / 1MB, 2)) MB" "White"
Write-ColorText "  - 日志文件: $LogFile" "White"

# 提供重启建议
Write-ColorText "💡 建议重启 Cursor 以确保清理生效" "Yellow"
Write-ColorText "⚠️  注意: 清理后首次启动可能需要重新配置某些设置" "Yellow"

Write-Log "清理完成 - 共处理 $CleanedItems 个项目，释放 $([math]::Round($TotalSize / 1MB, 2)) MB 空间"

# 询问是否立即启动Cursor
Write-ColorText "🚀 是否立即启动 Cursor？(y/n)" "Yellow"
$LaunchChoice = Read-Host
if ($LaunchChoice -eq "y" -or $LaunchChoice -eq "Y") {
    try {
        Start-Process "Cursor" -ErrorAction SilentlyContinue
        Write-ColorText "✅ Cursor 已启动" "Green"
    } catch {
        Write-ColorText "❌ 无法启动 Cursor，请手动打开" "Red"
    }
}

Write-ColorText "🔒 脚本执行完成！按任意键退出..." "Cyan"
Read-Host 