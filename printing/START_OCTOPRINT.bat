@echo off
rem Start OctoPrint, then open http://127.0.0.1:5001 in a browser.
rem Keep this window open while you print. Close it to stop OctoPrint.
rem Only one program can use the printer USB port: do not use PRINT_OVER_USB.bat while this runs.
start "" http://127.0.0.1:5001
"D:\TIET\octoprint_env\Scripts\octoprint.exe" serve --host 127.0.0.1 --port 5001 --basedir "D:\TIET\octoprint_data"
pause
