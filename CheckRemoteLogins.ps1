# 定义事件ID
$eventID = 4624

# 获取3天内的登录事件
$startTime = (Get-Date).AddDays(-3)  # 3天前的时间
$events = Get-WinEvent -FilterHashtable @{
    LogName = 'Security'
    ID = $eventID
    StartTime = $startTime
}

# 初始化结果数组
$loginResults = @()

# 遍历事件
foreach ($event in $events) {
    $loginType = $event.Properties[8].Value
    $userName = $event.Properties[5].Value
    $timeCreated = $event.TimeCreated
    $ipAddress = $event.Properties[18].Value

    # 只处理有远程IP地址的登录事件
    if ($ipAddress -ne "-" -and $ipAddress -ne "") {
        # 判断登录类型
        switch ($loginType) {
            2 { $loginTypeName = "本地登录" }
            5 { $loginTypeName = "服务登录" }  # 跳过服务登录
            7 { $loginTypeName = "解锁屏幕" }
            10 { $loginTypeName = "远程登录 (RDP)" }
            default { $loginTypeName = "其他登录 (类型 $loginType)" }
        }

        # 添加到结果数组
        $loginResults += [PSCustomObject]@{
            TimeCreated = $timeCreated
            LoginType   = $loginTypeName
            UserName    = $userName
            IPAddress   = $ipAddress
        }
    }
}

# 打印结果
if ($loginResults.Count -eq 0) {
    Write-Host "过去3天内没有包含远程IP地址的登录记录。"
} else {
    $loginResults | Format-Table -AutoSize
}

# 暂停脚本，等待用户按任意键退出
Write-Host "按任意键退出..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")