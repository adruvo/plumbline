@echo off
rem Takes the eight pictures of the shop page in the real game, 1920x1080.
rem Usage: tools\shop_shots.cmd <folder> [sk]     The folder lies outside the repository.
setlocal
cd /d "%~dp0.."
if "%~1"=="" echo Give a folder outside the repository.& exit /b 1
call "%~dp0_godot.cmd" || exit /b 1
if not exist "%~f1" mkdir "%~f1"
set "WORDS=en"
if not "%~2"=="" set "WORDS=%~2"
"%GODOT_BIN%" --path . --resolution 1920x1080 --fixed-fps 60 -- --trailer=photos "--out=%~f1" --language=%WORDS%
exit /b %ERRORLEVEL%
