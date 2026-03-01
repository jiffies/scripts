# reboot_reason.ps1 (robust)
param(
  [int]$Days = 3
)

$start = (Get-Date).AddDays(-$Days)

$filters = @(
  @{ LogName='System'; Id=1074; StartTime=$start }, # 计划内重启
  @{ LogName='System'; Id=41;   StartTime=$start }, # Kernel-Power
  @{ LogName='System'; Id=6008; StartTime=$start }, # 非正常关机
  @{ LogName='System'; ProviderName='Microsoft-Windows-Kernel-Boot'; StartTime=$start },
  @{ LogName='System'; ProviderName='Microsoft-Windows-Kernel-General'; StartTime=$start },
  @{ LogName='System'; ProviderName='Microsoft-Windows-WindowsUpdateClient'; StartTime=$start },
  @{ LogName='System'; ProviderName='Microsoft-Windows-WHEA-Logger'; StartTime=$start },
  @{ LogName='System'; ProviderName='HAL'; StartTime=$start }
)

$events = foreach ($f in $filters) {
  try { Get-WinEvent -FilterHashtable $f -ErrorAction Stop }
  catch { @() }
}

if (-not $events) {
  Write-Host "过去 $Days 天未抓到相关系统事件。可尝试 -Days 7。" -ForegroundColor Yellow
  exit
}

$events = $events | Sort-Object TimeCreated -Descending

$anchor = $events | Where-Object { $_.Id -in 1074,41,6008 } | Select-Object -First 1
if (-not $anchor) {
  Write-Host "找到相关事件，但没有 1074/41/6008 锚点。输出最近日志。" -ForegroundColor Yellow
  $events | Select-Object -First 40 TimeCreated,Id,LevelDisplayName,ProviderName | Format-Table -AutoSize
  exit
}

$anchorTime = $anchor.TimeCreated
$windowStart = $anchorTime.AddMinutes(-15)
$windowEnd   = $anchorTime.AddMinutes(15)

$near = $events |
  Where-Object { $_.TimeCreated -ge $windowStart -and $_.TimeCreated -le $windowEnd } |
  Sort-Object TimeCreated

$reason = "未知"
$evidence = @()

$hasWU = ($near | Where-Object { $_.ProviderName -eq "Microsoft-Windows-WindowsUpdateClient" } | Select-Object -First 1) -ne $null
$hasWHEA = ($near | Where-Object { $_.ProviderName -eq "Microsoft-Windows-WHEA-Logger" } | Select-Object -First 1) -ne $null
$hasHAL  = ($near | Where-Object { $_.ProviderName -eq "HAL" } | Select-Object -First 1) -ne $null

if ($anchor.Id -eq 1074) {
  if ($hasWU) {
    $reason = "Windows 更新触发的计划内重启（1074）"
  } else {
    $reason = "计划内重启（1074：进程/系统触发）"
  }
  $evidence += $anchor.Message
}
elseif ($anchor.Id -eq 41 -or $anchor.Id -eq 6008) {
  if ($hasWHEA) {
    $reason = "疑似硬件纠错/硬件不稳定导致的异常重启（41/6008 + WHEA）"
  } else {
    $reason = "非正常关机/断电/死机导致的重启（41/6008）"
  }
  $evidence += $anchor.Message
}

if ($hasHAL) {
  $halMsg = ($near | Where-Object { $_.ProviderName -eq "HAL" } | Select-Object -First 1).Message
  if ($halMsg) { $evidence += ("[提示] 同时间窗口出现 HAL 事件： " + ($halMsg -replace "`r`n"," ")) }
}

Write-Host "========== 最近一次重启归因 ==========" -ForegroundColor Cyan
Write-Host ("锚点时间: {0}" -f $anchorTime) -ForegroundColor Cyan
Write-Host ("锚点事件: Id={0} Provider={1}" -f $anchor.Id, $anchor.ProviderName) -ForegroundColor Cyan
Write-Host ("结论: {0}" -f $reason) -ForegroundColor Green

Write-Host "`n--- 关键证据（节选）---" -ForegroundColor Cyan
$evidence | Select-Object -First 10 | ForEach-Object { Write-Host ("- " + ($_ -replace "`r`n"," ")) }

Write-Host "`n--- 重启前后±15分钟事件列表 ---" -ForegroundColor Cyan
$near | Select-Object TimeCreated,Id,LevelDisplayName,ProviderName | Format-Table -AutoSize

Write-Host "`n--- 最近40条相关日志（便于排查）---" -ForegroundColor Cyan
$events | Select-Object -First 40 TimeCreated,Id,LevelDisplayName,ProviderName | Format-Table -AutoSize