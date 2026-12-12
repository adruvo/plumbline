# Plan

## Done: vertical slice 0.1.0

- Deterministic sim: world generation, taut cable around corners, digging, air, cargo,
  boulders, gas, dynamite, pitons, cut cable, surface sale, win and blackout.
- Profile with 12 upgrade lines, 5 relics, save version 4 with a resumable descent.
- Bot (`MineBot`) and a career runner (`Career`) for the balance test and the autoplay.
- View: code drawn tile atlas, lighting shader, rope, particles, HUD, shop, relic popup,
  end screens, touch controls, live mine behind the main menu.
- Procedural sounds for everything, cave drone.
- Daily dig with a per day leaderboard.
- English and Slovak.
- Steam adapter from the template (GodotSteam), with no writes while the app id is 480.

## Known weak spots (honest list)

1. **No music.** Only a synthesized drone and effects.
2. **The miner is a small rigid sprite.** No real animation beyond a walk bob and drill
   shake; the cable does not swing the miner.
3. **Layer 2 is thin.** It differs by rock, ore and gas only. The 20 to 30 minute target
   is met by the bot (7 to 16 minutes of bot time), a person takes longer, but the second
   half has few new decisions.
4. Touch controls are a plain button pad, tested only by simulated presses, never on a
   phone.
5. The daily board shows only local scores until the game has its own Steam app id.
6. Tips are text only; there is no drawn tutorial.
7. Balance was tuned against the bot, not against people.

## Next

1. Playtest with people; retune prices and cable lengths from their runs.
2. Miner animation (climb, hang, dig in four directions), cable swing.
3. Layer 3 as a real layer: heat as a second air-like pressure, lava that follows opened
   tunnels, an elevator anchor that moves the winch down.
4. More relics and the first cable types.
5. Music, three tracks by depth.
6. Own Steam app id: achievements, stats, daily leaderboard, demo app; then
   `tools\steam_check.cmd` with the game's own names.
7. Android build with the touch layout tested on devices.
