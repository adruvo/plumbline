# Architecture

Godot 4.7.2 (standard build), GDScript only, statically typed everywhere. Plumbline is
built on the shared Adruvo game template, so the rules below are about keeping game rules
testable and keeping store and platform code out of the game. The game itself is described
in [gdd.md](gdd.md); the map of its classes is at the end of this page.

## Layers

```
src/sim/        Pure rules. RefCounted only. No Node, no singletons, no engine time.
src/data/       Plain data and file formats: GameConfig, save store + migrations, settings data.
src/core/       Engine helpers without game rules: juice, hit-stop,
                input glyphs, procedural sounds, dev tool hook.
src/platform/   PlatformBackend interface, NullBackend (local), SteamBackend (GodotSteam adapter).
src/music/      The own music: themes as notes, the voices that render them, the player that mixes.
src/playtest/   The play log for testers. Knows no game, see [playtest.md](playtest.md).
src/store/      Entitlements and the IapBackend interface (NullIap, PlatformInventoryIap, PlayBillingIap).
src/autoload/   Thin singletons that connect the layers to the engine.
src/ui/         Theme, screens and widgets.
src/game/       The game view. Reads input, steps the sim, draws, adds juice.
```

Which folder may use which (`layer_test.gd` reads it from the code in every CI run, so a wrong
use does not get in):

| Folder | may use besides itself |
| --- | --- |
| `data` | nothing |
| `sim` | `data` |
| `core` | `data` |
| `music` | `core`, `data` |
| `platform` | `core`, `data` |
| `store` | `core`, `data`, `platform` |
| `autoload` | `core`, `data`, `platform`, `store`, `music` |
| `playtest` | `autoload`, `core`, `data` |
| `ui`, `game` | everything |

The same test keeps `Input`, `Time`, `OS` and the global random numbers out of `sim`, and every file
under 500 lines. Eight older files are longer: their length today is written down there as their limit,
so they can only shrink.

Nothing outside `src/platform/steam_backend.gd` and `src/platform/steam_lobby.gd` may call
Steam. `tools/steam_check.gd` is the one tool that does, to check the adapter.

## The sim rule

Everything that decides the outcome of the game lives in `src/sim/` as `RefCounted` classes:

- no `Node`, no autoload access, no `Input`, no `Time`, no global `randi()`;
- randomness only through `SimRng` (seeded, state can be saved and restored);
- time only through `step()` calls. The view turns frame time into steps with `FixedTick`.

This makes a run reproducible from its seed (daily runs, replays, bug reports) and lets unit
tests run thousands of ticks in milliseconds. `MineSim` is stepped by `Game` in the real
game, by `MineBot` and `Career` in the balance test and by `MenuWorld` behind the menu.

## Autoloads

Order in `project.godot` matters (later ones use earlier ones).

| Name | File | Job |
| --- | --- | --- |
| `Events` | `src/autoload/events.gd` | Signal bus only. No state. |
| `Settings` | `src/autoload/settings.gd` | Loads `user://settings.cfg` into `SettingsData`, applies it at boot and on change. |
| `Platform` | `src/autoload/platform.gd` | Owns `backend`, `iap`, `entitlements`. Pumps SDK callbacks. |
| `Save` | `src/autoload/save.gd` | Holds the loaded save dictionary; files are handled by `SaveStore`. |
| `Audio` | `src/autoload/audio.gd` | Pooled SFX and UI players, music player, automatic button sounds. |
| `InputHints` | `src/autoload/input_hints.gd` | Tracks the last used device for glyph hints. |
| `Mobile` | `src/autoload/mobile.gd` | Android back button, safe area changes, phone UI switch. See `docs/mobile.md`. |
| `SceneRouter` | `src/ui/scene_router.gd` | Scene changes behind the cage door (`LiftDoors`, a plain fade with reduced motion), global toast, dev tools hook. |

None of them contain game rules. Each keeps its logic in a plain class that is unit tested
(`SettingsData`, `SaveStore`, `SaveMigrations`, `InputGlyphs`, `PlatformFactory`, ...).
`InputHints` was added to the list in the original brief because device tracking needs
`_input` and fits none of the others.

## Platform and store

```
game code
   |  Platform.entitlements.is_full_game() / owns_dlc(id) / owns(product)
   |  Platform.iap.purchase(product) / request_products()
   |  Platform.backend.unlock_achievement / set_stat_int / submit_score / fetch_top ...
   v
Entitlements ----> IapBackend ------------> NullIap                (editor, tests, no SDK)
     |                  \-----------------> PlatformInventoryIap   (Steam Inventory Service)
     v                                              |
PlatformBackend <-----------------------------------/
     |---- NullBackend    local JSON: achievements, stats, leaderboards, inventory
     \---- SteamBackend   GodotSteam through Object.call(), only if the extension is loaded
```

- `PlatformFactory.create()` uses `SteamBackend` only when `ClassDB.class_exists("Steam")`,
  the singleton exists, Steam was not switched off (`--no-steam` or `NO_STEAM=1`) and
  `steamInitEx` reports success. Otherwise `NullBackend`.
- The GodotSteam 4.24 GDExtension is in `addons/godotsteam/`; its binaries are fetched by
  `tools\fetch_godotsteam.cmd`, not committed. The adapter is checked against the real
  Steam client with `tools\steam_check.cmd`. Details: `docs/steam-integration.md`.
- Every tool script runs with `NO_STEAM=1`, so tests never touch a real Steam account.
- `PlatformBackend` covers: achievements, stats (int and float), DLC ownership,
  leaderboards (`submit_score`, `fetch_top`, `fetch_around_player`) and the hosted item store
  (`list_store_items`, `start_purchase`, `owned_items`), the store page
  (`open_store_page`) and rich presence. Answers that need the
  network arrive as signals. Connect before calling: `NullBackend` emits before the call
  returns, `SteamBackend` on a later `tick()`.
- The game is for one player. The lobby of the template went with 0.27.0.
- Cloud saves are Steam Auto-Cloud: configured in Steamworks, no code.
- `ISteamMicroTxn` is deliberately not used. It needs an own web server.
- No paid random rewards. Every `StoreItem` / `StoreProduct` has fixed, listed content.
- Business models (`Entitlements.Model`):
  - `PREMIUM` (desktop): the purchase is the unlock. The demo is a separate export with the
    feature tag `demo` (`OS.has_feature("demo")`). DLC is asked from the platform.
  - `FREE_WITH_UNLOCK` (mobile): free download, one non-consumable product
    (`GameConfig.FULL_UNLOCK_PRODUCT`) unlocks the full game through the `IapBackend`.
- In `NullBackend` and `NullIap` purchases succeed only in debug builds
  (`simulate_purchases`), so a release build without a real store never hands out paid items.

Game code asks `owns(...)` and never calls a store SDK.

## Save

`SaveStore` (JSON):

- every file has an integer `version`; `SaveMigrations.migrate()` upgrades step by step
  (`_v1_to_v2` to `_v5_to_v6`) and fills keys that are missing;
- atomic write: write `save.json.tmp`, parse it back, move the old file to `save.json.bak`,
  rename the temp file over `save.json`;
- recovery: broken main file is moved to `save.json.corrupt` and the backup is used; with
  no usable backup the game starts with defaults; a file from a newer build is kept as
  `save.json.newer` and never overwritten in place;
- `SaveStore.last_status` tells what happened, `Save` turns it into a toast.

`Save.save_soon()` writes a copy in the background and is used for every save in the middle
of play; `Save.save_game()` waits and is for leaving and quitting. A running descent is copied
into the save data every 8 seconds and written every 32, and written at once when the window is
closed or the game is put to sleep.

To change the format: bump `CURRENT_VERSION`, add one migration step, add
`test/fixtures/saves/vN.json` and a test. Old steps are never edited.

## Settings

`SettingsData` holds the values; `Settings` applies them: master / music / SFX volume (the
UI bus follows SFX), window mode, vsync, UI scale (`content_scale_factor`), language,
reduced motion, color-safe palette flag (also the hazard signs), simple effects (`Juice.simple_effects`, for weak machines), fewer
flashes, whether the first launch screen was answered, and input bindings. The first launch
screen is `SettingsScreen` with `first_launch` set: language, size and the comfort options. Bindings
are stored as `InputEvent` objects in the config file, only for actions the player changed.
`ui_*` actions are not rebindable so menus always work.

## UI

- Base size 1920x1080, stretch mode `canvas_items`, aspect `expand`. 1280x800 (Steam Deck),
  16:10 and ultrawide get more space instead of bars. Layout uses containers and margins,
  never fixed screen positions.
- The smallest font in the theme is 24 px, which is 16 px on a 1280x800 screen. A test
  enforces it.
- `ThemeBuilder` builds the theme in code from `Palette`; `tools/build_theme.cmd` saves it
  to `src/ui/theme/main_theme.tres`, the project default theme. Fonts: Big Shoulders for
  titles, buttons and numbers, Outfit for text (both OFL).
- The UI is made of things from the winch house. `MaterialBox` is a `StyleBox` with a painted
  nine-patch: plank (button), enamel (main action), iron plate (page), crate board (card), paper
  and note (charts). On paper use its inks, never the light text colors. One page has one enamel
  button.
- `Emblem` holds a picture for every relic, cable and shop part, as short recipes on a 24 px
  grid. A new relic, cable or part needs a recipe; `look_test.gd` counts them and compares them.
- `UiArt` runs the painter of all these pictures on a worker thread when the menu opens, and
  draws the letters of the pages ahead, one kind of label a frame (`warm_words`). Pages build a
  few rows per frame while they fade in: a page may not cost a whole frame when it opens.
- Every screen works with keyboard, gamepad, mouse and touch: a first focus is set on
  open, focus states are visible, `UiOverlay` locks the screen below a modal, does not draw it and
  gives the focus back on close.
- A card is a button with a box in it, put in with `Parts.into_card`: a button alone does not grow with
  its box. A page that does not fit a desktop is drawn smaller (`PhonePage`). `page_look_test` checks all pages.
- `ui_accept` and `ui_cancel` are overridden in `project.godot` to add gamepad A and B.
  Godot's defaults have no gamepad button for them.
- Texts are translation keys from `locale/strings.csv` (en, sk). No literal UI text in code. Numbers, units, joined texts and
  capitals go through `Phrase`, the fourteen languages and their fonts are in [languages.md](languages.md).
- Pieces that several screens share (dim, label, button, purse) are in `Parts`.
- On a phone the instruments, the purse, tips and toasts are larger (`HandScale`, the `PHONE_`
  numbers in `GameHud`), and a long tip breaks into two lines. The row of dials has to stay above
  the band the miner stands in (`moments_test.gd`). Every page with a `PhonePage.footer`
  is in `Toast.PARTS`: a toast may stand in a gap of its head and over nothing else of it.
- Toasts (`Toast`, hosted by `SceneRouter`) come one after another, never twice the same, and
  never lie over a panel in the group `Toast.AVOID` (the last screen, shop, pause menu, a
  question, the relic, cable and chart screens, the big words of the HUD with their dark band,
  the tip line, and the whole ride up with the heart) nor over anything to read or press in a
  page of the group `Toast.PARTS`: a toast stands at the top, else in the nearest gap of the top
  row, else at the bottom, else in any gap, and waits when there is no room (`Toast.spot`). An
  achievement (`Events.feat_earned`) has a plate of its own with a medal. An
  achievement earned on the last dive therefore comes after the ending, not over it.
- The main menu steps out (its parts go see-through) while a page that fills the screen is open
  (contracts, ledger, settings, credits, the first launch): its big title showed through behind
  the title of the page.
- On a phone the main menu and every page and overlay (contracts, ledger, credits, settings,
  pause, shop, the question, the relic, cable and chart screens, the last screens) sit in a
  `PhonePage`: they fill the safe area and are drawn up to 1.4 times larger, only as large as
  the page fits. Lists take the height that is left (`PhonePage.fill`), the back button of a
  list page moves up beside its title (`PhonePage.footer`), buttons are at least 88 units high
  before the zoom (`PhonePage.touch`), the main menu has them two by two. The cable and chart
  cards hold less on a phone; what the chosen card does stands under the row, a tap chooses a
  card and a second tap or the button takes it. Desktop pages are not touched by any of it.
- Hints (`HintBar`) follow the device in hand. On a pad the three moves are one key, `LS`.
- Motion goes through `Juice` presets and respects the reduced motion setting.

## Dev tools

`DevTools` reads arguments after `--` and attaches a tool node from `tools/`:
`--autoplay=smoke` (scripted playtest with screenshots) and `--bench=N` (performance bench).

**Hitches.** `FrameWatch` measures the real time of every frame during the autoplay. Work that
may take long leaves a note in it (`FrameWatch.span`), and the tour fails with the cause when a
frame of play takes more than 50 ms or a change of scene more than 350 ms. `--no-shots`
plays the same tour without saving a picture, and lists every frame over 17.5 ms: what is gone
then came from the camera. The shop is built once, behind the black screen before a descent, and
then only hidden (`ShopScreen.shelved`, `UiOverlay.META_KEPT`); building it at every visit stopped
the game for 23 to 52 ms. The save after a sale is written in the frame after the sale. Found and fixed
with it: the "slowest frame" of 120 to 150 ms in older tours was the tool saving its own
screenshot; the game itself stopped for 0.8 s at the first descent (sounds made in code, now
started in the background at launch), for about 1 s on every return to the menu (its mine was
dug ahead again, now it goes on) and for 10 to 17 ms at every sale (the save file). Chunks of
the mine are painted when the camera comes near, not all at once. A change of scene takes under
50 ms: `DescentStart.dig_early` digs the mine in the background while the screen fades,
`SceneRouter` reads the scene file meanwhile, a new mine is lit row by row over a few frames
(`MineView._light_rows`), and the big touch controls are painted one a frame.
The swap itself is spread over frames behind the black screen (`SceneRouter._swap`): the new
scene is built in one frame, the old one freed in the next, the new one started in the third,
and the HUD is laid out a frame after the mine (`Game._hud_waits`), the touch controls after
that. What opens over a new mine (the choice of cable, a chest that was open) waits for the
frame after the HUD (`Game._later`, one a frame, play waits for them), and the shaders of the
mine and the vignette are parsed once per launch, not with every new scene. What a new scene
leaves for the end of its first frame is noted as "deferred" in the tour report.

The `tools/`, `test/`, `docs/`, `ci/` folders and gdUnit4 are excluded from exports.

## Plumbline classes

### Rules (`src/sim/`, `src/data/`)

| Class | Job |
| --- | --- |
| `Tiles`, `UpgradeTable`, `RelicTable`, `CableTable` | Data: tile kinds with hit points and armor, ore values, 17 upgrade lines, 30 relics, 6 cable types |
| `RoomTable`, `ContractTable`, `ShiftTable`, `DemoRules` | Data: room shapes and contents, contract goals and kits, the eight shifts and the prices of deeper starts, what the demo holds |
| `MineWorld`, `MineGenerator`, `VaultGenerator`, `DeepGenerator` | The tile grid with its rooms, items and water; building it from a seed. Layers 4 and 5 have their own generators and random numbers, so a change there leaves the upper layers and the contracts alone |
| `PlateGap` | Whether the gap in a plate leads on, or into the wall of a room: asked before a plate is laid, by `CareerGenerator` and `NatureGenerator` |
| `NatureTable`, `NatureGenerator` | The seven natures of a mine. The generator goes over a finished mine, adds the newer rooms and nests and then the nature, with its own random numbers and only on plain ground, so old seeds keep their shape |
| `BedTable`, `MineBeds`, `TopsoilGenerator`, `LivingGenerator`, `CurioTable` | The beds of ground over the Kiln and in the Living Rock: what they are made of, where they lie in a mine (worked out of its seed and `MineWorld.bed_plan`; the plan is saved, so a mine of 0.17.0 keeps its thin beds), laid into a finished mine together with the eight rooms near the surface and the small finds. Never in a contract |
| `VerbGenerator`, `RoomSpot` | The last pass over a finished mine: bunkers for the runner, drums for the tuning hammer; and the search for free ground both passes use |
| `MineRunner` | The bag that climbs the cable alone: loads with their place on the cable, slowed, sawing and wearing at every bend, dropped by a cut, paid at the winch. State in `MineSim.runner`, saved |
| `MineFork` | The tone that runs up the cable from the miner: how far bends let it carry, and what each thing beside the cable does when it hears it. State in `MineSim.fork`, saved |
| `MineRigging`, `FixedLine` | The fixed lines: a tree of tied off cables that hangs from the winch, the ring on it, how fast he goes along it, what it costs. State in `MineSim.rigging`, saved. `MineSim.rope` is only the live cable from the ring on. Rules in `docs/rigging.md` |
| `RigHands`, `RigLoads`, `RigRules`, `RigFinds` | What the piton button does to the lines; the bags on the hoist; what each layer, hunter and falling rock does to a line; how the pieces are found. Static functions on a `MineSim`, numbers in `RigTable` |
| `LodeTable`, `RigLodes` | The lodes: where a lump or a seam is laid beside the way down, what gives way to it is made good, lumps that hang themselves on a line, veins. State in `MineSim.rigging.lodes`, saved |
| `RigJobs` | The two jobs of the board that ask for a fixed line: a marked lump that hangs still at bends, a bag up from a mark |
| `RigPrey` | The hunters that go for a line while something climbs it; hooks in `MineHunter` |
| `RigCraft` | How `MineBot` uses the lines: not at all, well or badly |
| `Chart`, `OrderTable`, `OrderRules` | The three mines on offer after the first win; the goal that comes with one and who judges it |
| `CableRope` | The taut cable: pivots at tile corners on a grid of 4 units per tile, wrap and unwrap as the end moves, relax after a tile breaks, length, corner count, pitons. A taut cable lies on the line between two tiles: `cells()` gives the open one, on either side |
| `LightField` | Which tiles the lamp lights and which were seen |
| `Loadout` | Gear numbers from upgrade levels, relics and the cable type |
| `MineSim` | One descent: moving, digging, air, cargo, the winches, counters (`tally`), events for the view |
| `MineCable` | What the cable does: stretch, weight, sawing, heat, fraying, spilling, cut ends and splicing |
| `MineStrand` | What the strand does while it lies: roots, cracks of a brittle cable, grubs, ore on the trolley |
| `MineMagnets` | Layer 4: what magnet rock holds, sparks, pulse stones |
| `MineDig` | What the miner does with his hands: digging, loosening rock, pitons, dynamite |
| `MineLiving` | Layer 5: holes that heal, glands, valves, and what sits in the rock of a bed: air sacs, knots, resin |
| `MineHeart` | The finale: strain of the cable while the heart hangs on it |
| `HeartRule` and `HeartSwinging`, `HeartBroken`, `HeartFloating`, `HeartClinging`, `HeartWaking`, `HeartListening` | How the heart of each kind of mine comes up; numbers and names in `HeartTable` |
| `HeartCraft` | How the bot brings each of them up |
| `Journey`, `JourneyGround`, `JourneyCraft` | A mine about its own heart, see [journeys.md](journeys.md): the base of all, where the places lie, how the bot plays them. Shapes in `JourneyShapes` |
| `JourneySwing`, `JourneyBells`, `JourneyBob` | The Hollow mine: he swings against walls, gongs and an iron ball |
| `JourneyScales`, `JourneyStones`, `HeartWeighed` | The Faulted mine: he weighs ore, stones and the halves of the heart |
| `JourneyLocks`, `HeartTowing` | The Drowned mine: wheels, tubs, buoys and a barge; its heart swims ahead of him |
| `JourneyPoles`, `JourneyLanes`, `JourneyCrane` | The Iron mine: his pole, the lanes and the clamps, how the bot finds a way through them, the crane that takes the heart |
| `JourneyForge`, `JourneyChannel`, `LavaFlow` | The Burning mine: pots, moulds and the chain, where a channel belongs, and lava that runs drop by drop and is stone where it stops |
| `JourneyEar`, `BeatRow` | The Living mine: drums, the rows of beats and how far off an answer may be |
| `JourneySecond`, `Second...` | What a place asks for once its first half is solved, one class for each kind (41): goal and keys for the bot, save, and the next one |
| `HeartLeaning`, `HeartSnags` | The Clinging heart of a journey: he leans away from the wall that draws it. Three times on the way up a heart takes hold of the rock |
| `HeartKiln`, `HeartHearing` | The Waking and the Listening heart of a journey: plates that lead the lava off, and rows he gives back |
| `JourneyTries` | Another try at such a mine: the places he solved in it are still open, and he begins at the winch under them |
| `OutfitRules` | What money buys for one mine; prices in `OutfitTable` |
| `GreatWinch` | Which hearts hang in the yard and what they open; a mine knows it as `MineSim.gifts` |
| `EndlessRules`, `PaidHelp` | The mine under the heart: rounds, mixed rock, the pack of the last descent, when it is over; what money buys beside the shop |
| `TwistRules`, `TwistTable` | What is different in a round under the heart: laid out where it begins, carried like a relic, gone with the round; in a mine with a heart of its own from one winch to the next |
| `DrumRules`, `DrumGenerator` | The Old Drum: walls of cable that unwind, a band of every layer, a heart that turns into the next one on its way up |
| `PatentRules`, `PatentTable`, `PerkRules` | Which patents hang in a hall, who may take or change one; their records; what every relic and patent does in the mine, asked for in one place |
| `RelicShelf` | Which closed relics a miner has opened, and what an order opens |
| `PatentCraft` | How the bot chooses a patent and works with it |
| `MineHalls` | Which winch is near, arriving at one, the halls between the layers |
| `MineShift` | The rules of the harder shifts |
| `MineRows`, `MineEvents` | Where everything lies in a mine; the kinds of events a sim tells about, and their list |
| `TripDealer`, `TaleTable`, `JobTable` | One dealer for everything a trip has: the five openings of a new player one after the other, then one tale, what else lies on the way, and two slips for the board. A tale and a job are one row of data each. Laid into the running mine at the winch, never by a generator, so no seed and no contract changes; in a career and in the endless mine (there all tales come again) |
| `MineTales`, `TaleRules`, `GroundRules`, `LateRoom` | The state of the tales of a trip (`MineSim.tales`, saved with the descent; the profile keeps what was told and met); people, rooms and tools; what the ground does by itself: map, tremor, vein, knocking, flood, eruption, the quiet hours; where a room is laid |
| `JobBoard`, `JobSlip`, `JobPlaces`, `JobRules` | The two slips at the winch and the one he has with him (`MineSim.board`, saved); where this mine has room for a job; the one rule of every kind, see [board.md](board.md) |
| `MineHaul` | What hangs on the cable besides the heart: chest, man, bell, and what a cut does with it. State in `MineSim.haul` |
| `CareerGenerator` | The last hand on a mine of a career: Slate Landing, and what a common mine borrows from the natures |
| `MineHunter` | The body and the senses of a beast: sleeps, hears, seeks through rock, gets ready, holds on, flees |
| `HunterHabit`, `HuntMole`, `HuntEel`, `HuntSalamander`, `HuntCrab`, `HuntWarden`, `HunterTable` | What each of the five is after and what it does at the cable, one file each, and their numbers |
| `HunterPack` | The two beasts of a trip together: who lives there, what they do to each other, what the winch, the heart and the hammer ask about them |
| `CableHold` | A place in the middle of the cable that is held: hooked, hauled aside, sat on, let go |
| `FoeCraft` | What the bots do about the beasts |
| `StakeRules` | What a blackout costs, and the pack in the next mine that gives it back |
| `HunterRoad` | The way of a creature to a rattle: steps from every cell around it, round lava, wood and boulders |
| `TripLog`, `ShopAdvice` | What held the miner back on a trip; the one part of the shop that is worth its money now, and why |
| `MineHazards` | Falling rock, gas, dynamite, crystals |
| `MineFluids` | Water, lava and steam vents. Water falls, and on flat ground runs up to 12 cells to a lower place, so it rests level |
| `MineItems`, `MineAir` | Drops, things in rooms, selling; air use and blackouts |
| `ContractRules` | Starts the mine of a contract and judges it from the counters |
| `WeeklyRules` | The daily and the weekly mine: seed, kit, cable, shift, board names |
| `CableWay` | How much cable the way down takes from winch to winch and to the heart |
| `MineSnapshot` | A running descent to and from plain data for the save file |
| `Profile` | Money, levels, records, seen hints; the shop rules |
| `GoalRules` | What the goal panel asks for: buy now, save for, a cable, the next depth |
| `NextGoal` | The line on every last screen that says what to go for next: the goal panel before the first heart, then a closed shift, the weakest seal, an open contract, the endless depth |
| `AchievementTable`, `AchievementRules` | The 31 achievements (Steamworks api names) and who earned them, from the profile and the counters of one mine |
| `MineBot`, `BotCraft`, `RelicTaste`, `Career` | Players made of code (`MineBot.Style`: careful, careless, greedy): plays descents and shops, for the balance test, the autoplay, the bench and the menu background |

`MineCable`, `MineMagnets`, `MineLiving`, `MineHeart`, `MineDig`, `MineHalls`, `MineShift`, `MineHazards`, `MineFluids`,
`MineItems` and `MineAir` hold static functions on a
`MineSim`, so the state of a descent stays in one object that `MineSnapshot` can save.

The sim reports what happened as events (`MineSim.Ev`, a `Vector4i` of kind, x, y, value)
that are valid for one tick. Nothing in the sim knows about sound or pixels.

### View (`src/game/`, `src/ui/main_menu/`)

| Class | Job |
| --- | --- |
| `DescentEnd` | Records, scores, rewards and the last screen when a descent is over |
| `DescentStart` | Which descent the scene opens: a saved one, a new one, a contract, the next endless round |
| `HeartEnding` | The ending: the ride up with the heart and the words that fit the run |
| `Game` | The scene: input to sim steps, events to `MineFeedback`, overlays, saving |
| `MinerHands` | What the player asks of the miner, read from the input actions once a frame and handed to the sim tick by tick; the key names in tips |
| `MineView` | Chunks, lighting shader, camera; holds `SurfaceView`, `MineActors`, `MineFx` |
| `RockShader` | The canvas shader of the rock and back wall. A role per tile kind (`role_of`) says how loud it may be: plain rock is calm inside and detailed at its edge, ore and danger keep their full color, the back wall is dark and of another hue with two cave depths that move slower than the camera. Under the shale it mixes in the colors of `DeepLook` |
| `BoulderArt`, `LavaArt` | Faceted boulders, gravel and gems; four frames of liquid rock |
| `MineDebris` | Pieces cut from the tile that broke, which bounce and lie on the floor, sparks and dust clouds, in fixed buffers |
| `EndPicture` | The picture over the results: the fallen miner, the heart, the ride home |
| `WorkshopView` | The room of the winch house behind the shop (drum wound with the cable of the miner, owned parts on the wall, the part in focus on the bench), and the wall and table behind the cable and chart choice |
| `MenuPost` | The hanging board and the post behind the buttons of the main menu |
| `MineProps`, `FindArt` | Station, lava, steam, items, the cut cable end; `FindArt` paints the station and the finds once |
| `MinerFeet` | Steps and landings to hear, on grass, rock or flesh. It only listens to the sim |
| `MineMusic` | Which theme and which of its layers a descent asks for: place, stretches with and without the tune, danger, the way home, the ending. See [music.md](music.md) |
| `GameMood` | Ambience loop and tint per layer, the edge of the screen in danger, the lamp going out on a blackout, the grinding of the bends while the winch pulls (`grind_db`) |
| `SurfaceView`, `SurfaceArt`, `SurfaceFront` | The surface: sky, hills, headframe and winch house painted once in code (`SurfaceArt`), drawn with parallax and small motion, birds over the hills; turf, hatch, flowers and the waiting miner lie in front. It turns the hour with every trip and hands light and weather to its children |
| `HeadFrame` | The headframe with its wheel, in front of all that was earned. The fuller the yard (`YardPlan.fullness`), the more the things and people behind it step back and the more light falls on the winch and the miner |
| `HomeTable`, `Homestead` | Things the player has built for the yard: price, the layer they open in, how garden and orchard grow with the trips. Part of the profile (`home`), changes no rule of the mine |
| `HomePainter`, `HomeArt`, `HouseArt`, `HomeScreen`, `HomePicture` | How they and the state of the winch house are drawn, and the page in the winch house that sells them |
| `MineNotes` | Tells the play log what happens in the mine, in the words of this game |
| `YardPlan` | What the yard shows of a player: every part, cable, relic, heart, the depth record and the wealth of the town, read from the profile and never written back; also the hour and the weather of a trip |
| `SkyHour` | The light of an hour (evening, night, dawn, day, gold): sky ramps, sun, moon, stars, lamps and the tint of hills, town, yard and ground |
| `YardView`, `YardArt`, `YardTools`, `TownArt` | The things that were earned, standing in the yard, and the five sizes of the town behind it. Painted on a worker thread (`YardArt.prepare`), which may never read a texture back. What is new pushes up out of the ground |
| `YardFolk`, `FolkArt`, `FolkRig` | Who lives there (`FolkRig` paints every person on the bones of the miner: a large head with a face, a silhouette of their own): the keeper, the dog, smith, porter, scholar, children, hens, cat, crow, fireflies and butterflies. They sleep, shelter and cheer |
| `YardWeather`, `YardSound` | Rain, wind, mist and snow over the yard; birds, crickets and rain to hear, fading on the way down |
| `HeartArt` | The heart in four frames of a beat, small for the mine and large for the ending |
| `JourneyView`, `JourneyThings`, `JourneyFeedback`, `JourneyFeedbackDeep`, `JourneyFeedbackLate`, `JourneyLocksPlay`, `JourneyPolesPlay`, `JourneySecondPlay`, `JourneyThirdPlay`, `JourneyFourthPlay`, `JourneyHallPlay`, `JourneyForgePlay`, `JourneyBurningPlay`, `JourneyEarPlay`, `JourneyLivingPlay`, `JourneyHeartPlay`, `JourneySecondFeedback` | The places of a journey: the great pictures, what moves in them, what is heard and said (`JourneySounds`) |
| `PixelSign` | Every arrow, ring, frame and dashed line of the mines, painted in whole pixels: nobody draws one with lines |
| `JourneyArt`, `JourneySwingArt`, `JourneyScalesArt`, `JourneyLocksArt`, `JourneyPolesArt`, `JourneyForgeArt`, `JourneyEarArt`, `JourneySecondArt` | Their pictures, painted off the main thread and taken up one texture a frame |
| `OutfitScreen` | The page with the outfit before a mine |
| `DeepLook`, `ChamberLook` | The colors of the Kiln, the Vault and the Living Rock (rock, hollow, rim, unseen rock) and of the seven chambers (skin, wall, vessels, light). Pure data; `deep_look_test.gd` keeps them apart |
| `HeartRoom`, `HeartRoomArt`, `HeartLandmarkArt` | The chamber of the heart behind the miner: the great thing of its nature (ribs, a pendulum, a fault, a shell, a magnet, falls of lava, mushrooms), the vessels to the walls, broken cables and helmets of those before. Dark until somebody looks in, dead when the heart is gone. Painted once on a worker thread when layer 5 begins; until then the room stays dark, nobody waits for it |
| `PixelCanvas` | Draws boards, beams, discs and dithered ramps into an image on the art grid |
| `VaultView` | Field lines, pulse rings and arcs of layer 4, over the rock; rings that would lie under a HUD panel (`MineView.covered`) are not drawn, they showed through its glass |
| `LivingView` | Scars, glands, valves and the heart of layer 5, over the rock |
| `FirstView`, `KeeperSays` | The things of the first five trips (lamp and map, chest, knocking, the man, the vein), each with a sign that comes through the rock, and what the keeper says: before each trip what is new, after it how that went, else a line that fits what happened |
| `TaleView`, `TaleArt`, `HunterView`, `HunterArt` | The tales in the mine (people, machine, star, bird, cracks, speaking tube) and the five hunters, five frames each, with the light that comes through the rock before them; `HunterMarks` draws their signs (rings, embers, sparks, stitches, dust), `HunterBadge` the plate at the edge of the screen for one that is out of sight. Painted ahead while the clouds are |
| `RigView`, `RigLineView`, `RigIronView`, `RigSackView`, `RigArt`, `RigFeedback` | The fixed lines. `RigView` has one `RigLineView` for each (tarred cable, one mesh of `RigLineMesh` for each; its shader reads the light, sways it and glows, so it is built again only when the way of the line changes) with its `RigSackView` when a weight hangs on it, one `RigIronView` with the irons, knots and hoists of all, and draws the ring, the bags and the picture of the next press; `RigArt` holds the pixel pictures, `RigFeedback` words, dust and sounds (`RigSounds`) |
| `RigLodeView`, `LodeArt` | The lodes: the glow through the rock, the painted lump of each ore, the threads of ore in the walls of its room |
| `MinerPainter`, `MinerFrames`, `MinerRig`, `MinerSenses` | The miner. `MinerFrames` holds the poses as numbers (where every joint is in every frame), `MinerRig` paints one of them into a 64x64 picture with outline, light from the lamp side and a bag that fills, once, and keeps it; `MinerRig.prepare` paints the common ones ahead. `MinerPainter` chooses the frame for the time and turns the hanging body with its swing. `MinerSenses` tells from the sim what he should fear (a loose boulder, gas, a burning stick); it only looks |
| `LooseCable` | A cable nobody holds: a chain of points that falls, whips, lies on the rock and comes to rest. The stump on the winch and the end on the harness after a cut are two of them; at rest they cost nothing until the rock changes |
| `LooseLine` | One such cable as a retained line: drawn again only while it moves |
| `MineWater` | The water: one body with a skin that swells, runs down at an open side and shades with the depth, light on its ground, threads where it falls |
| `SaleShow` | A sale: the ore jumps from the bag into the cart piece by piece and flies to the purse as coins. The money is counted by the sim at once, `GameHud.hold_money` only lets the number wait for the first coin |
| `TileAtlas`, `TileOverlays`, `TilePalette`, `VaultTiles`, `LivingTiles`, `GrownTiles` | Paints the color atlas and the normal + glow atlas in code. `GrownTiles`: glowing rock, coals and nerves, whose drawing runs on over nine tiles |
| `MineChunk` | 4 by 4 tiles drawn once, redrawn only when a tile in it changes: rims, worn corners, joints between kinds of rock, pictures on the back wall (`BackDecor`, `LivingDecor`) |
| `BackWall` | The rock behind the tunnels as one layer under the chunks, moved a little slower than the rock (parallax), lit by the same shader |
| `BackDecor` | Three pictures per layer for the back wall, painted into the atlas, and where they may hang |
| `OreGlow` | The halo of ore in its own color, stronger the deeper it lies. Drawn only when the camera reaches other cells or the rock changes, it breathes in its shader |
| `MineLight` | The light and field textures of `RockShader`: eases only the rows around the camera and only while something changes, see "Lighting" |
| `MineMotes` | Dust, embers, sparks and spores in the open tunnels, near and far |
| `MineActors` | Cable, miner, pitons, falling rock, dynamite, gas, the two arc gauges; the bends under the last piton, which slow the winch, are drawn as warm knuckles that grind while the winch pulls |
| `MineFx` | Fixed size particle, hit mark and floating text buffers; rising words are kept inside the safe area, off the HUD panels (`MineFx.off_panels`, toward the middle) and never stand on each other (`MineFx.stacked`); a warning in words is drawn smaller than a number (`WORDS_SIZE`, `NUMBER_SIZE`) |
| `MineFeedback`, `RockSounds` | Event to particles, sound, banner, tip, and the rare swing of the picture with its hit-stop; which rock sounds how |
| `CableFeedback`, `CableToolsView` | The same for the runner, the tuning hammer and the small finds; the bags on the cable, the tone that runs up it, open skins |
| `GroundArt`, `GroundSounds` | The rooms near the surface, bunker, drum and last lamp, the small finds for mine and shelf; the sounds of the soft beds and of both tools |
| `GameHud`, `HudGauges`, `HudDial`, `DepthCounter`, `HudBanner`, `GaugeBar`, `HudIcon` | The HUD as instruments of brass and enamel. `HudDial` draws every round one in a single canvas shader (`Face`: air clock, drum of cable, ore behind glass, flame, strands, strain) with a number plate; `alarm` makes it grow, turn red, ring and beat (it only grows with reduced motion). `DepthCounter` rolls its digits. `HudGauges.start_legend` hangs one short note at a time under the gauge it explains and waits while a banner is up; its rect is a blocker like every panel. `HudBanner` hangs its plate on chains in the top slot between gauges and purse, shrinks its words to fit and never reaches the band the miner stands in. `GameHud.hush` holds toasts back while the lamp goes out; `HudIcon` also has a picture for every upgrade (`HudIcon.UPGRADES`) |
| `MineMoments` | Stages the great moments over the mine: the wave of light at a new layer, a parted cable that whips away, a chest that opens, the heart torn loose, the first look at the yard, breath in front of the mouth. `handle` gets every sim event after `MineFeedback`; it never decides anything |
| `DemoOutlook` | The seven hearts and what the full game has on top, on the last page of the demo |
| `PartDemo`, `DemoStage` | The moving pictures of the shop: what a part does now and what it does one level up |
| `CableScreen`, `CablePreview` | The choice of cable with a moving picture of each; the shift and start buttons step on when pressed and show where they stand ("2 / 9", "Change") |
| `ChartScreen`, `ChartMap` | The choice of a mine. The three mines are dug on worker threads and drawn as maps; the chosen one is handed to the game. "No heart from such a mine yet" wraps beside "Dig here", a test keeps every card's words inside the card in both languages |
| `GameChoices` | What the player picks around a descent: chart, cable, one of two relics, and what an order says |
| `StrandView` | Roots, grubs and the ore of the trolley along the cable |
| `ContractsScreen` | The contract board in the menu |
| `PhonePage` | The layout of a page: on a desktop it only shrinks what does not fit; on a phone it fills the safe area, drawn larger, lists take the height, the focused row is scrolled into sight (the follow of a `ScrollContainer` misses a zoomed page, but has to stay on: it lets keys and pads go to rows out of sight) |
| `LicencesScreen`, `LicenceTexts` | The full text of every licence: Godot and all its parts, the fonts, GodotSteam. The exports carry the files (`include_filter`) |
| `LedgerScreen`, `CreditsScreen` | The seals of each cable, the natures and the achievements (rows built a few per frame, so opening it does not stop a frame); who made the game and the licenses |
| `FeatKeeper` | Keeps new achievements in the profile with a toast, and sends them to the platform when it may be written to |
| `HazardMarks` | With the color-safe setting, a sign over every hazard so none is told by color alone |
| `Languages`, `Phrase`, `WorldFonts` | The languages, their own names and the first choice; plural forms, units and joins; the fonts for Cyrillic, Chinese, Japanese and Korean |
| `ShopWords` | What is told about a part; on a phone two lines that every language has to fit |
| `ShopCard`, `ShelfBox` | One part on the wall of the winch house, and the board it hangs on: five groups, each lit or dark. The two tools that are found lie on a shelf of their own |
| `ShopScreen`, `RelicPopup`, `RunEndScreen`, `TouchControls`, `MouseHand` | Overlays, touch input, and digging with nothing but a mouse. Under the shop cards two `PartDemo` pictures show the selected part now and after the purchase (not on a phone). The wall has a column per group |
| `PatentView` | The two machines of a hall on their chains |
| `PlaceRule`, `TipReasons` | What a place asks for, for panel, pause and plate, and when it is said again; whether the reason of a tip is still there |
| `FoldedWords` | Lines of words that are drawn by hand: rising words, the plates of the touch buttons |
| `PauseMenu` | Resume, settings, menu, giving up; beside them the cable, shift and relics of this mine and the controls of the device in hand |
| `TouchKey`, `TouchArt` | One thing to touch (wheel, drum, tool lid) and its painted pictures |
| `MenuWorld` | The live mine behind the main menu: it opens on the yard of the player with the miner hanging in the shaft on the cable from the wheel, then the camera goes down with him. A day of the yard takes five minutes there |

Lighting: `MineLight` copies the sim's light and explored arrays into a 31 by 232 RGBA
texture (eased, so light glides; `LightField.version` says when there is anything new, and rows that
have settled are left alone): R lamp light, G explored, B glints of ore
beside the lamp, A dusk light that falls down shafts open to the sky (recomputed when a tile
changes); in the Kiln the same channel holds the glow of hot rock and lava, in the Vault
the field of magnets, sparks and pulse stones. The
canvas shader on the chunks does the rest: a lamp cone toward the facing direction with a
soft spill past the line of sight, per pixel shading from the normal atlas, ambient for
explored rock, a cool dim silhouette for rock nobody has seen, and glints from the glow
channel (ore winks faintly even outside the light). Ore keeps a part of its color in the dark, more
of it the deeper it lies, and danger that shines by itself (`RockShader.LOUD`: hot rock, lava, crystal,
magnets, sparks) is held back under layer 2: what the player came for must catch the eye first.

Color: from the Kiln down rock, hollow and rim have a color each (`DeepLook`), given to the shader as
three matrices with a layer in every column, so a pixel costs one multiplication. The Kiln is grey ash
round a dark red hollow and only what is hot is orange; the Vault is blue steel round dull brass; the
Living Rock has the colors of its beds round deep blue. The hollow is always darker than the rock, so
it is told apart without any color. A mine of another nature leans to the color of its heart, by hue and
not by light. The lip of rock beside a hollow is bright whether the lamp is there or not. Success is
measured: `tools\darkness.cmd` counts the pixels under 40 of 255, a normal picture stays under 55 percent.

Scale: a tile is 16 world units and 28 art pixels. The game runs at zoom 7, so one art
pixel is 4 screen pixels at 1920x1080. The miner, the heart and everything on the surface are
painted on the same 28 px grid.
Wavy strata are laid over plain rock per pixel in `RockShader`; where two kinds of plain rock
meet, `MineChunk` draws teeth of one into the other so a vein has a grown edge.

Motion: `MineActors` presses the miner down on a landing, stretches him when the winch pulls and
sets the cable humming (`pluck`). All of it is off or small with reduced
motion. `GameMood.lamp_power` dims the headlamp while the air runs out. Nothing that covers a large part of
the picture beats or flickers: the edge of danger stands, a flash colors only the rim, a wave of
light is faint (`MineMoments.CALM`).

The picture stands still: the camera follows the miner and does nothing else, no shake, no nudge, no zoom. There
is no code for a shake and no slider any more (`layer_test.gd`, `still_camera_test.gd`). On the heaviest blows (cut,
blast near him, a boulder on his head) `HitStop` holds the time for less than a tenth of a second, with 20 s of rest after
each. Weight belongs to what is hit: dust, chips, sparks, the body of the miner.

What is said over the mine has one director, `MineVoice`, see [voice.md](voice.md). The master bus ends in a hard limiter at
-1 dB (`default_bus_layout.tres`), so loud moments do not clip.

Long work never shares a frame: `Game.do_later` runs one queued step per frame. Taking a chart
uses it (keep the chart, begin the mine and bind the view, open the cable screen), because the
three together were one frame of 32 to 57 ms. The next endless round does too (sim, view, banner).

A table of packed arrays names them: `[PackedVector2Array([...])]`, as a `static var`. A plain
`[...]` inside an `Array[PackedVector2Array]` stays an untyped array, and typed code then reads
memory that is not its own: a garland in the yard once had a billion bulbs, or crashed the game
(`typed_data_test.gd`).

### Saving

Save version 4 adds `mine` (the `Profile`) and `run` (a `MineSnapshot`, empty when no
descent is in progress). `Game.store_progress()` fills both; the file is written at the
surface, after a purchase, on leaving to the menu and when a descent ends.

### Platform writes

`GameConfig.may_write_to_platform()` is false while the Steam app id is still Valve's test
app 480. Achievements are still earned and kept in the profile (`feats`); `FeatKeeper.push`
sends all of them once writing is allowed. `Game` skips stats, achievements and score uploads, so playing a development
build never changes the player's Spacewar record. Reading (the daily board) still happens.
`Platform.local_boards` is a `NullBackend` that keeps the weekly best list on this device,
also when Steam runs; nothing in it leaves the computer. On a tie the older row keeps its
place, as on Steam, and the last screen reads the whole local list, so the attempt just made
is shown under the top three even when it only ties them.
The demo's "Wishlist the full game", on its last screen and in its main menu (shown only in a
demo build), opens the store page only with an own app id (`GameConfig.has_store_page`); on 480
it says so in a toast.
The daily board is named `daily_seed_<UTC date>`; with an own app id those boards have to
exist or be created by the backend, see `docs/release.md`.
