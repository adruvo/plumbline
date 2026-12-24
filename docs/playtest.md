# Playtest kit

One hour with somebody who does not know the game says more than any number of bot runs. This kit
makes such an hour cost the tester nothing: a zip, a switch, ten questions. **Nothing is ever sent.**
The log is a file on the computer of the tester, and they decide whether to pass it on.

## For whoever gives the game to a friend

1. `tools\export.cmd`, then `tools\playtest_zip.cmd`: makes `build\plumbline-playtest-<version>.zip` with
   the game, `READ ME.txt` and `CITAJ MA.txt` (instructions and questions, from `docs/playtest-en.txt`
   and `docs/playtest-sk.txt`).
2. Send the zip. Do not explain the game, that is the point.
3. Put the files that come back into one folder for each player and run
   `tools\playtest.cmd <folder>`: one page of plain words for every player.
4. `tools\playtest.cmd bots` tries the way without people: five bad bots (`PoorMiner`) play with the log on.

## What is in a log

One line of JSON for each of these, in `user://playtest/<game>_<date>.jsonl`, the last 40 files are kept:

| `e` | When | Holds |
| --- | --- | --- |
| `start` | the log is switched on or the game starts | version, system (Windows), language, keys or pad |
| `at` | every 30 s | page, area, place, how long the player has stood there |
| `round` | a round is over | seconds, how far, earned, what ended it, all times so far |
| `area` | the first step into an area | its name |
| `setback`, `lost` | something went wrong, the round was lost | why, where |
| `bought` | something was bought | what, level, money left |
| `stood` | 15 s or more without doing anything | seconds, where |
| `note`, `won` | a great moment, the game was won | what, where; all times so far |
| `end` | the game was closed or the switch turned off | as `at`, all times |

Every line is on the disk at once. When a game is killed, the last `at` says where. No name, no account,
no path, no address and no name of the computer is in it (`playtest_log_test.gd` looks for them).

## For another game

The kit does not know Plumbline (a test guards that). To take it over:

1. Copy `src/playtest/` (the file and the log), `tools/playtest.gd`, `tools/playtest_summary.gd`,
   `tools/playtest.cmd`, `tools/playtest_zip.cmd` and `.ps1`, and `src/core/loose.gd`.
2. Add the autoload `Playtest` after `Settings`, and `PLAYTEST_ROUND` and `PLAYTEST_UNIT` to `GameConfig`
   (here "trip" and "m"; "night" and "guests" would do as well).
3. Add the setting `playtest_log` (off) with its row, the words with the folder, and the button that shows
   it. `Events.setting_changed` must tell of it.
4. Write what `MineNotes` is here: a small class that turns the state and the events of the game into
   `tick`, `stand`, `own`, `reach`, `setback`, `lose`, `round_over` and `win`. The scene of the game hands it
   over with `Playtest.follow(...)`; while no scene does, the player is in the menu.
5. Write your own questions. Leave out of `playtest.cmd` the part `bots`, or give it bots of yours.
