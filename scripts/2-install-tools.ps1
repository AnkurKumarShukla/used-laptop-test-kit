<#
  Installs the free test tools via winget (needs internet; hotspot from your phone works).
    powershell -ExecutionPolicy Bypass -File .\scripts\2-install-tools.ps1
  If a winget ID fails, the download page is printed so you can grab it manually.
  Tip: do this at home onto a USB stick (portable versions) so you don't waste time at the seller's place.
#>
$tools = @(
    @{ Name='HWiNFO (temps, clocks, throttling, battery wear)'; Id='REALiX.HWiNFO';                 Url='https://www.hwinfo.com/download/' },
    @{ Name='CPU-Z';                                            Id='CPUID.CPU-Z';                   Url='https://www.cpuid.com/softwares/cpu-z.html' },
    @{ Name='GPU-Z (verify real RTX 2060 6GB)';                 Id='TechPowerUp.GPU-Z';             Url='https://www.techpowerup.com/gpuz/' },
    @{ Name='CrystalDiskInfo (SSD health)';                     Id='CrystalDewWorld.CrystalDiskInfo'; Url='https://crystalmark.info/en/software/crystaldiskinfo/' },
    @{ Name='CrystalDiskMark (SSD speed)';                      Id='CrystalDewWorld.CrystalDiskMark'; Url='https://crystalmark.info/en/software/crystaldiskmark/' },
    @{ Name='Cinebench R23 (CPU stress + score)';               Id='Maxon.CinebenchR23';            Url='https://www.maxon.net/en/downloads/cinebench-r23-downloads' },
    @{ Name='FurMark 2 (GPU stress)';                           Id='Geeks3D.FurMark.2';             Url='https://geeks3d.com/furmark/downloads/' },
    @{ Name='OCCT (CPU+GPU+RAM combined stress)';               Id='OCBase.OCCT.Personal';          Url='https://www.ocbase.com/download' },
    @{ Name='Unigine Superposition (GPU benchmark)';            Id='Unigine.SuperpositionBenchmark'; Url='https://benchmark.unigine.com/superposition' }
)
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host 'winget not available. Download manually:' -ForegroundColor Yellow
    $tools | ForEach-Object { Write-Host "  $($_.Name): $($_.Url)" }
    exit 1
}
$failed = @()
foreach ($t in $tools) {
    Write-Host "`n>>> $($t.Name)" -ForegroundColor Cyan
    winget install --id $t.Id -e --accept-source-agreements --accept-package-agreements --silent
    if ($LASTEXITCODE -ne 0 -and $LASTEXITCODE -ne -1978335189) { $failed += $t }  # -1978335189 = already installed
}
Write-Host "`n3DMark (Time Spy) is on Steam (free demo): https://store.steampowered.com/app/223850/3DMark/" -ForegroundColor Yellow
if ($failed) {
    Write-Host "`nThese did not install via winget - download manually:" -ForegroundColor Yellow
    $failed | ForEach-Object { Write-Host "  $($_.Name): $($_.Url)" }
} else { Write-Host "`nAll tools installed." -ForegroundColor Green }
