class_name NullBackend
extends PlatformBackend
## Backend for builds without a store SDK (editor, tests, itch, mobile).
##
## Everything works locally: achievements, stats, leaderboards and the item inventory are
## kept in one JSON file. Signals are emitted before the request call returns.

const LOCAL_PLAYER_ID: String = "local"
const MAX_ROWS_PER_BOARD: int = 100

## When true start_purchase grants the item at once. On by default in debug builds only,
## so a release build without a real store can never hand out paid items.
var simulate_purchases: bool = OS.is_debug_build()
var local_player_name: String = "Player"

var _path: String
var _achievements: Dictionary[String, bool] = {}
var _stats: Dictionary[String, float] = {}
var _boards: Dictionary[String, Array] = {}
var _inventory: Dictionary[int, int] = {}
var _owned_dlc: Dictionary[int, bool] = {}
var _catalog: Array[StoreItem] = []
var _rich_presence: Dictionary[String, String] = {}
var _lobby: LocalLobby = LocalLobby.new()
## The write that runs in the background, -1 when there is none.
var _writing: int = -1
## The best lists as they go into the file, empty when a list changed since.
var _boards_data: Dictionary = {}


## Empty path keeps everything in memory only.
func _init(storage_path: String = "") -> void:
	_path = storage_path


func _notification(what: int) -> void:
	# Its own functions can not be called any more in here.
	if what == NOTIFICATION_PREDELETE and _writing >= 0:
		WorkerThreadPool.wait_for_task_completion(_writing)


func backend_name() -> String:
	return "null"


func initialize() -> bool:
	_load()
	return true


func shutdown() -> void:
	_save()


func player_id() -> String:
	return LOCAL_PLAYER_ID


func player_name() -> String:
	return local_player_name


func unlock_achievement(id: String) -> bool:
	_achievements[id] = true
	return true


func is_achievement_unlocked(id: String) -> bool:
	return _achievements.get(id, false)


func set_stat_int(id: String, value: int) -> bool:
	_stats[id] = float(value)
	return true


func get_stat_int(id: String) -> int:
	var value: float = _stats.get(id, 0.0)
	return int(value)


func set_stat_float(id: String, value: float) -> bool:
	_stats[id] = value
	return true


func get_stat_float(id: String) -> float:
	return _stats.get(id, 0.0)


## Writes in the background: it is called in the middle of play, at every sale, and a file takes
## longer than a frame.
func store_stats() -> bool:
	if _path.is_empty():
		return true
	_finish_writing()
	_writing = WorkerThreadPool.add_task(_write.bind(_path, _to_data()))
	return true


func owns_dlc(dlc_app_id: int) -> bool:
	return _owned_dlc.get(dlc_app_id, false)


## Test and debug helper: pretend a DLC is owned.
func set_dlc_owned(dlc_app_id: int, owned: bool) -> void:
	_owned_dlc[dlc_app_id] = owned


func submit_score(
	board: String,
	score: int,
	details: PackedInt32Array = PackedInt32Array(),
	keep_best: bool = true
) -> void:
	add_local_score(board, LOCAL_PLAYER_ID, local_player_name, score, details, keep_best)
	_save()
	score_submitted.emit(board, true, _rank_of(board, LOCAL_PLAYER_ID))


## Adds or updates a row. Also used to seed fake rivals in tests and demos.
func add_local_score(
	board: String,
	id: String,
	display_name: String,
	score: int,
	details: PackedInt32Array = PackedInt32Array(),
	keep_best: bool = true
) -> void:
	var rows: Array = _boards.get(board, [])
	var row: Dictionary = {"id": id, "name": display_name, "score": score, "details": details}
	for index: int in rows.size():
		var existing: Dictionary = rows[index]
		if str(existing.get("id", "")) != id:
			continue
		var old_score: int = existing.get("score", 0)
		if keep_best and score <= old_score:
			return
		rows.remove_at(index)
		break
	_insert(rows, row)
	if rows.size() > MAX_ROWS_PER_BOARD:
		rows.resize(MAX_ROWS_PER_BOARD)
	_boards[board] = rows
	_boards_data = {}


func fetch_top(board: String, count: int = 10) -> void:
	leaderboard_received.emit(board, _entries(board, 0, maxi(count, 0)), true)


func fetch_around_player(board: String, before: int = 4, after: int = 4) -> void:
	var rank: int = _rank_of(board, LOCAL_PLAYER_ID)
	if rank == 0:
		leaderboard_received.emit(board, _entries(board, 0, before + after + 1), true)
		return
	var first: int = maxi(rank - 1 - maxi(before, 0), 0)
	var last: int = rank - 1 + maxi(after, 0)
	leaderboard_received.emit(board, _entries(board, first, last - first + 1), true)


func has_store() -> bool:
	return not _catalog.is_empty()


## The items this local store offers. A real backend gets them from the platform.
func set_store_catalog(items: Array[StoreItem]) -> void:
	_catalog = items


func list_store_items() -> void:
	store_items_received.emit(_catalog)


func start_purchase(item_def_id: int) -> void:
	var known: bool = false
	for item: StoreItem in _catalog:
		if item.def_id == item_def_id:
			known = true
	if not known or not simulate_purchases:
		purchase_finished.emit(item_def_id, false)
		return
	grant_item(item_def_id, 1)
	purchase_finished.emit(item_def_id, true)


## Adds items without a purchase (tests, debug menu, promo grants).
func grant_item(item_def_id: int, quantity: int = 1) -> void:
	var owned: int = _inventory.get(item_def_id, 0)
	_inventory[item_def_id] = owned + quantity
	_save()
	inventory_changed.emit()


func owned_items() -> Dictionary[int, int]:
	return _inventory.duplicate()


## There is no store page without a platform.
func open_store_page(_app_id: int = 0) -> bool:
	return false


func set_rich_presence(key: String, value: String) -> bool:
	_rich_presence[key] = value
	return true


func clear_rich_presence() -> void:
	_rich_presence.clear()


## What set_rich_presence stored, for tests and debug views.
func rich_presence() -> Dictionary[String, String]:
	return _rich_presence.duplicate()


func lobby() -> PlatformLobby:
	return _lobby


func refresh_inventory() -> void:
	inventory_changed.emit()


## Puts a row below every row with the same score or more: on a tie the older one keeps its
## place, as on Steam.
static func _insert(rows: Array, row: Dictionary) -> void:
	var score: int = row.get("score", 0)
	var place: int = rows.size()
	for index: int in rows.size():
		var other: Dictionary = rows[index]
		var other_score: int = other.get("score", 0)
		if other_score < score:
			place = index
			break
	rows.insert(place, row)


func _rank_of(board: String, id: String) -> int:
	var rows: Array = _boards.get(board, [])
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		if str(row.get("id", "")) == id:
			return index + 1
	return 0


func _entries(board: String, first: int, count: int) -> Array[LeaderboardEntry]:
	var result: Array[LeaderboardEntry] = []
	var rows: Array = _boards.get(board, [])
	for index: int in range(first, mini(first + count, rows.size())):
		var row: Dictionary = rows[index]
		var id: String = str(row.get("id", ""))
		var score: int = row.get("score", 0)
		var entry: LeaderboardEntry = LeaderboardEntry.create(
			index + 1, id, str(row.get("name", "")), score, id == LOCAL_PLAYER_ID
		)
		entry.details = _details(row.get("details"))
		result.append(entry)
	return result


func _save() -> bool:
	if _path.is_empty():
		return true
	_finish_writing()
	return _write(_path, _to_data())


func _finish_writing() -> void:
	if _writing >= 0:
		WorkerThreadPool.wait_for_task_completion(_writing)
	_writing = -1


## Nothing in it is changed later, a thread may read it. The lists are long and change seldom.
func _to_data() -> Dictionary:
	if _boards_data.is_empty():
		_boards_data = _boards_to_data()
	var inventory: Dictionary = {}
	for def_id: int in _inventory:
		inventory[str(def_id)] = _inventory[def_id]
	return {
		"achievements": _achievements.duplicate(),
		"stats": _stats.duplicate(),
		"boards": _boards_data,
		"inventory": inventory,
		"player_name": local_player_name,
	}


func _boards_to_data() -> Dictionary:
	var boards: Dictionary = {}
	for board: String in _boards:
		var rows: Array = []
		for row: Dictionary in _boards[board]:
			var copy: Dictionary = row.duplicate()
			copy["details"] = Array(_details(row.get("details")))
			rows.append(copy)
		boards[board] = rows
	return boards


static func _write(path: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


func _load() -> void:
	if _path.is_empty() or not FileAccess.file_exists(_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path))
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	_achievements = {}
	var achievements: Dictionary = Loose.dict(data.get("achievements"))
	for id: Variant in achievements:
		_achievements[str(id)] = str(achievements[id]) == "true"
	_stats = {}
	var stats: Dictionary = Loose.dict(data.get("stats"))
	for id: Variant in stats:
		_stats[str(id)] = float(str(stats[id]))
	_boards = {}
	_boards_data = {}
	var boards: Dictionary = Loose.dict(data.get("boards"))
	for board: Variant in boards:
		var rows: Array = []
		var stored: Variant = boards[board]
		if stored is Array:
			var stored_rows: Array = stored
			for item: Variant in stored_rows:
				if item is Dictionary:
					var row: Dictionary = item
					row["score"] = int(str(row.get("score", 0)).to_float())
					_insert(rows, row)
		_boards[str(board)] = rows
	_inventory = {}
	var inventory: Dictionary = Loose.dict(data.get("inventory"))
	for def_id: Variant in inventory:
		_inventory[str(def_id).to_int()] = int(str(inventory[def_id]).to_float())
	local_player_name = str(data.get("player_name", local_player_name))


## Details as stored in memory (packed) or as read back from JSON (array of numbers).
static func _details(value: Variant) -> PackedInt32Array:
	if value is PackedInt32Array:
		var packed: PackedInt32Array = value
		return packed
	var result: PackedInt32Array = PackedInt32Array()
	if value is Array:
		var items: Array = value
		for item: Variant in items:
			result.append(int(str(item).to_float()))
	return result
