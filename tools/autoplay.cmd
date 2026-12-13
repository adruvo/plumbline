@echo off
rem Scripted visual playtest with screenshots in out\autoplay\. Opens a real window.
rem   tools\autoplay.cmd               1920x1080
rem   tools\autoplay.cmd 1280x800      Steam Deck size (any WxH works)
rem   tools\autoplay.cmd 1280x800 kiln one part of the tour: quick, start, career, kiln, extras
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "SIZE=%~1"
if "%SIZE%"=="" set "SIZE=1920x1080"
set "TOUR=%~2"
if "%TOUR%"=="" set "TOUR=smoke"
"%GODOT_BIN%" --path . --resolution %SIZE% -- --autoplay=%TOUR%
exit /b %ERRORLEVEL%
