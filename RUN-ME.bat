@echo off
:: Double-click this. It asks for Administrator and runs the inspection report.
net session >nul 2>&1
if %errorlevel% neq 0 (
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\1-system-report.ps1"
start "" "%~dp0tests\screen-test.html"
start "" "%~dp0tests\keyboard-test.html"
pause
