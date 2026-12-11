<#
  Used-laptop inspection report (Windows PowerShell 5.1+, no internet needed)
  Run as Administrator for complete results:
    powershell -ExecutionPolicy Bypass -File .\scripts\1-system-report.ps1
  Output: .\report-<timestamp>\  (open REPORT.txt first)
#>

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$out = Join-Path $root "report-$stamp"
New-Item -ItemType Directory -Force -Path $out | Out-Null
$report = Join-Path $out 'REPORT.txt'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

$script:flags = New-Object System.Collections.ArrayList
function Add-Flag($level, $msg) { [void]$script:flags.Add("[$level] $msg") }
function W($text) { $text | Out-File -FilePath $report -Append -Encoding utf8; Write-Host $text }
function Section($name) { W ''; W ('=' * 70); W "  $name"; W ('=' * 70) }
function Dump($obj) { ($obj | Format-List | Out-String -Width 200).Trim() | ForEach-Object { W $_ } }

W "USED LAPTOP INSPECTION REPORT  -  $(Get-Date)"
W "Running as Administrator: $isAdmin"
if (-not $isAdmin) { Add-Flag 'WARN' 'Not run as Administrator - some checks (SMART, event logs) may be incomplete. Re-run via RUN-ME.bat.' }

# ---------------------------------------------------------------- identity
Section '1. IDENTITY  (match serial with the sticker under the laptop + bill/box)'
$cs   = Get-CimInstance Win32_ComputerSystem
$bios = Get-CimInstance Win32_BIOS
$bb   = Get-CimInstance Win32_BaseBoard
$csp  = Get-CimInstance Win32_ComputerSystemProduct
W "Manufacturer      : $($cs.Manufacturer)"
W "Model             : $($cs.Model)"
W "Product (SKU)     : $($csp.Name)"
W "Serial (BIOS)     : $($bios.SerialNumber)"
W "Baseboard         : $($bb.Manufacturer) $($bb.Product)  SN: $($bb.SerialNumber)"
W "BIOS version      : $($bios.SMBIOSBIOSVersion)   date: $($bios.ReleaseDate)"
if ($cs.Model -notmatch 'G512') { Add-Flag 'FAIL' "Model reported as '$($cs.Model)' - listing says ROG Strix G15 G512LV. Ask why." }
if ([string]::IsNullOrWhiteSpace($bios.SerialNumber) -or $bios.SerialNumber -match 'To be filled|Default|0123456789') {
    Add-Flag 'FAIL' 'BIOS serial number is blank/generic - motherboard may have been replaced. Big red flag.'
}

# ---------------------------------------------------------------- CPU
Section '2. CPU  (expect Intel Core i7-10750H, 6 cores / 12 threads)'
$cpu = Get-CimInstance Win32_Processor
W "Name              : $($cpu.Name.Trim())"
W "Cores / Threads   : $($cpu.NumberOfCores) / $($cpu.NumberOfLogicalProcessors)"
W "Max clock (MHz)   : $($cpu.MaxClockSpeed)"
if ($cpu.Name -notmatch '10750H') { Add-Flag 'FAIL' "CPU is '$($cpu.Name.Trim())', not i7-10750H." }
if ($cpu.NumberOfCores -ne 6 -or $cpu.NumberOfLogicalProcessors -ne 12) { Add-Flag 'FAIL' 'CPU core/thread count is not 6/12.' }

# ---------------------------------------------------------------- GPU
Section '3. GPU  (expect NVIDIA GeForce RTX 2060 6GB + Intel UHD integrated)'
$gpus = Get-CimInstance Win32_VideoController
foreach ($g in $gpus) {
    W "- $($g.Name)  | driver $($g.DriverVersion) | status $($g.Status) | $($g.CurrentHorizontalResolution)x$($g.CurrentVerticalResolution) @ $($g.CurrentRefreshRate)Hz (max $($g.MaxRefreshRate)Hz)"
}
if (-not ($gpus | Where-Object { $_.Name -match 'RTX 2060' })) { Add-Flag 'FAIL' 'RTX 2060 not detected by Windows. Check Device Manager / driver. Do not buy until it shows.' }
$smi = Get-Command nvidia-smi -ErrorAction SilentlyContinue
if (-not $smi) { $p = 'C:\Windows\System32\nvidia-smi.exe'; if (Test-Path $p) { $smi = $p } }
if ($smi) {
    W ''
    W 'nvidia-smi:'
    & $smi --query-gpu=name,memory.total,driver_version,temperature.gpu,power.limit,pcie.link.gen.max,pcie.link.width.max,vbios_version --format=csv 2>&1 | ForEach-Object { W "  $_" }
    $mem = (& $smi --query-gpu=memory.total --format=csv,noheader,nounits 2>$null | Select-Object -First 1)
    if ($mem -and [int]$mem -lt 5800) { Add-Flag 'FAIL' "GPU VRAM reports $mem MiB - RTX 2060 should be 6144 MiB." }
} else { Add-Flag 'WARN' 'nvidia-smi not found - NVIDIA driver may be missing. Install driver / use GPU-Z to verify.' }
$maxHz = ($gpus | Measure-Object -Property MaxRefreshRate -Maximum).Maximum
if ($maxHz -and $maxHz -lt 200) { Add-Flag 'INFO' "WMI reports max refresh ${maxHz}Hz (often wrong on Optimus laptops) - confirm 240Hz in Settings > Display > Advanced display." }

# ---------------------------------------------------------------- RAM
Section '4. RAM  (expect 16 GB, DDR4-2933, ideally 2 x 8 GB dual-channel)'
$ram = Get-CimInstance Win32_PhysicalMemory
$totalGB = [math]::Round(($ram | Measure-Object Capacity -Sum).Sum / 1GB, 1)
foreach ($m in $ram) {
    W ("- Slot {0,-12} {1,5} GB  {2} MHz  {3} {4}" -f $m.DeviceLocator, [math]::Round($m.Capacity/1GB), $m.Speed, $m.Manufacturer, $m.PartNumber)
}
W "Total             : $totalGB GB in $($ram.Count) stick(s)"
if ($totalGB -lt 15.5) { Add-Flag 'FAIL' "Only $totalGB GB RAM installed - listing says 16 GB." }
if ($ram.Count -eq 1) { Add-Flag 'INFO' 'Single RAM stick = single-channel. Gaming FPS can be 10-20% lower. Use as negotiation point.' }

# ---------------------------------------------------------------- Storage + SMART
Section '5. STORAGE + HEALTH  (expect ~1 TB NVMe SSD)'
$pd = Get-PhysicalDisk
foreach ($d in $pd) {
    W ("- {0} | {1} | {2} GB | health: {3} | status: {4}" -f $d.FriendlyName, $d.MediaType, [math]::Round($d.Size/1GB), $d.HealthStatus, $d.OperationalStatus)
    if ($d.HealthStatus -ne 'Healthy') { Add-Flag 'FAIL' "Disk '$($d.FriendlyName)' health = $($d.HealthStatus)." }
    try {
        $rc = $d | Get-StorageReliabilityCounter -ErrorAction Stop
        W ("    wear %: {0} | power-on hours: {1} | temp C: {2} | read errors: {3} | write errors: {4}" -f $rc.Wear, $rc.PowerOnHours, $rc.Temperature, $rc.ReadErrorsTotal, $rc.WriteErrorsTotal)
        if ($rc.Wear -ge 20) { Add-Flag 'WARN' "SSD wear is $($rc.Wear)% used." }
        if ($rc.ReadErrorsUncorrected -gt 0 -or $rc.WriteErrorsUncorrected -gt 0) { Add-Flag 'FAIL' 'SSD has uncorrected read/write errors.' }
        if ($rc.PowerOnHours -gt 15000) { Add-Flag 'INFO' "SSD power-on hours $($rc.PowerOnHours) (heavy use, ~$([math]::Round($rc.PowerOnHours/24)) days on)." }
    } catch { W '    (reliability counters unavailable - use CrystalDiskInfo)' }
}
$totalDisk = [math]::Round((($pd | Measure-Object Size -Sum).Sum)/1GB)
if ($totalDisk -lt 900) { Add-Flag 'FAIL' "Total storage only $totalDisk GB - listing says 1 TB SSD." }
W ''
Get-Volume | Where-Object DriveLetter | ForEach-Object {
    W ("  Volume {0}: {1} {2} GB free of {3} GB" -f $_.DriveLetter, $_.FileSystem, [math]::Round($_.SizeRemaining/1GB), [math]::Round($_.Size/1GB))
}

# ---------------------------------------------------------------- Battery
Section '6. BATTERY  (design 66,000 mWh for G512LV)'
$batt = Get-CimInstance Win32_Battery
if ($batt) {
    W "Charge now        : $($batt.EstimatedChargeRemaining)%   status code: $($batt.BatteryStatus) (2 = on AC)"
    try {
        $full = (Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction Stop | Select-Object -First 1).FullChargedCapacity
        $des  = (Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction Stop | Select-Object -First 1).DesignedCapacity
        $cyc  = (Get-CimInstance -Namespace root\wmi -ClassName BatteryCycleCount -ErrorAction SilentlyContinue | Select-Object -First 1).CycleCount
        if ($des -gt 0) {
            $hp = [math]::Round(100 * $full / $des, 1)
            W "Design capacity   : $des mWh"
            W "Full charge cap.  : $full mWh"
            W "Battery health    : $hp %"
            W "Cycle count       : $cyc"
            if ($hp -lt 70) { Add-Flag 'FAIL' "Battery health $hp% - needs replacement soon (~Rs 3-5k). Negotiate." }
            elseif ($hp -lt 85) { Add-Flag 'WARN' "Battery health $hp%." }
            if ($hp -ge 99.5 -and $cyc -gt 50) { Add-Flag 'INFO' "Full charge = design capacity at $cyc cycles. Possible on ASUS (calibration) but verify with the 15-min drain test, not just the report." }
        }
    } catch { W '  (WMI battery classes unavailable)' }
} else { Add-Flag 'FAIL' 'No battery detected!' }
if ($isAdmin) {
    powercfg /batteryreport /output (Join-Path $out 'battery-report.html') | Out-Null
    W "Full battery report: battery-report.html"
    powercfg /energy /duration 20 /output (Join-Path $out 'energy-report.html') | Out-Null
    W "Power efficiency report: energy-report.html"
}

# ---------------------------------------------------------------- Display
Section '7. DISPLAY'
try {
    Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorID -ErrorAction Stop | ForEach-Object {
        $mf = -join ($_.ManufacturerName | Where-Object { $_ -ne 0 } | ForEach-Object { [char]$_ })
        $nm = -join ($_.UserFriendlyName | Where-Object { $_ -ne 0 } | ForEach-Object { [char]$_ })
        $pc = -join ($_.ProductCodeID   | Where-Object { $_ -ne 0 } | ForEach-Object { [char]$_ })
        W "Panel: maker=$mf name=$nm product=$pc  (Google this code to confirm 240Hz panel)"
    }
} catch {}

# ---------------------------------------------------------------- Windows
Section '8. WINDOWS / LICENSE / ACCOUNTS'
$os = Get-CimInstance Win32_OperatingSystem
W "OS                : $($os.Caption) $($os.Version)  build $($os.BuildNumber)"
W "Installed on      : $($os.InstallDate)"
W "Last boot         : $($os.LastBootUpTime)"
$lic = Get-CimInstance SoftwareLicensingProduct -Filter "PartialProductKey IS NOT NULL AND Name LIKE 'Windows%'" -ErrorAction SilentlyContinue | Select-Object -First 1
if ($lic) {
    $ls = @{0='Unlicensed';1='Licensed';2='OOB Grace';3='OOT Grace';4='Non-Genuine Grace';5='Notification';6='Extended Grace'}[[int]$lic.LicenseStatus]
    W "Windows license   : $ls  ($($lic.Description))"
    if ($lic.LicenseStatus -ne 1) { Add-Flag 'WARN' "Windows not activated ($ls). Laptop shipped with genuine Win10/11 Home OEM key - a clean reinstall should auto-activate." }
}
$oem = (Get-CimInstance SoftwareLicensingService).OA3xOriginalProductKey
W "OEM key in BIOS   : $(if ($oem) { 'present (genuine digital license embedded)' } else { 'not found' })"
W 'Local users:'
Get-LocalUser | Where-Object Enabled | ForEach-Object { W "  - $($_.Name)  (last logon: $($_.LastLogon))" }
W 'BitLocker:'
try { Get-BitLockerVolume -ErrorAction Stop | ForEach-Object { W "  $($_.MountPoint) $($_.ProtectionStatus) $($_.VolumeStatus)" } } catch { W '  (needs admin)' }
$tpm = Get-CimInstance -Namespace root\cimv2\security\microsofttpm -ClassName Win32_Tpm -ErrorAction SilentlyContinue
W "TPM               : $(if ($tpm) { "present, enabled=$($tpm.IsEnabled_InitialValue)" } else { 'n/a' })"
try { W "Secure Boot       : $(Confirm-SecureBootUEFI -ErrorAction Stop)" } catch { W 'Secure Boot       : unknown' }

# ---------------------------------------------------------------- Event logs
Section '9. CRASH / HARDWARE ERROR HISTORY (last 90 days)'
$since = (Get-Date).AddDays(-90)
function Count-Events($log, $ids, $provider) {
    $f = @{ LogName = $log; StartTime = $since }
    if ($ids) { $f.Id = $ids }
    if ($provider) { $f.ProviderName = $provider }
    try { @(Get-WinEvent -FilterHashtable $f -ErrorAction Stop) } catch { @() }
}
$whea  = Count-Events 'System' $null 'Microsoft-Windows-WHEA-Logger'
$k41   = Count-Events 'System' 41 $null
$bsod  = Count-Events 'System' 1001 'Microsoft-Windows-WER-SystemErrorReporting'
$disk  = Count-Events 'System' @(7,11,51,153) $null
$nvlkd = Count-Events 'System' 4101 $null
$therm = Count-Events 'System' 86 $null
W "WHEA hardware errors (CPU/RAM/PCIe)  : $($whea.Count)"
W "Unexpected shutdowns (Kernel-Power 41): $($k41.Count)"
W "Blue screens (BugCheck 1001)          : $($bsod.Count)"
W "Disk errors (7/11/51/153)             : $($disk.Count)"
W "GPU driver reset/TDR (4101)           : $($nvlkd.Count)"
if ($whea.Count -gt 0) { Add-Flag 'WARN' "$($whea.Count) WHEA hardware errors in 90 days - see events.txt." }
if ($bsod.Count -gt 2)  { Add-Flag 'WARN' "$($bsod.Count) blue screens in 90 days." }
if ($k41.Count -gt 5)   { Add-Flag 'WARN' "$($k41.Count) unexpected shutdowns (could be overheating, battery or just forced power-offs - ask)." }
if ($disk.Count -gt 0)  { Add-Flag 'WARN' "$($disk.Count) disk error events." }
if ($nvlkd.Count -gt 2) { Add-Flag 'WARN' "$($nvlkd.Count) GPU driver crashes - test GPU hard with FurMark/3DMark." }
($whea + $bsod + $disk + $nvlkd + ($k41 | Select-Object -First 10)) |
    Sort-Object TimeCreated -Descending |
    Select-Object TimeCreated, Id, ProviderName, @{n='Message';e={($_.Message -split "`n")[0]}} |
    Format-Table -AutoSize -Wrap | Out-String -Width 250 | Out-File (Join-Path $out 'events.txt') -Encoding utf8
W 'Details: events.txt'

# ---------------------------------------------------------------- Devices
Section '10. DEVICE MANAGER PROBLEMS'
$bad = Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -ne 0 }
if ($bad) {
    $bad | ForEach-Object { W "  ! $($_.Name)  (error code $($_.ConfigManagerErrorCode))" }
    Add-Flag 'WARN' "$(@($bad).Count) device(s) with errors in Device Manager (could be just missing drivers)."
} else { W '  All devices OK' }

Section '11. NETWORK / WIRELESS'
Get-NetAdapter | ForEach-Object { W ("  {0,-30} {1,-45} {2,-12} {3}" -f $_.Name, $_.InterfaceDescription, $_.Status, $_.LinkSpeed) }
$bt = Get-PnpDevice -Class Bluetooth -ErrorAction SilentlyContinue | Where-Object { $_.FriendlyName -match 'Bluetooth|Wireless' } | Select-Object -First 3
W "Bluetooth         : $(if ($bt) { ($bt | ForEach-Object { "$($_.FriendlyName) [$($_.Status)]" }) -join '; ' } else { 'NOT FOUND' })"
if (-not (Get-NetAdapter | Where-Object { $_.InterfaceDescription -match 'Wi-?Fi|Wireless|802.11' })) { Add-Flag 'FAIL' 'No Wi-Fi adapter found.' }

Section '12. AUDIO / CAMERA'
Get-CimInstance Win32_SoundDevice | ForEach-Object { W "  Audio: $($_.Name) [$($_.Status)]" }
$cam = Get-PnpDevice -Class Camera,Image -ErrorAction SilentlyContinue
W "Camera            : $(if ($cam) { ($cam.FriendlyName) -join ', ' } else { 'none (NORMAL - ROG Strix G15 G512 has NO built-in webcam)' })"

Section '13. INSTALLED SOFTWARE (look for mining / remote-access / cracked tools)'
$apps = Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
    Where-Object DisplayName | Select-Object DisplayName, DisplayVersion, InstallDate | Sort-Object DisplayName -Unique
$apps | Format-Table -AutoSize | Out-String -Width 200 | Out-File (Join-Path $out 'installed-apps.txt') -Encoding utf8
$sus = $apps | Where-Object { $_.DisplayName -match 'NiceHash|miner|PhoenixMiner|T-Rex|lolMiner|NBMiner|Kryptex|Cudo|Salad|honeyminer|AnyDesk|TeamViewer|RustDesk' }
if ($sus) {
    $sus | ForEach-Object { W "  ! $($_.DisplayName)" }
    if ($sus | Where-Object { $_.DisplayName -match 'NiceHash|miner|Kryptex|Cudo|Salad|T-Rex|lolMiner|NBMiner' }) { Add-Flag 'WARN' 'Crypto-mining software installed - GPU may have run 24x7. Stress-test GPU longer and check fans.' }
} else { W '  Nothing suspicious found.' }
W "  Armoury Crate installed: $([bool]($apps | Where-Object DisplayName -match 'Armoury'))"
W '  Full list: installed-apps.txt'

# ---------------------------------------------------------------- also save raw
Get-ComputerInfo -ErrorAction SilentlyContinue | Out-File (Join-Path $out 'computerinfo.txt') -Encoding utf8
if ($isAdmin) { Start-Process -FilePath dxdiag -ArgumentList "/t `"$(Join-Path $out 'dxdiag.txt')`"" -Wait -ErrorAction SilentlyContinue }

# ---------------------------------------------------------------- summary
Section 'SUMMARY OF FLAGS'
if ($script:flags.Count -eq 0) { W '  No automatic red flags. Continue with the manual + stress tests in README.' }
else { $script:flags | Sort-Object { if ($_.StartsWith('[FAIL]')) {0} elseif ($_.StartsWith('[WARN]')) {1} else {2} } | ForEach-Object { W "  $_" } }
W ''
W "Report folder: $out"
W 'NEXT: run scripts\3-battery-drain.ps1 (unplugged), then the stress tests in README.md.'
Start-Process notepad.exe $report

