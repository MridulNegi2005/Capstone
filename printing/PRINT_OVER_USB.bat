@echo off
rem Drag a .gcode file onto this file to print it over the USB cable (no SD card).
rem Keep the laptop on its charger with the lid open until the print ends.
rem To stop: close this window, then run STOP_PRINTER.bat (heaters off).
if "%~1"=="" (
  echo Drag a .gcode file onto this file.
  pause
  exit /b
)
python "%~dp0..\tools\usb_print.py" "%~1"
pause
