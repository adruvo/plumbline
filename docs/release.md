# Release

How a game made from this template is sold, and what in that process needs the owner's
accounts. The Steam adapter has been run against the real Steam client with Valve's test
app 480 (`tools\steam_check.cmd`); `docs/steam-integration.md` lists what that proved and
what still needs an own app (purchases, score upload, overlay, a second player). Nothing
has been run against an own Steamworks app or Google Play yet.

## Model

| Platform | Model | In code |
| --- | --- | --- |
| Steam (Windows, Linux, Steam Deck) | Premium game, free demo as a separate app, optional DLC, optional item store | `Entitlements.Model.PREMIUM` |
| Google Play | Free download, one non-consumable purchase unlocks the full game | `Entitlements.Model.FREE_WITH_UNLOCK` |

Game code only asks `Platform.entitlements`:

```gdscript
if Platform.entitlements.is_full_game(): ...
if Platform.entitlements.owns_dlc("supporter_pack"): ...
if Platform.entitlements.owns("cosmetic_pack_1"): ...
```

Rules that hold for every game: no paid random rewards (no loot boxes, no gacha), every
product lists exactly what it contains, purchases can be restored.

## Checklist before a release

What was tried, and how, so the next version can do it again:

| Point | How |
| --- | --- |
| First launch | The exported exe with an empty `APPDATA`: full screen, the page with language, window and comfort |
| Language | The tours `look_menus` with and without `--language=sk`; every key has both languages (`theme_and_locale_test.gd`) |
| Old and broken saves | `old_saves_test.gd` opens every version since 1 in the real game, a half written file, a newer one, and dives of 0.15.0 and 0.16.0 |
| Settings | `menu_navigation_test.gd` and `settings_data_test.gd`: every row, saved and read back |
| Pad only, mouse only | The tours `pad` and `mouse` |
| Window sizes | The tours at 1280x800, 1600x720 (phone), 1600x900 and 1920x1080. A window larger than the screen shrinks |
| Leaving the window | Losing the focus opens the pause menu (`game_flow_test.gd`) |
| Quitting in a dive | Closing the window keeps the dive to the cell (`old_saves_test.gd`) |
| Credits, licences | Credits, button Licences: the texts come out of the export (`licence_texts_test.gd`) |
| No debug text | The exported exe, started by hand; prints only with `--autoplay` or `--bench` |

## Builds

```
tools\export.cmd          build\windows, build\linux          full game
tools\export.cmd demo     build\windows-demo, build\linux-demo  feature tag "demo"
```

The demo is the same project exported with `custom_features="demo"`. `is_demo()` is then
true, `is_full_game()` false and no DLC is owned. Limit content in game code by asking
`is_full_game()`; do not ship content the demo must not reveal (exclude it with the
preset's exclude filter).

Export templates for 4.7.2 must be installed (Editor > Manage Export Templates, or the
official `.tpz` from the Godot GitHub release). CI installs them itself.

## Steam

### Needs the owner

- Steamworks partner account, the app fee per game, tax and bank data.
- Creating the app, the demo app and DLC apps (each gets an app id) and their depots.
- Store pages, capsule art, age rating survey, review by Valve (allow days to weeks).
- A build machine login for SteamCMD (Steam Guard code on first login).

### GodotSteam

The GodotSteam 4.24 GDExtension is set up in `addons/godotsteam/`. Its binaries are not in
git (they contain Valve's Steamworks redistributables); `tools\fetch_godotsteam.cmd`
downloads the pinned release, and `tools\export.cmd` and CI call it. See
`docs/steam-integration.md` for the license reasoning, the verified calls and the update
steps.

To make a Steam build:

1. `tools\fetch_godotsteam.cmd` (once per clone).
2. Set `GameConfig.STEAM_APP_ID`. No `steam_appid.txt` is needed: the adapter passes the id
   to `steamInitEx`, and keeps the id Steam itself set when Steam starts the game.
3. Start the game with Steam running. The log line must say `Platform: steam`.
4. `tools\steam_check.cmd` must end with 0 failed (adjust the names at the top of
   `tools\steam_check.gd` to the game's stats, achievement and leaderboard first).
5. `tools\export.cmd` puts the GodotSteam library and `steam_api64.dll` /
   `libsteam_api.so` next to the executable. They must be in the depot.

If the extension is missing, Steam is not running, or the game is started with
`--no-steam` (or `NO_STEAM=1`), the game uses `NullBackend` and still works.

A demo is its own Steam app. Started from Steam it gets its app id from Steam, so the same
code serves the full game and the demo.

### Co-op

`Platform.backend.lobby()` creates and joins Steam lobbies and returns a
`SteamMultiplayerPeer` for Godot's high-level multiplayer; Steam relays the traffic, no
server and no port forwarding. Invites use the overlay friend picker. Nothing to set up in
Steamworks for lobbies. Usage and the local two window stand-in: `docs/steam-integration.md`.

### Store page and rich presence

- `Platform.backend.open_store_page()` opens the game's store page in the overlay, or in
  the browser when there is no overlay. Use it for the demo's "get the full game" button
  with the full game's app id.
- `set_rich_presence(key, value)`: for localized texts define tokens in Steamworks > Rich
  Presence and set the key `steam_display`.

### Demo

- Create the demo as its own app in Steamworks ("Associated Packages & DLC" > add demo).
- Upload the `demo` export with `ci/steam/app_build_demo.vdf`.
- Saves: decide per game whether the demo save carries over. Same Auto-Cloud root and file
  name make it carry over.
- The last screen of the demo and the main menu of a demo build have a "Wishlist the full
  game" button. It opens the store page
  of `GameConfig.STEAM_APP_ID` (overlay, else browser) only once that is the game's own app id
  (`GameConfig.has_store_page`). On 480, or with no platform that can open a page, it shows a
  toast that the page is not there yet and opens nothing. Nothing else is needed: setting the
  own app id switches it on.

### DLC

- Create each DLC in Steamworks; it gets an app id. Add it to `GameConfig.DLC_APP_IDS`.
- Ownership is asked with `isDLCInstalled` through `owns_dlc(id)`.
- DLC content ships in the base depot (unlock only) or in a DLC depot (extra `.pck` loaded
  with `ProjectSettings.load_resource_pack`). The template does not load packs by itself.

### Achievements and stats

- Define the 31 achievements in Steamworks > Stats & Achievements with the API names of
  `AchievementTable.IDS` (names and descriptions: the `ACH_*` keys of `locale/strings.csv`, en
  and sk), and the stats of `GameConfig`, then publish the Steamworks changes (they are not live
  before that). Icons: 64 by 64, earned and not earned, drawn in code like the rest.
- With the own app id in `GameConfig.STEAM_APP_ID`, `FeatKeeper.push` sends every achievement a
  player earned on this device before, at the main menu. Run `tools\steam_check.cmd` first.
- Code: `Platform.backend.unlock_achievement(id)`, `set_stat_int`, `add_stat_int`,
  `set_stat_float`, then `store_stats()` at checkpoints (end of run), not every frame.
- Stats are loaded by the Steam client before the game starts; nothing has to be requested.
- A stat marked "increment only" in Steamworks refuses a lower value: `set_stat_*` then
  returns false. An int stat cannot be written as float and the other way round.

### Leaderboards (daily seed runs)

- Create each board in Steamworks > Stats & Achievements > Leaderboards with the exact name
  in `GameConfig` (`LEADERBOARD_DAILY` is `daily_seed`). Choose sort order (descending for
  scores) and display type there. Set "Writes: Trusted" to off for a client-written board.
- For one board per day create boards from the game with a dated name instead, or keep one
  board and store the day in `details`. Decide per game; boards created by clients need
  `findOrCreateLeaderboard`, which the adapter does not call yet.
- Code: `submit_score(board, score, details)`, `fetch_top(board, count)`,
  `fetch_around_player(board, before, after)`; results arrive on `score_submitted` and
  `leaderboard_received`. `details` is up to 64 ints (seed, character, time).
- The weekly dig writes to `weekly_seed_<week number since 1970>` (`WeeklyRules.board`). Its
  list in the game comes from this device (`Platform.local_boards`), not from Steam.
- The seed for a daily run: `SimRng.daily_seed(year, month, day)` with the UTC date.
- Client-written scores can be cheated. Do not attach prizes to them.
- Without Steam, `NullBackend` keeps a local board in `user://platform_local.json`.

### Item store (Steam Inventory Service)

Used as the in-game store because Steam hosts everything: item definitions, checkout in the
overlay, ownership. No own server. `ISteamMicroTxn` is not used (it needs a web server).

Owner setup in Steamworks:

1. Enable the Inventory Service for the app (Steamworks > Community > Inventory Service).
2. Write the item definitions JSON (start from `ci/steam/inventory_itemdefs.example.json`)
   and upload it there. Each item: `itemdefid` (the number in `GameConfig.STORE_ITEMS`),
   `type` `item`, `name`, `description`, `price` (for example `1;USD499`, Steam converts
   currencies) or `price_category`, `icon_url`, `tradable` / `marketable` false unless a
   market is really wanted.
3. Do not define `generator`, `bundle` with random weights or `playtimegenerator` items
   that are sold: that would be a paid random reward.
4. Publish, then test with a real purchase on a developer account.

Code path: `Platform.iap` is a `PlatformInventoryIap` on Steam. `request_products()` gives
names and localized prices, `purchase(id)` opens the Steam overlay checkout, the item
arrives through an inventory result and `purchase_finished(id, true)` fires. If the player
closes the checkout, Steam sends nothing; the purchase stays pending and resolves on a
later inventory update. The store UI must not block on it.

Limits to know: the Inventory Service is trust based on the client side. For cosmetics that
is fine. Do not sell anything competitive through it.

### Cloud saves

Steam Auto-Cloud, no code: Steamworks > Cloud > enable, set quota, add a root for
Windows (`WinAppDataRoaming`, sub directory = `custom_user_dir_name`, pattern `save.json`)
and Linux (`LinuxXdgDataHome`, sub directory `godot/app_userdata/<name>` unless a custom
user dir is set; check the real path with a Linux build first). Sync `save.json` only, not
settings (they are per machine) and not `.bak` files.

### SteamPipe upload

```
tools\export.cmd
tools\export.cmd demo
steamcmd +login <build_account> +run_app_build <full path>\ci\steam\app_build.vdf +quit
steamcmd +login <build_account> +run_app_build <full path>\ci\steam\app_build_demo.vdf +quit
```

Replace the placeholder ids in `ci/steam/*.vdf` first. `SetLive` is empty on purpose: the
build is uploaded, then set live on a beta branch by hand, tested from the Steam client,
and only then moved to `default`. Automating the upload in CI needs the build account's
credentials as repository secrets (`config.vdf` / TOTP); not set up in this template.

### Steam Deck

Test at 1280x800 with a gamepad only (`tools\autoplay.cmd 1280x800` for layout, a real
Deck for input). The Linux export is what Deck runs natively. Deck Verified needs: all
text readable, gamepad glyphs shown, no launcher, on-screen keyboard for text entry.

## Google Play (free download, one unlock)

### Needs the owner

- Google Play Console developer account, identity verification, a payments profile.
- Upload key and Play App Signing, store listing, content rating, data safety form.
- For new personal accounts: the closed test with testers before production access.

### State

Export presets, signing through secrets, CI jobs, the Play Billing adapter and its tests are
in, see [mobile.md](mobile.md). No real purchase was made yet: that needs the Play Console.
`Entitlements.Model.FREE_WITH_UNLOCK` is chosen on mobile, and `is_full_game()` asks the
`IapBackend` for `GameConfig.FULL_UNLOCK_PRODUCT`.

Create the product as a one-time, non-consumable product with that id and test with license
testers before production.

## Before every release

- `tools\lint.cmd`, `tools\run_tests.cmd --headless`, `tools\coverage_report.cmd` green.
- `tools\screenshots.cmd` reviewed at all three sizes.
- Save from the previous public version loads (add it as a fixture).
- Version bumped in `project.godot`.
- Exported build started once by hand on each platform.
