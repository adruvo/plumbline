# gdlint: disable=function-name,max-public-methods
class_name FakeSteam
extends RefCounted
## Stand-in for the GodotSteam 4.24 singleton: the same method names, argument order, return
## shapes and signal signatures as the real extension (checked against its ClassDB and
## source, and through tools\steam_check.cmd). Lets SteamBackend be tested
## without Steam. Like the real thing, answers to requests arrive in run_callbacks().

signal leaderboard_find_result(leaderboard_handle: int, found: int)
signal leaderboard_score_uploaded(success: bool, this_handle: int, this_score: Dictionary)
signal leaderboard_scores_downloaded(
	message: String, leaderboard_handle: int, leaderboard_entries: Array
)
signal inventory_result_ready(result: int, inventory_handle: int)
signal inventory_full_update(inventory_handle: int)
signal inventory_start_purchase_result(result: String, order_id: int, transaction_id: int)
signal inventory_request_prices_result(result: int, currency: String)

const STEAM_ID: int = 76561190000000001
const FRIEND_ID: int = 76561190000000002

## Property of the real singleton: how many detail ints a downloaded entry carries.
var leaderboard_details_max: int = 0

var init_status: int = 0
var init_app_ids: Array[int] = []
var callbacks_run: int = 0
var calls: PackedStringArray = PackedStringArray()
var achievements: Dictionary[String, bool] = {}
var stats: Dictionary[String, float] = {}
var dlc: Array[int] = []
var boards: Dictionary[String, int] = {"daily_seed": 11}
var rows: Array[Dictionary] = []
var items: Dictionary[int, int] = {}
var prices: Dictionary[int, int] = {100: 499, 999: 100}
var prices_result: int = 1
var purchase_starts: bool = true
var purchase_completes: bool = true
var destroyed: Array[int] = []
var overlay_enabled: bool = false
var rich_presence: Dictionary[String, String] = {}
var left_lobbies: Array[int] = []
var shut_down: bool = false

var _next_handle: int = 1
var _results: Dictionary[int, Array] = {}
var _queue: Array[Callable] = []


func steamInitEx(app_id: int = 0, _embed_callbacks: bool = false) -> Dictionary:
	calls.append("steamInitEx")
	init_app_ids.append(app_id)
	return {"status": init_status, "verbal": "fake"}


func steamShutdown() -> void:
	calls.append("steamShutdown")
	shut_down = true


func getSteamID() -> int:
	return STEAM_ID


func getCurrentGameLanguage() -> String:
	return "polish"


func getPersonaName() -> String:
	return "Fake Player"


func getFriendPersonaName(steam_id: int) -> String:
	return "Fake Player" if steam_id == STEAM_ID else "Rival %d" % steam_id


## Delivers what was queued before this call; answers queued meanwhile wait for the next.
func run_callbacks() -> void:
	callbacks_run += 1
	var batch: Array[Callable] = _queue.duplicate()
	_queue.clear()
	for callback: Callable in batch:
		callback.call()


func setAchievement(achievement_name: String) -> bool:
	achievements[achievement_name] = true
	return true


func clearAchievement(achievement_name: String) -> bool:
	achievements[achievement_name] = false
	return true


func getAchievement(achievement_name: String) -> Dictionary:
	return {"ret": true, "achieved": achievements.get(achievement_name, false)}


func setStatInt(stat_name: String, value: int) -> bool:
	stats[stat_name] = float(value)
	return true


func getStatInt(stat_name: String) -> int:
	var value: float = stats.get(stat_name, 0.0)
	return int(value)


func setStatFloat(stat_name: String, value: float) -> bool:
	stats[stat_name] = value
	return true


func getStatFloat(stat_name: String) -> float:
	return stats.get(stat_name, 0.0)


func storeStats() -> bool:
	calls.append("storeStats")
	return true


func isDLCInstalled(dlc_id: int) -> bool:
	return dlc.has(dlc_id)


func findLeaderboard(leaderboard_name: String) -> void:
	calls.append("findLeaderboard:" + leaderboard_name)
	if boards.has(leaderboard_name):
		_queue.append(leaderboard_find_result.emit.bind(boards[leaderboard_name], 1))
	else:
		_queue.append(leaderboard_find_result.emit.bind(0, 0))


func uploadLeaderboardScore(
	score: int,
	keep_best: bool = true,
	details: PackedInt32Array = PackedInt32Array(),
	this_leaderboard: int = 0
) -> void:
	calls.append("upload:%d:%s" % [score, keep_best])
	rows.append({"score": score, "steam_id": STEAM_ID, "global_rank": 1, "details": details})
	var result: Dictionary = {
		"score": score, "score_changed": 1, "global_rank_new": 1, "global_rank_prev": 0
	}
	_queue.append(leaderboard_score_uploaded.emit.bind(true, this_leaderboard, result))


func downloadLeaderboardEntries(
	start: int, end: int, type: int = 0, this_leaderboard: int = 0
) -> void:
	calls.append("download:%d:%d:%d" % [start, end, type])
	var entries: Array = []
	for row: Dictionary in rows:
		var entry: Dictionary = row.duplicate()
		entry["ugc_handle"] = 0
		# The real extension leaves "details" out unless leaderboard_details_max is set.
		if leaderboard_details_max <= 0:
			entry.erase("details")
		entries.append(entry)
	_queue.append(leaderboard_scores_downloaded.emit.bind("", this_leaderboard, entries))


func loadItemDefinitions() -> bool:
	calls.append("loadItemDefinitions")
	return true


## Returns the handle at once; the result arrives later, as in Steam.
func getAllItems() -> int:
	calls.append("getAllItems")
	var handle: int = _new_result(_all_items())
	_queue.append(inventory_full_update.emit.bind(handle))
	_queue.append(inventory_result_ready.emit.bind(1, handle))
	return handle


func getResultItems(this_inventory_handle: int = 0) -> Array:
	if destroyed.has(this_inventory_handle):
		return []
	return _results.get(this_inventory_handle, [])


func destroyResult(this_inventory_handle: int = 0) -> void:
	destroyed.append(this_inventory_handle)


func startPurchase(purchase_items: PackedInt64Array, quantity: PackedInt32Array) -> void:
	calls.append("startPurchase:%d" % purchase_items[0])
	if not purchase_starts:
		_queue.append(inventory_start_purchase_result.emit.bind("failure", 0, 0))
		return
	_queue.append(inventory_start_purchase_result.emit.bind("success", 5, 6))
	if purchase_completes:
		var def_id: int = purchase_items[0]
		var owned: int = items.get(def_id, 0)
		items[def_id] = owned + quantity[0]
		# A finished purchase gives a result with only the new items.
		var bought: Array = [_item_row(def_id, quantity[0])]
		_queue.append(inventory_result_ready.emit.bind(1, _new_result(bought)))


func requestPrices() -> void:
	_queue.append(inventory_request_prices_result.emit.bind(prices_result, "EUR"))


func getItemsWithPrices() -> Array:
	var result: Array = []
	for def_id: int in prices:
		result.append({"item": def_id, "price": prices[def_id], "base_price": prices[def_id]})
	return result


func getItemDefinitionProperty(definition: int, name: String) -> Dictionary:
	if not prices.has(definition):
		return {"property": "", "success": false}
	return {"property": "%s of %d" % [name, definition], "success": true}


func isOverlayEnabled() -> bool:
	return overlay_enabled


func activateGameOverlayToStore(app_id: int = 0, store_flag: int = 0) -> void:
	calls.append("overlayStore:%d:%d" % [app_id, store_flag])


func setRichPresence(key: String, value: String) -> bool:
	rich_presence[key] = value
	return true


func clearRichPresence() -> void:
	rich_presence.clear()


func _all_items() -> Array:
	var result: Array = []
	for def_id: int in items:
		result.append(_item_row(def_id, items[def_id]))
	return result


func _item_row(def_id: int, quantity: int) -> Dictionary:
	return {"item_id": def_id * 10, "item_definition": def_id, "flags": 0, "quantity": quantity}


func _new_result(result_items: Array) -> int:
	var handle: int = _next_handle
	_next_handle += 1
	_results[handle] = result_items
	return handle
