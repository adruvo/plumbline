@echo off
rem Scripted visual playtest with screenshots in out\autoplay\. Opens a real window.
rem   tools\autoplay.cmd               1920x1080
rem   tools\autoplay.cmd 1280x800      Steam Deck size (any WxH works)
rem   tools\autoplay.cmd 1280x800 kiln one part of the tour: quick, start, career, kiln, vault, modes, deep, finale, walls, poses, extras, look, moments, yard, miner, pages
rem   tools\autoplay.cmd 1920x1080 career --no-shots   no pictures, for frame times
rem   tools\autoplay.cmd 1600x720 walls --phone "--safe-area=90,0,90,40"   phone landscape
rem Other sizes than 1920 wide write to out\autoplay_<width>.
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "SIZE=%~1"
if "%SIZE%"=="" set "SIZE=1920x1080"
set "TOUR=%~2"
if "%TOUR%"=="" set "TOUR=smoke"
"%GODOT_BIN%" --path . --resolution %SIZE% -- --autoplay=%TOUR% %3 %4 %5 %6 %7 %8 %9
exit /b %ERRORLEVEL%
