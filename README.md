# Plumbline

A mining roguelite where the cable is the game. You go down on a visible, taut cable that
bends around every corner you leave behind. Its length is a hard limit, every bend makes
the winch slower, your air runs down, and falling rock can cut the line and strand your
cargo. Sell ore at the surface, buy a longer cable, dig deeper.

Godot 4.7.2 (standard build), GDScript only, statically typed. Built on the shared Adruvo
game template. Status: five layers and the ending playable, on the way
to 1.0 (version 0.28.0, release candidate).

## What is playable

- Five layers of a 31 by 232 mine made from a seed, each with its own rule for the cable: it
  bends in the Topsoil, saws through the Shale Deeps, burns in the Kiln, is held by the rock
  of the Magnet Vault and is the only thing that keeps the way open in the Living Rock. The
  demo is the first mine down to its heart.
- An ending the cable decides: the heart of the mine has to come up on it. Seven kinds of
  mine have seven hearts, and under the last one lies the Old Drum. Then endless depth
  with a best list, with tales of its own and with your lost pack waiting where you fell.
- The cable: wraps and unwraps around tile corners, length limit, bend friction on the
  winch, pitons, reel-in along the laid line, cuts by falling rock, lava and heat.
- Six cable types, chosen before each mine, each with its own way to fail: a line that can be
  spliced, a spring that stretches, an armored chain, a hemp rope that frays, a root line that grows at its
  bends, a glass line that cracks from too many.
- Three charts to choose from once the Magnet Vault was reached: seven natures of mine that change the way of
  the cable, each with an order that opens a new relic.
- Eight shifts of difficulty after the first win, each with one rule, and paid starts deeper
  down.
- Eleven ores, boulders, gas, water, crystals, magma, steam vents, spark veins, pulse stones,
  glands, valves, grubs, dynamite.
- Seven kinds of ground over the Kiln, from white chalk with bones in it to an old sea floor, each with its
  own color, sound, plants and small things to find.
- Two tools for the cable: a runner that takes the bag home along the line while you stay down, and a
  tuning hammer that rings the rock loose along it.
- A board at every winch with two slips to choose from: twelve kinds of jobs, each of which asks for another
  way down (a straight cable, a lump on a tied line, a bell that drags, a trip without a lamp).
- 25 tales after the first five trips: people down there, floods, and a keeper who has something
  to say before and after every trip.
- Five hunters that come for the cable and not for the miner: one hauls it in, one winds it up, one runs down it,
  one sits on its bends, one sews the way home shut. Each has answers of its own, and they do not love each other.
- Lines that stay in the mine: tie the cable off, ride and slide along it, hang a bag on its hoist or a weight that
  saws, and bring up lumps no miner can carry.
- 72 handmade rooms, 30 relics, 17 upgrade lines, 30 contracts on fixed mines.
- Four more winches with a shop: at the top of the shale and in the halls between the layers.
- Daily dig: the same mine and gear for everyone on a UTC day, score board through the
  platform layer (local board without Steam).
- Weekly dig: one mine from Monday to Sunday with changing cable and shift, and a list of your
  best tries.
- Music that follows the mine: one theme for each layer, for the yard, for danger, for the heart and the
  way home, all of it composed as data and rendered by code.
- Darkness with a headlamp cone, glinting ore, a cable that changes color with tension,
  dust, cracks, rising ore streak sounds, a picture that stands still.
  All art and sound is made in code.
- A ledger of mastery (the hardest shift each cable brought a heart up on, the natures) and 31
  achievements, kept on the device; Steam gets them only with an own app id.
- Keyboard, gamepad (button names of Xbox, PlayStation and Nintendo pads, Steam Deck), mouse and
  touch controls, all game actions rebindable. English and Slovak.
- Accessibility: text and interface size, reduced motion, fewer flashes, a
  color-safe palette with signs over every hazard; asked once at the first launch.
- Save and resume in the middle of a descent, written every 32 seconds; damaged and old saves
  are recovered or migrated.

The design is in [docs/gdd.md](docs/gdd.md), open work in [docs/plan.md](docs/plan.md).

## Controls

| Action | Keyboard | Gamepad | Mouse |
| --- | --- | --- | --- |
| Move and dig | WASD or arrows | Left stick or d-pad | Hold left toward the pointer |
| Reel in along the cable | Space | A | Hold right |
| Set a piton | Shift | X | Middle, or click the dial |
| Dynamite | Q | Y | Click the dial |
| Send the runner | R | LB | Click the dial |
| Strike the fork | F | RT | Click the dial |
| Winch house (at a winch) | E | RB | Click the prompt |
| Pause | Escape | Start | Click Pause |

## Requirements

- Godot 4.7.2 standard build. The scripts look in
  `%LOCALAPPDATA%\Programs\Godot\Godot_v4.7.2-stable_win64\`; set `GODOT_BIN` to the console
  executable if it is elsewhere.
- Python 3.9+ and `pip install "gdtoolkit==4.5.0"` for lint.
- Godot 4.7.2 export templates for Windows and Linux to export.
- `tools\fetch_godotsteam.cmd` once per clone if you want the Steam backend. Without it
  the game runs on the local backend.

## Commands

```
tools\lint.cmd                    format check, lint, type check
tools\run_tests.cmd --headless    all tests (exit code 0 = green)
tools\coverage_report.cmd         every non-view class has a test
tools\autoplay.cmd                played tour with screenshots in out\autoplay (15 to 30 min)
tools\autoplay.cmd 1280x800       the same at Steam Deck size, in out\autoplay_1280
tools\bench.cmd 3000              frame times of the real game under dynamite blasts
tools\balance.cmd 10              bot careers per cable type: first sale, layers, time to the win
tools\balance.cmd matrix 16       16 careers per cable, style and shift 0, 4, 8, with the purse
tools\balance.cmd relics 42       what each relic is worth: the same mines with and without it
tools\android.cmd debug           Android debug APK, then: tools\android.cmd run
tools\export.cmd                  Windows + Linux builds in build\
tools\export.cmd demo             demo builds (feature tag "demo")
tools\build_store_art.cmd <folder>  shop pictures in every size, also: shop_shots.cmd, trailer.cmd
```

Run the game: open the project in Godot and press F5, or `godot --path .` from the
repository root. Add `-- --no-steam` to stay off Steam.

## Measured

Windows 11, Ryzen 7 3700X, RTX 3070 Ti, 1600x900 window, vsync off, `tools\bench.cmd 900`
(every upgrade, in the Magnet Vault, a dynamite blast next to the miner every 40 frames, up
to 385 particles), music on, five runs on a machine with other work running (8 to 23 % of the processor
before a run, Godot held to 8 of 16 threads):
average 4.4 ms in the middle run, 95th percentile 5.9 to 9.2 ms, worst frame 18.3 ms.

`tools\balance.cmd 12 <cable> <style>`, careers from nothing through the lock under the Magnet
Vault, 12 for each cell, 143 of 144 won. Average bot minutes, then blackouts in all 12 careers
(layers 1, 2, 3, 4):

| Cable | Careful | Greedy | Careless |
| --- | --- | --- | --- |
| Splice line | 21.6, 2 (0 0 0 2) | 21.1, 3 (1 0 1 1) | 23.6, 14 (6 2 1 5) |
| Spring line | 25.7, 7 (1 0 0 6) | 22.8, 8 (1 1 1 5) | 26.5, 19 (7 2 4 6) |
| Anchor chain | 24.0, 3 (1 0 0 2) | 26.4, 6 (1 0 2 3) | 27.8, 6 (3 0 2 1) |
| Hemp rope | 24.7, 1 (1 0 0 0) | 23.5, 5 (2 2 1 0) | 27.0, 10 (3 3 4 0) |

Hemp hardly ever kills, it costs ropes: the careful bot lost 110 of them in 12 careers (62
burnt, 48 frayed through), against 59 burnt splice lines and 22 burnt chains.

`tools\balance.cmd matrix 16`, from no gear to the heart, 576 careers, all won: careful bots
take 19 to 26 minutes, careless ones 20 to 33 with more blackouts in every cell. The full
table is in [docs/plan.md](docs/plan.md).

Both tables are from before 0.14.0. The first five trips and the tales after them moved the first heart from
22.1 bot minutes to 20.3. The bot sees the whole map; people will take longer.

## Steam

While `GameConfig.STEAM_APP_ID` is 480 (Valve's test app) the game writes no stats,
achievements or leaderboard scores to Steam. See
[docs/steam-integration.md](docs/steam-integration.md) and [docs/release.md](docs/release.md).

## Documentation

- [docs/gdd.md](docs/gdd.md): the game
- [docs/plan.md](docs/plan.md): what is done, what is next
- [docs/architecture.md](docs/architecture.md): layers, rules, the map of classes
- [docs/testing.md](docs/testing.md): tests, lint, visual playtest, bench, CI
- [docs/release-checklist.md](docs/release-checklist.md): what is ready for Steam and what only the
  owner can do, step by step; the texts are in [docs/shop-page.md](docs/shop-page.md)
- [docs/release.md](docs/release.md): Steam demo and DLC, SteamPipe, leaderboards, what
  needs the owner's accounts
- [docs/mobile.md](docs/mobile.md): Android and iOS builds, signing, the purchase
- [docs/steam-integration.md](docs/steam-integration.md): the GodotSteam adapter
- [CLAUDE.md](CLAUDE.md): conventions for coding agents

## Third party

- [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) 6.2.3, MIT, in `addons/gdUnit4`
- [GodotSteam](https://godotsteam.com) GDExtension 4.24, MIT, binaries fetched by a script
- [Outfit](https://github.com/Outfitio/Outfit-Fonts) font, SIL Open Font License 1.1,
  license in `assets/fonts/OFL.txt`
- [Big Shoulders](https://github.com/xotypeco/big_shoulders) font, SIL Open Font License
  1.1, license in `assets/fonts/OFL-BigShoulders.txt`

## License

All rights reserved. See [LICENSE](LICENSE).
