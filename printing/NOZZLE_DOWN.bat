@echo off
rem Lower the nozzle 0.05 mm during a USB print (max 0.30 mm total per print).
echo M290 Z-0.05>> "%~dp0live_commands.txt"
echo Nozzle DOWN 0.05 mm sent.
timeout /t 2 >nul
