@echo off
rem Bot careers: time to the first win, losses and income per descent.
rem   tools\balance.cmd [careers] [cable type 0-2]
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --headless --path . --import >nul 2>&1
"%GODOT_BIN%" --headless --path . -s res://tools/balance_report.gd -- %1 %2
exit /b %ERRORLEVEL%
