@echo off
rem Packs the Windows build for testers: the game, a note how to switch the play log on, and the
rem questions. Run tools\export.cmd first. The zip goes to build\, or to the folder given.
rem   tools\playtest_zip.cmd [folder]
setlocal
cd /d "%~dp0.."
if not exist build\windows\*.exe echo Run tools\export.cmd first. & exit /b 1
set "TO=%~1"
if "%TO%"=="" set "TO=build"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0playtest_zip.ps1" -To "%TO%"
exit /b %ERRORLEVEL%
