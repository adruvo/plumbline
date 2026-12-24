@echo off
rem Reads play logs of testers (Settings, For testers) and prints a short summary.
rem   tools\playtest.cmd <folder>         a folder with *.jsonl, or with one folder for each player
rem   tools\playtest.cmd                  the logs of this computer
rem   tools\playtest.cmd bots [folder]    lets five bad bots play with the log on, into out\playtest
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
if /i not "%~1"=="bots" goto read
set "TO=%~2"
if "%TO%"=="" set "TO=res://out/playtest"
"%GODOT_BIN%" --headless --path . -s res://tools/playtest_bots.gd -- "%TO%" || exit /b 1
"%GODOT_BIN%" --headless --path . -s res://tools/playtest.gd -- "%TO%"
exit /b %ERRORLEVEL%
:read
"%GODOT_BIN%" --headless --path . -s res://tools/playtest.gd -- %*
exit /b %ERRORLEVEL%
