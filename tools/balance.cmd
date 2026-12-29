@echo off
rem Bot careers: time to the first win, losses and income per descent.
rem   tools\balance.cmd [careers] [cable 0-5, -1 all] [bot 0 careful 1 careless 2 greedy, -1 all] [shift 0-8]
rem   tools\balance.cmd again [profiles]        the first five careers of a profile, one after the other
rem   tools\balance.cmd relics [mines] [cable, -1 mixed] ["9,22"]  the same mines with every relic and without
rem   tools\balance.cmd matrix [careers] [shifts 048] [cables 012345] [styles 01]  a table of all of them
rem   tools\balance.cmd rigging [careers] [cable] [first seed]   with fixed lines used well, badly and not at all
rem   tools\balance.cmd yield [mines] [layer 2-5, 0 all] [use 0 never 1 well 2 badly 3 no rigging in the mine]   money per minute with fixed lines
rem   tools\balance.cmd dives [careers] [cable] [bot]   money, depth and time of the first eight trips
rem   tools\balance.cmd timeline [careers] [taste 0 judgement 1 blind 2 richest 3 never]  the minute of every new thing
rem   tools\balance.cmd hearts [mines]                       each heart with its own plan and with the common one
rem   tools\balance.cmd seven [careers]                      careers until all seven hearts hang
rem   tools\balance.cmd ways [mines of each kind] [first seed] [only]   mines that cannot be finished
rem   tools\balance.cmd rounds [mines]                       the Old Drum, and an endless round with each twist
rem   tools\balance.cmd patents [careers] [cables 012345]   minutes to the heart with each of the eight sets
setlocal
cd /d "%~dp0.."
call "%~dp0_godot.cmd" || exit /b 1
set "REPORT=balance_report"
if "%~1"=="matrix" set "REPORT=balance_matrix"
if "%~1"=="again" set "REPORT=balance_replay"
if "%~1"=="relics" set "REPORT=balance_replay"
if "%~1"=="rigging" set "REPORT=balance_rigging"
if "%~1"=="dives" set "REPORT=balance_dives"
if "%~1"=="patents" set "REPORT=balance_patents"
if "%~1"=="seven" set "REPORT=balance_seven"
if "%~1"=="rounds" set "REPORT=balance_rounds"
if "%~1"=="ways" set "REPORT=balance_ways"
if "%~1"=="hearts" set "REPORT=balance_hearts"
if "%~1"=="timeline" set "REPORT=balance_timeline"
if "%~1"=="yield" set "REPORT=balance_yield"
"%GODOT_BIN%" --headless --path . --import >nul 2>&1
"%GODOT_BIN%" --headless --path . -s res://tools/%REPORT%.gd -- %1 %2 %3 %4 %5
exit /b %ERRORLEVEL%
