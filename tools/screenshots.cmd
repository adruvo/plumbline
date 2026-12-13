@echo off
rem Plays the tour at the three reference sizes. Screenshots: out\autoplay (1920),
rem out\autoplay_1280 and out\autoplay_2560.
setlocal
cd /d "%~dp0.."
for %%S in (1920x1080 1280x800 2560x1080) do (
    call "%~dp0autoplay.cmd" %%S || exit /b 1
)
