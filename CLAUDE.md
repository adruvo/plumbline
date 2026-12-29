# Conventions for agents working in this repository

Plumbline: a mining roguelite on a cable. Godot 4.7.2 standard build (not .NET), GDScript
only. Read `docs/gdd.md` (the game) and `docs/architecture.md` (the code) first. Open work
is in `docs/plan.md`.

## Hard rules

- Static typing everywhere. `untyped_declaration`, `unsafe_property_access`,
  `unsafe_method_access`, `unsafe_cast` and `unsafe_call_argument` are errors in
  `project.godot`. Do not lower them; fix the code (typed locals, `is` checks before use).
- Game rules live only in `src/sim/` as `RefCounted` classes: no `Node`, no autoloads, no
  `Input`, no `Time`, no global `randi()` / `randf()`. Randomness through `SimRng`, time
  through `step()`.
- Autoloads never contain game rules. Put logic in a plain class and test it.
- No store or platform SDK calls outside `src/platform/` and `src/store/`. Game code asks
  `Platform.entitlements` / `Platform.iap` / `Platform.backend`.
- No paid random rewards. No `ISteamMicroTxn` (needs an own server).
- UI text is a translation key from `locale/strings.csv` with both `en` and `sk` filled.
  Never `to_upper()`, a unit, a plural or a sentence out of pieces by hand: `Phrase` does it (`docs/languages.md`).
  After a change of texts run `python tools/fonts/build_fonts.py`.
- Every screen must work with keyboard, gamepad, mouse and touch: set a first focus, keep
  focus states visible, open modals with `UiOverlay.open` and close with `UiOverlay.close`.
- Never use the em dash or en dash characters anywhere. Plain hyphen only.
- Commits: short imperative subject, no AI attribution, no Co-Authored-By lines.
- Never chain tests and `git push` in one command. Run, read the result, then push.
- Documents go in `docs/`. Update them in the same change as the code.
- No secrets, keys, personal e-mail addresses or local user paths in the repository.
  Only assets whose license allows redistribution, with the license file next to them.

## Commands (Windows, from the repository root)

```
tools\lint.cmd                       gdformat --check, gdlint, compile all scripts
tools\lint.cmd --fix                 reformat first
tools\run_tests.cmd --headless       all tests, exit 0 = green (this is what CI runs)
tools\run_tests.cmd --headless res://test/unit/save_store_test.gd
tools\coverage_report.cmd            every non-view class must be named in a test
tools\autoplay.cmd [WxH]             full played tour (15 to 30 min), screenshots in out\autoplay
tools\autoplay.cmd WxH kiln          one part: quick, start, career, kiln, vault, deep, finale, modes, charts, rooms, walls, poses, extras, first_en, first_sk, surface, pad, mouse, look, moments, miner, pages, yard, trips, tales, jobs, ground, tools, rigging
tools\autoplay.cmd WxH career --no-shots   without pictures, for frame times
tools\screenshots.cmd                the same at 1920x1080, 1280x800 and 2560x1080
tools\bench.cmd [frames]             real game under dynamite blasts, frame times
tools\balance.cmd [careers] [cable] [style] [shift] [goal]  bot careers: time to first sale, blackouts per layer
tools\balance.cmd again [profiles]   careers 1 to 5 of one profile; "relics [mines] [cable]": what each relic is worth
tools\balance.cmd timeline [careers] [taste]   minute of every new thing, the longest gap, how the slips of the board were taken
tools\music_export.cmd [theme]        every theme as WAV and spectrogram in out\music, with measures
tools\build_theme.cmd                regenerate src\ui\theme\main_theme.tres
tools\export.cmd [demo]              release builds in build\
tools\playtest_zip.cmd              zip of the Windows build for testers, after the export; docs\playtest.md
tools\playtest.cmd <folder>|bots     short summary of play logs; bots: five bad bots write some
tools\android.cmd debug|run|log       Android debug APK, install and start, see docs\mobile.md
tools\build_icon.cmd                 redraw assets\icon from tools\icon_art.gd
tools\build_store_art.cmd <folder> [--ideas]   every picture of the Steam page and library, docs\shop-page.md
tools\shop_shots.cmd <folder> [sk]    the eight screenshots of the shop page
tools\trailer.cmd <folder> [sk]       films the shots of the trailer and cuts them to its music
tools\fetch_godotsteam.cmd           download the GodotSteam binaries (once per clone)
tools\steam_check.cmd                check the Steam adapter against the running Steam client
```

`GODOT_BIN` overrides the Godot executable. Lint needs `pip install "gdtoolkit==4.5.0"`.

## Workflow

1. Make the change with tests. New class outside the view folders: add a unit test that
   names it, or `tools\coverage_report.cmd` fails.
2. `tools\lint.cmd`, then `tools\run_tests.cmd --headless`.
3. Anything visible changed: run `tools\autoplay.cmd` and look at the PNG files yourself.
   The UI must look deliberate at 1920x1080 and at 1280x800.
4. After adding a script with `class_name`, the class cache must be refreshed
   (`godot --headless --path . --import`); the tool scripts do it for you.

## Gotchas found while building the template

- Godot's default `ui_accept` / `ui_cancel` have no gamepad button. They are overridden in
  `project.godot`; keep the override.
- `Control.set_anchors_preset` on a node that is not laid out yet gives a zero sized
  control. Use `set_anchors_and_offsets_preset`.
- Do not tween the position of a container child: the container sets it. Slide a node
  that is placed by anchors (see `Juice.slide_in`).
- A `SceneTree` script run with `-s` cannot use autoload names in `_init`. Tools that need
  autoloads work in `_process`.
- Folders `out/`, `build/` and `reports/` hold a `.gdignore` so Godot does not import
  screenshots and builds. Keep those files.
- gdUnit4 `scene_runner` scenes must not call `SceneRouter.go_to`: it would replace the
  test runner's scene. Scene changes are covered by the autoplay smoke run.
- Typed parameters reject freed objects at the call site. Hold possibly freed nodes in a
  `Variant` and check `is_instance_valid` first.
- `Array(SOME_CONST)` is folded into one constant array for every call. Add `.duplicate()` before
  changing it (`MineBeds` lost a bed with every mine until it did).
- gdtoolkit 4.5.0 parses everything used here, including typed dictionaries. If a newer
  syntax breaks `gdformat`, avoid the syntax.

## Mobile

- Read `docs/mobile.md` first. Never make or commit a release key.
- New full screen UI: `SafeArea.keep(content)`, not the background. A page or overlay is built
  on `PhonePage.frame(self)` instead (its phone layout: drawn larger, lists through
  `PhonePage.fill`); look at it with `--phone` at 1600x720 and 1680x720. Phone-only choices ask
  `Mobile.is_phone()`. Nothing is opened directly inside an application notification.
- `AudioStreamWAV.loop_end` is the last frame, not the length: `total` crashes on Android.
- After a change to `src/store/play_billing_iap.gd` keep `FakePlayBilling` equal to the plugin.

## Steam

- Read `docs/steam-integration.md` before touching `src/platform/steam_*.gd`.
- The binaries in `addons/godotsteam/win64` and `linux64` are fetched, never committed.
- Tools run with `NO_STEAM=1`. Only `tools\steam_check.cmd` uses the real Steam client; run
  it after every change to `SteamBackend` and keep `FakeSteam` equal to the
  real signatures. It must not print or store the Steam id or the player's name.
- Steam answers arrive in `tick()`. `FakeSteam` does the same; tests pump with `tick()`.

## Changing shared pieces

- Save format: bump `SaveMigrations.CURRENT_VERSION`, add one step, one fixture, one test.
  Never edit an old step.
- Theme: edit `Palette` / `ThemeBuilder`, run `tools\build_theme.cmd`, commit the `.tres`.
- New setting: field in `SettingsData` (default, read, write, reset), setter and apply in
  `Settings`, a row in `settings_screen.gd`, keys in the CSV, tests for all three.
- New platform feature: add it to `PlatformBackend` with a local `NullBackend` version and
  tests first, then to `SteamBackend` and `FakeSteam`, then document it in `docs/release.md`.

## Plumbline specifics

- The cable is the game. Rope rules live in `CableRope` (integer grid, 4 units per tile).
  Any change there needs `test/unit/cable_rope_test.gd` green, including the random walk
  test that checks the rope never passes through rock.
- Numbers (prices, hit points, cable lengths) are in `src/data/`. After changing them run
  `tools\balance.cmd` and keep `test/unit/balance_test.gd` green: every bot career must
  still get through the gate on every cable type, with the first sale in the first minute.
- `MineSim` talks to the view only through `events` (one tick) and `dirty_cells`. New
  feedback goes into `MineFeedback`, never into the sim.
- `mine_sim.gd` is close to the 600 line lint limit. Put new rules in `MineCable`,
  `MineStrand`, `MineMagnets`, `MineLiving`, `MineHeart`, `MineDig`, `MineHalls`, `MineShift`, `MineHazards`, `MineFluids`, `MineItems`,
  `MineAir`, `MineRunner`, `MineFork` or a new static helper.
- Staging of a moment (light, whip, wave, the slow approach of the camera) goes into `MineMoments`. The camera
  itself is `MineView._follow`; a swing of the picture comes only from `MineFeedback._blow` for rare blows,
  nothing that happens often may move it (`still_camera_test.gd`). A new HUD instrument is a
  `HudDial.Face`; a new pose of the miner goes into `MinerFrames` as numbers, never as a picture; a new part for sale needs a `_show_<part>` in `PartDemo` (`moments_test.gd`).
- No upgrade, relic or cable may let the player ignore the cable (length, bends, heat, cuts).
- Layer 4 belongs to `VaultGenerator` with its own random numbers. Its magnet ribs must keep
  a free lane (`mine_vault_test.gd`).
- The miner must never lie under a HUD panel: a new panel goes into `GameHud.blockers()`,
  then run `tools\autoplay.cmd WxH walls`.
- Layer 5 belongs to `DeepGenerator`, also with its own random numbers. Healing never closes a
  tile with the cable, a piton or the miner in reach (`mine_living_test.gd`).
- The ending must stay decided by the cable: strain comes from length pulled, bends and the
  beat (`MineHeart`), never from a fight.
- A change of `MineGenerator` changes every seed: run `contract_test.gd`, the contracts are
  fixed mines. Every hot seam must keep a cool column (`mine_world_test.gd`).
- `NatureGenerator` goes over a finished mine with its own random numbers. Every nature must keep
  a way down on every seed (`chart_test.gd`). The old contracts do not use it.
- `TopsoilGenerator`, `LivingGenerator` and `VerbGenerator` go over a finished mine too, never over a contract.
  The beds move no ore; every soft bed digs like dirt, every living one like bone.
- Open space is dark and rock is light, in every bed. A new bed or wall color: run the tours `ground_beds` and
  `ground_living`, read the `AUTOPLAY CONTRAST` lines and look at the frames in greyscale.
- A new relic has to fit `RelicTable` as "changes how the cable is laid"; add it to
  `MineBot.RELIC_TASTE` and run `tools\balance.cmd relics`.
- What the demo holds is decided only in `DemoRules`.
- A running descent is saved. New state in `MineSim` goes into `MineSnapshot` too.
- One-shot actions (shop, piton, dynamite) are polled with `is_action_just_pressed` in
  `MinerHands.read`, with the two cable tools (send, strike). A script that presses them from a timer must send a real `InputEvent`
  (see `tools/autoplay.gd`), `Input.action_press` from a timer is missed.
- A canvas shader's `COLOR` already holds texture times vertex color in `fragment()`.
  Do not multiply by `texture(TEXTURE, UV)` again (see `RockShader.CODE`).
- While `GameConfig.STEAM_APP_ID` is 480 the game writes no stats, achievements or
  scores to Steam (`GameConfig.may_write_to_platform`). Keep every new platform write
  behind `game.platform_writes()`.
- All art and sound is made in code (`TileAtlas`, `MineActors`, `SurfaceView`, `HudIcon`, `Emblem`,
  `MineSounds`). No image or audio files.
