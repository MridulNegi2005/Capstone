@echo off
rem Stop the background OctoPrint. A print that runs now stops at once.
choice /m "Stop OctoPrint? Any print in progress stops"
if errorlevel 2 exit /b
powershell -NoProfile -Command "$p = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*octoprint*serve*5001*' }; if ($p) { $p | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }; 'OctoPrint stopped.' } else { 'OctoPrint was not running.' }"
timeout /t 3 >nul
