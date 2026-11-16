@echo off
rem Save the current nozzle height (Z offset) on the printer for every future print.
echo M500>> "%~dp0live_commands.txt"
echo Height saved.
timeout /t 2 >nul
