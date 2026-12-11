<#
  Real-world battery test. UNPLUG the charger, set brightness ~50%, then run:
    powershell -ExecutionPolicy Bypass -File .\scripts\3-battery-drain.ps1 -Minutes 15
  A healthy 66 Wh battery on light load (browser/video, iGPU) drains roughly 5-8% per 15 min.
  >12% per 15 min on light load = weak battery or dGPU stuck active.
#>
param([int]$Minutes = 15)

function Get-Batt {
    $b = Get-CimInstance Win32_Battery
    $r = $null
    try { $r = (Get-CimInstance -Namespace root\wmi -ClassName BatteryStatus -ErrorAction Stop | Select-Object -First 1) } catch {}
    [pscustomobject]@{ Pct = $b.EstimatedChargeRemaining; OnAC = ($b.BatteryStatus -eq 2); mWh = $r.RemainingCapacity; RateW = if ($r) { [math]::Round($r.DischargeRate/1000,1) } else { $null } }
}
$start = Get-Batt
if ($start.OnAC -or ($start.RateW -eq 0)) { Write-Host 'Charger seems connected. Unplug it and run again.' -ForegroundColor Yellow }
Write-Host "Start: $($start.Pct)%  ($($start.mWh) mWh)  for $Minutes min. Keep using the laptop normally (YouTube in browser is a good load)." -ForegroundColor Cyan
$log = @()
for ($i = 1; $i -le $Minutes; $i++) {
    Start-Sleep -Seconds 60
    $s = Get-Batt
    $log += $s
    Write-Host ("  min {0,2}: {1}%  {2} mWh  draw {3} W" -f $i, $s.Pct, $s.mWh, $s.RateW)
}
$end = $log[-1]
$dropPct = $start.Pct - $end.Pct
$avgW = [math]::Round((($log | Measure-Object RateW -Average).Average), 1)
Write-Host "`nDropped $dropPct% in $Minutes min, average draw $avgW W" -ForegroundColor Green
if ($start.mWh -and $end.mWh -and $start.mWh -gt $end.mWh) {
    $usedWh = ($start.mWh - $end.mWh)/1000
    $estHours = [math]::Round(66 * ($end.Pct/100) / ($usedWh / ($Minutes/60)), 1)
    Write-Host "Estimated runtime on remaining charge at this load: ~$estHours h"
}
Write-Host 'Also watch for: sudden jumps (e.g. 40% -> 10%) or shutdown above 5% = bad cells, even if the report says 100% health.'
