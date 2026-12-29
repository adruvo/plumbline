class_name GameConfig
extends RefCounted
## The one place for store and platform ids. See docs/release.md.

## Used for file names and logs. Lower snake case.
const GAME_ID: String = "plumbline"

## The words of the play log for testers (docs/playtest.md): what one round of this game is
## called, and what its reach is counted in.
const PLAYTEST_ROUND: String = "trip"
const PLAYTEST_UNIT: String = "m"

## Steam app id of the full game. 480 is Valve's public test app (Spacewar).
const STEAM_APP_ID: int = 480

## While STEAM_APP_ID is still Valve's test app, the game must not write its stats,
## achievements or scores: they would land on the player's real Spacewar record.
const STEAM_TEST_APP_ID: int = 480

## Steam DLC app ids by the id used in game code.
const DLC_APP_IDS: Dictionary[String, int] = {
	"supporter_pack": 0,
}

## Mobile: the single non-consumable product that unlocks the full game.
const FULL_UNLOCK_PRODUCT: String = "full_game_unlock"

## Store items sold through the IapBackend. Value is the Steam Inventory item definition id.
## Every item has fixed, known content. No paid random rewards.
const STORE_ITEMS: Dictionary[String, int] = {
	"cosmetic_pack_1": 100,
}

## Leaderboard names exactly as created in Steamworks.
const LEADERBOARD_DAILY: String = "daily_seed"
const LEADERBOARD_WEEKLY: String = "weekly_seed"

## Stat api names exactly as created in Steamworks. Achievements: AchievementTable.
const STAT_ORE: String = "stat_ore"
const STAT_RUNS: String = "stat_runs"

const SUPPORTED_LOCALES: PackedStringArray = Languages.READY


## False for a Steam backend that still runs on the shared test app.
static func may_write_to_platform(backend_name: String, app_id: int = STEAM_APP_ID) -> bool:
	return backend_name != "steam" or app_id != STEAM_TEST_APP_ID


## True once the full game has its own app id: only then is there a store page to open.
## On the test app the page would be Spacewar's.
static func has_store_page(app_id: int = STEAM_APP_ID) -> bool:
	return app_id > 0 and app_id != STEAM_TEST_APP_ID
