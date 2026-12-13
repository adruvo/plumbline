@echo off
rem Bot careers: time to the first win, losses and income per descent.
rem   tools\balance.cmd [careers] [cable 0-3, -1 all] [bot 0 careful 1 careless 2 greedy, -1 all] [shift]
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --headless --path . --import >nul 2>&1
"%GODOT_BIN%" --headless --path . -s res://tools/balance_report.gd -- %1 %2 %3 %4
exit /b %ERRORLEVEL%
