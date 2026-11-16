@echo off
rem Raise the nozzle 0.05 mm during a USB print.
echo M290 Z0.05>> "%~dp0live_commands.txt"
echo Nozzle UP 0.05 mm sent.
timeout /t 2 >nul
