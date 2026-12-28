@echo off
rem Paints every picture the Steam page and library ask for. Usage: tools\build_store_art.cmd <folder> [--ideas]
rem The folder lies outside the repository: the pictures are not kept in git.
setlocal
cd /d "%~dp0.."
if "%~1"=="" echo Give a folder outside the repository.& exit /b 1
call "%~dp0_godot.cmd" || exit /b 1
"%GODOT_BIN%" --headless --path . -s res://tools/build_store_art.gd -- "--out=%~f1" %2
exit /b %ERRORLEVEL%
