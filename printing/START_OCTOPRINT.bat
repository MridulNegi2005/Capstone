@echo off
rem Start OctoPrint in the background (no window to close by mistake), then open http://127.0.0.1:5001.
rem Use STOP_OCTOPRINT.bat to stop it. Do not stop it during a print.
rem Only one program can use the printer USB port: do not use PRINT_OVER_USB.bat while OctoPrint runs.
powershell -NoProfile -Command "if (Get-NetTCPConnection -LocalPort 5001 -State Listen -ErrorAction SilentlyContinue) { exit 1 }"
if errorlevel 1 (
    echo OctoPrint already runs.
    start "" http://127.0.0.1:5001
    timeout /t 3 >nul
    exit /b
)
start "" "D:\TIET\octoprint_env\Scripts\pythonw.exe" -m octoprint serve --host 127.0.0.1 --port 5001 --basedir "D:\TIET\octoprint_data"
echo Starting OctoPrint in the background. This window closes by itself.
powershell -NoProfile -Command "for ($i=0; $i -lt 90; $i++) { if (Get-NetTCPConnection -LocalPort 5001 -State Listen -ErrorAction SilentlyContinue) { exit 0 }; Start-Sleep 1 }; exit 1"
if errorlevel 1 (
    echo OctoPrint did not start. See D:\TIET\octoprint_data\logs\octoprint.log
    pause
    exit /b
)
start "" http://127.0.0.1:5001
