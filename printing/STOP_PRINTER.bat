@echo off
rem Heaters and fan off, motors released. Use after closing a print window.
python "%~dp0..\tools\usb_print.py" --stop
pause
