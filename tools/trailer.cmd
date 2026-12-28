@echo off
rem Films every shot of the trailer in the real game and cuts them to its music.
rem Usage: tools\trailer.cmd <folder> [sk]     The folder lies outside the repository.
rem Takes some minutes; the window has to stay open. Writes trailer.mov, trailer.mp4,
rem trailer_sheet.png and trailer_thumbnail.png.
setlocal
cd /d "%~dp0.."
if "%~1"=="" echo Give a folder outside the repository.& exit /b 1
call "%~dp0_godot.cmd" || exit /b 1
if not exist "%~f1" mkdir "%~f1"
set "WORDS=en"
if not "%~2"=="" set "WORDS=%~2"
for %%S in (hook mole start cut eel crab vault living heart1 heart3 heart5 heart6 haul home title) do (
  echo %%S
  "%GODOT_BIN%" --path . --resolution 1920x1080 --write-movie "%~f1\shot_%%S.avi" --fixed-fps 60 -- --trailer=%%S --language=%WORDS% || exit /b 1
)
"%GODOT_BIN%" --headless --path . -s res://tools/build_trailer.gd -- "--out=%~f1" || exit /b 1
rem Steam takes trailer.mov as it is. Windows can pack it as a smaller MP4 as well.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0store\to_mp4.ps1" "%~f1\trailer.mov" "%~f1\trailer.mp4"
exit /b %ERRORLEVEL%
