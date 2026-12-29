# Testing

Four layers, from fast to slow. All of them are run by CI except the Windows screenshots.

| Layer | Command | What it proves |
| --- | --- | --- |
| Lint and type check | `tools\lint.cmd` | Format, style, every script compiles with unsafe code as errors |
| Unit and integration tests | `tools\run_tests.cmd --headless` | Rules, save, settings, platform, store, UI navigation |
| Coverage report | `tools\coverage_report.cmd` | Every non-view class is named in a test |
| Visual playtest | `tools\autoplay.cmd` | The real game is played from the menu to a win, a loss, the shop, the daily dig; screenshots |

## Lint and type check

```
pip install "gdtoolkit==4.5.0"
tools\lint.cmd            check
tools\lint.cmd --fix      run gdformat in place first
```

Three steps: `gdformat --check src test tools`, `gdlint src test tools` (rules in
`.gdlintrc`, line length 100), then `tools/check_scripts.gd` loads every script in `src/`,
`test/` and `tools/` and fails if one does not compile.

The type check is strict because `project.godot` turns these GDScript warnings into errors
(addons are excluded through `directory_rules`): `untyped_declaration`,
`unsafe_property_access`, `unsafe_method_access`, `unsafe_cast`, `unsafe_call_argument`.
In practice: declare every type, and narrow a `Variant` before using it:

```gdscript
var raw: Variant = data.get("score", 0)
if raw is int:
	var score: int = raw
```

gdtoolkit 4.5.0 parses all syntax used in the project on Godot 4.7.2, including typed
dictionaries. If a newer syntax ever breaks `gdformat`, do not use that syntax.

## Tests (gdUnit4 6.2.3)

```
tools\run_tests.cmd --headless                              all tests, no window (CI mode)
tools\run_tests.cmd                                         all tests in a real window
tools\run_tests.cmd --headless res://test/unit              one folder
tools\run_tests.cmd --headless res://test/unit/sim_rng_test.gd
```

Exit code 0 means all passed, 100 means failures. HTML and XML reports go to `reports/`.

What the script runs, verified on Windows with Godot 4.7.2:

```
godot --headless --path . --import
godot --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 ^
    res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://test -c --ignoreHeadlessMode
```

Facts found while setting this up:

- The stock `addons\gdUnit4\runtest.cmd -a res://test -c` (with `GODOT_BIN` set) works and
  opens a window. It cannot run headless because it passes its arguments to the test tool,
  not to the engine.
- Headless without `--ignoreHeadlessMode` aborts with exit code 103 ("Headless mode is not
  supported"). With the flag, all tests here pass headless, including the scene runner
  tests: they send key and gamepad events through `Input.parse_input_event`, which works
  without a display. Tests that need real mouse positions or rendering would not; put such
  checks in the autoplay run instead.
- `--remote-debug tcp://127.0.0.1:0` only stops Godot from opening its interactive
  debugger on a script error. The two "remote port" error lines it prints are expected.
- The import step must run first so new `class_name` scripts and the translations exist.
- A failing test that leaves the tree paused can keep a windowed run from exiting. The
  suites unpause in `after_test`; keep that when adding pause related tests.

### Layout

```
test/unit/           one suite per class or small group of classes
test/integration/    scene runner suites: menu navigation, game flow
test/fixtures/       saves/v1.json ... one file per save version, broken files, FakeSteam
```

### Rules for tests

- Tests are statically typed like the rest of the code.
- Never touch the real user files: suites that use `Settings` or `Save` call
  `Settings.use_path(...)` / `Save.use_path(...)` with a path from `create_temp_dir`.
- Scene runner suites set `Settings.set_reduced_motion(true)` so tweens do not add timing.
- A scene under test must not change scenes (`SceneRouter.go_to` would replace the test
  runner). Scene changes are covered by the autoplay run.
- Game scenes pause when the window loses focus. Suites that load them set
  `DevTools.force_automated = true`.
- Save format: every version has a fixture and a test that loads it
  (`test_every_version_has_a_fixture` fails when one is missing).
- Platform code is tested against `NullBackend` and, for the Steam adapter, against
  `test/fixtures/fake_steam.gd`, which mirrors the GodotSteam method and signal names.
  Test runs set `NO_STEAM=1` and never use a real Steam account. The real client is
  checked by hand with `tools\steam_check.cmd` (see `docs/steam-integration.md`).

## Coverage report

GDScript has no working line coverage tool, so the template uses a simple rule:

```
tools\coverage_report.cmd
```

lists every script in `src/` and whether any test file names its class (or autoload). The
command fails when a class outside the view folders (`src/game`, `src/ui/main_menu`,
`settings`, `pause`, `dialogs`, `widgets`) is not named. It must stay at 100 percent. It is
a floor, not a proof: it shows that a test exists, not that the test is good.

## Visual playtest

```
tools\autoplay.cmd                 1920x1080, screenshots in out\autoplay
tools\autoplay.cmd 1280x800        Steam Deck size
tools\autoplay.cmd 1280x800 kiln   one part: quick, start, career, kiln, vault, modes, extras
tools\screenshots.cmd              1920x1080, 1280x800, 2560x1080 into out\screens\<size>
```

`tools/autoplay.gd` is attached when the game starts with `-- --autoplay=smoke`. It sends
real key and gamepad events and holds input actions, checks the expected screen after each
step and saves a PNG with `get_viewport().get_texture().get_image()` after
`RenderingServer.frame_post_draw`. It needs a real window (not `--headless`). It uses its
own settings and save files for each window size, so two sizes can run side by side. Exit code 0 and the line `AUTOPLAY OK` mean every step saw
what it expected.

The parts of the tour (`smoke` plays all of them, 15 to 30 minutes):

| Part | What it does |
| --- | --- |
| `quick` | menu and settings (also in Slovak), a first dive by hand, the bot finishes it through the same input actions, first sale within five minutes of game time, the shop card by card. CI runs this. |
| `start` | `quick`, then pause, leave, "Continue descent" with a check of the restored descent, a blackout, the next mine |
| `first_en`, `first_sk` | the first ten minutes of a new player in one language, a picture every few seconds. `--strip` takes one picture every twenty seconds of diving and none of the pages, `--minutes=30` plays longer. `--film=1` plays at normal speed without pictures, for `--write-movie film.avi --fixed-fps 30`. Not part of `smoke`: for looking at the game with fresh eyes |
| `surface` | the surface in the evening and at dawn. Not part of `smoke` |
| `pad` | a pad and nothing else: the menu, two whole dives (the bot holds the left stick and the face buttons), the shop walked with the d-pad and bought from, the pause menu. Every hint on the way must name a pad button. Not part of `smoke` |
| `mouse` | a mouse and nothing else: from the menu into two dives (left leads, right reels), the shop by click, the pause menu. Not part of `smoke` |
| `career` | dive after dive with the bot and the shop until the lower winch in the Ember Hall runs |
| `kiln` | layer 3 on three cables from a saved descent at the lower winch, to the gate |
| `vault` | layer 4 on each of the four cables, from the Iron Hall to the lock |
| `deep` | layer 5 on each of the four cables, from the Living Hall to the heart |
| `drum` | the Old Drum: its walls, a turn that unwinds, its heart on the way up, the choice of what is different in a round, the wheel with the drum on it |
| `finale` | the heart on the cable, the ending, the win screen, three endless rounds with their shop, a relic for money and the list |
| `charts` | the choice of chart in both languages, other charts for money, one dive in every nature |
| `rooms` | the newer rooms, roots, glass and grubs, the choice between two relics |
| `walls` | the miner along both walls: he may never lie under a panel |
| `look` | the same moments at the same depths on every run, for before and after shots: every layer, dig, reel and landing as contact sheets, low air, then every menu. `look_mines` and `look_menus` are its halves. Not part of `smoke` |
| `yard` | the yard of four players (new, early, rich, master), each in the menu, before a trip, at a sale and at the next trip, then every hour and weather and a walk to both ends. `yard_new,hours` plays only those, `yard_page` buys an orchard and a mill in the winch house. Not part of `smoke` |
| `trips` | the first five trips: what the keeper says, the thing itself, taking it and what comes of it. `trips_4` plays one. Not part of `smoke` |
| `tales` | the tales of the later trips, one after the other: what the keeper says, the way there, the thing, what comes of it. `tales_mole,flood` plays only those. Not part of `smoke` |
| `jobs` | the board at the winch: every kind of job from its slip to the pay, played by the bot, and Slate Landing. `jobs_star,bell` plays only those, `jobs_film_star` takes a picture every quarter of a second, `jobs_landing` is the winch alone. Not part of `smoke` |
| `ground` | the ground over the Kiln: every bed and every room of it at the same places. Not part of `smoke` |
| `ground_beds`, `ground_living` | the beds alone, from three mines at the same rows, above the Kiln and in the Living Rock. Prints how much lighter the rock is than the wall behind the tunnels. Not part of `smoke` |
| `career_pad`, `career_touch` | a whole career from the first launch to the heart with nothing but pad buttons, or nothing but fingers on the glass (with `--phone` at 1600x720). Not part of `smoke` |
| `tools` | the runner and the fork: how each is taught, sent and struck by key, bought in the shop. Not part of `smoke` |
| `rigging` | the fixed lines: the old line, tie, hoist, weight and untie on every cable, a line that saws and one that parts, twelve lines at once with the time of a frame, a lump of every layer and a seam, a hunter at a line. One part each: `rigging_old`, `_tie`, `_weight`, `_many`, `_lodes`, `_hunter`. `rigging_film` plays one dive without pictures, for `--write-movie`. Not part of `smoke` |
| `moments` | the staged moments, one full screenshot per frame of the film: first arrival and descent, plain digging with an ore streak (the picture may only follow him), a sale, a relic, a flooded room, new layers, a cut cable, the last seconds of air, a blackout, the heart and the ending. `moments_cut` and so on play one of them. Not part of `smoke` |
| `miner` | film strips of the miner, one for every state (walk, dig three ways, hang, reel, climb, fall, land, danger, low air, faint, joy), always at the same place. `miner_walk` plays one. Not part of `smoke` |
| `pages` | opens every page of the menu and of a descent twice and prints what the frames cost. Not part of `smoke` |
| `poses` | every pose of the miner, large |
| `modes` | the choice of shift and start, a paid start on shift 6, the weekly dig twice with its list |
| `extras` | the contract board, one contract to its end, the daily dig, the demo end screen, the ledger, the credits, the first launch screen |

`--no-shots` after the part plays it without saving pictures: for frame times, because a picture stops
the game for 20 to 60 ms. `--simple-effects` and `--language=sk` after the part play it with that setting.
`--color-safe` after the part turns on the color-safe palette with the hazard signs for every
shot. The long parts run at four times speed. `tools/autoplay_driver.gd` holds the input,
screenshot and bot helpers.

Screenshots go to `out/autoplay/`, or `out/autoplay_<width>/` for other widths.

The screenshots are for looking at. After any visible change open them and check: nothing
clipped or overlapping at 1280x800, focus ring visible, text readable, hints match the
device. `out/` is ignored by git and by Godot (`out/.gdignore`).

At every picture the tour also looks for words and panels that lie over each other
(`tools/overlap_check.gd`) and prints `AUTOPLAY OVERLAP` with the pair and the shared room. Read these lines:
an eye on hundreds of pictures misses four pixels.

### Every page, every size

`tools\pages.cmd` opens every page of the game with the longest things it can hold (`tools/page_book.gd`: all relics, changes, patents, orders, jobs,
contracts, ends, tips) and looks at each (`tools/page_look.gd`): a word or picture outside its card, its panel or the screen, a text that is cut, a text
over another one, a panel over a text, something to be read through an open page. It does that at ten sizes (1280x720, 1920x1080 and 2560x1440 are the same
size in units), in English, in Slovak and in a language that does not exist, in which every text is 35 percent longer. `--lang=trial` does it in the twelve languages to come with the texts of `tools/fonts/trial.csv`, `--lang=ja` in one of them. A sign that is in none of our fonts is a fault too. `--shots=` saves pictures.
`page_look_test.gd` does it in CI with the largest text, on a phone and with the long words.
**A new page or card goes into `PageBook` in the same change.** A card is a button with a box in it: put the box in with `Parts.into_card`, a button alone
does not grow with it.

`tools/rock_sheet.tscn` draws all rocks on one picture: a single tile, a patch and its edge.

How dark the pictures are: `tools\darkness.cmd out\autoplay_1280 mine_` prints for every picture with
that part in its name the percent of the pixels under 40 of 255. The pictures of `look_mines` are the same
mines on every run, `look_natures` shows the Kiln and the Vault of all seven natures.

To cover a new screen add a step function to `_tour()`.

## Performance bench

```
tools\bench.cmd 900
```

`tools/bench.gd` loads the real game with every upgrade bought, starts in the Kiln (the
heaviest layer: lava, vents, glow), lets the bot dig and sets off a dynamite blast next to
the miner every 40 frames. It prints average, p95 and worst frame time plus `Performance`
monitors, how the frame splits into scripts, the way to the drawing and the drawing (`FrameWatch.last_parts`), and what drawing costs on the processor and on the card. Vsync is off for the run. The argument is the number of measured frames. The last
measured numbers are in the README.

Two versions are best compared with `--fixed-fps 60` before the `--`: frame N then does the same work in
every run. The best time of each frame over ten runs, old and new in turns, hardly depends on what else
the PC does; the mean of a single run does (4.9 to 8.1 ms for the same version on a busy one).

`tools\balance.cmd again [profiles]` plays the first six careers of a profile one after the other: the
purse at every layer, what was spent, and how often each relic was picked when it lay next to another.
`tools\balance.cmd dives [careers] [cable] [style]` is the table of the first ten trips (money, depth, seconds,
what was met) and of the way to the shale and the first heart.
`tools\balance.cmd timeline [careers] [taste]` prints the minute at which every new rule, tool, enemy and place
is met first, the longest time without anything new, and how often every slip of the board was taken and done.
Taste is how the bot chooses: 0 with judgement, 1 blindly, 2 always the richer, 3 never any.
`tools\balance.cmd yield [mines] [layer 2-5, 0 all] [use]` plays eight minutes in every layer with the fixed lines
never used, used well and badly, and prints the money of a minute. See `docs/rigging.md`.

`tools\balance.cmd patents [careers] [cables 012345]` is the table of six cables and the eight sets of patents:
minutes to the heart and blackouts.
`tools\balance.cmd hearts [mines] [heart]` brings up every heart from the last winch, with a bot that knows its plan and
with one that plays the heavy heart everywhere. `tools\balance.cmd seven [careers]` plays careers up to the seventh heart
and prints when each came up, every time without anything new in the first three hours, how often each heart was lost and
why, and the poorest cable and drill somebody got on with.
`tools\balance.cmd ways [mines] [first seed]` counts the mines that cannot be finished with that kit (`tools/way_check.gd`): all
seven kinds with every number of hearts, endless rounds, the daily and the weekly dig. After any change to a generator, a room or a
place run it with 300 or more.
`tools\balance.cmd rounds [mines]` plays the Old Drum with and without the plans of the hearts, and one round of the endless mine
with each twist and with none.
`tools\balance.cmd relics [mines] [cable, -1 mixed] ["9,22"]` plays the same mines with every relic and
without one, with the kit of somebody who sees the Ember Hall for the first time. Worth is half the sum
of wins won, time saved and money gained, in percent. Under 40 mines it is mostly noise.
`tools\balance.cmd matrix [careers] [shifts 048] [cables 012345] [styles 01]` is the table of every cable
and style: minutes, wins, blackouts, the longest time the bot stood still and the purse. It wants 16
careers per cell. Set `BALANCE_THREADS=2` and start several with one cable each: script threads
share little, processes share nothing.

There is also `tools\balance.cmd [careers] [cable] [style] [shift] [goal]`: bot careers for every
cable type with first sale time, time to each layer, minutes, cuts and blackouts per layer,
burnt and frayed cables, spilled ore and the value lost. Styles: 0 careful, 1 careless (looks
at no gauge but the air, returns late), 2 greedy (a full bag on every trip, forgets that a
full bag and bends slow the winch). Goal: the layer that ends a career, 5 stops at the lock (the
default), 6 at the heart, with lifts down for who can pay them. `test/unit/balance_test.gd` asserts the bounds on a few seeds. `contract_test.gd`
lets the bot finish the contracts it understands, so a change of the generator cannot make
them impossible unnoticed.

## CI

`.github/workflows/ci.yml` on every push to `main` and every pull request (Ubuntu,
`chickensoft-games/setup-godot@v2`, Godot 4.7.2 without .NET, export templates included):

1. `gdformat --check`, `gdlint`
2. import, type check, all tests headless, coverage report
3. export Windows and Linux (full and demo), start both Linux builds headless for 120 frames;
   the demo must say that it is one
4. upload test reports and builds as artifacts

A second job runs the quick autoplay under `xvfb` at 1280x800 and uploads the screenshots.
It uses software rendering and is marked `continue-on-error`: it informs, it does not block.
