@echo off
rem Opens every page of the game with its longest contents at every size and says what falls out.
rem   tools\pages.cmd [--size="1920x1080 large text"] [--lang=en, sk, long, trial or ja] [--only=find] [--shots=E:/folder]
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "HOW=--headless"
echo %* | findstr /C:"--shots" >nul && set "HOW=--rendering-driver opengl3 --resolution 640x360"
"%GODOT_BIN%" %HOW% --audio-driver Dummy --path . res://tools/page_tour.tscn -- %*
exit /b %ERRORLEVEL%
