@echo off
rem How dark pictures are: percent of the pixels under 40 of 255. A layer should stay under 55.
rem   tools\darkness.cmd out\autoplay_1280 kiln
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --headless --path . -s res://tools/darkness.gd -- %*
exit /b %ERRORLEVEL%
