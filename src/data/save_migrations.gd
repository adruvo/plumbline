class_name SaveMigrations
extends RefCounted
## Save format versions and the chain that upgrades old files step by step.
##
## To change the format: bump CURRENT_VERSION, add _vN_to_vN+1, add it to migrate(),
## add test/fixtures/saves/vN+1.json and a test. Never edit an old step.
##
## v1: {version, score}
## v2: {version, best_score, runs}
## v3: {version, profile: {best_score, runs, pickups}, unlocked: [], daily: {}}
## v4: v3 plus mine: {} (Profile: money, upgrade levels, records) and run: {} (a descent
##     in progress as a MineSnapshot, empty when there is none)
## v5: v4 plus trial: {} (a contract in progress: {contract, run}). mine gains cables_owned,
##     cable, contracts_done and deepest_layer. A running descent keeps its old snapshot,
##     MineSnapshot digs the new layer under it when it is restored.
## v6: v5 plus weekly: {} (best score by week number). mine gains shifts_open and shift.
## v7: mine gains hearts and best_endless. A running descent gets the new layer under it
##     from MineSnapshot, the goal moves down to the heart.
## v8: mine gains orders_done, chart_seed and last_nature.
## v9: mine gains redraws, how often the charts on the table were paid for.
## v10: mine gains feats (achievements earned), cable_shift and natures_won (the ledger) and
##      seeded (daily and weekly digs finished, counted from the best lists that are there).
## v11: mine gains first_dives (first trips made, see TripDealer) and rescued. Who has dug
##      before knows them all.
## v12: mine gains tales_told and tales_known, what the trips after the first five told so far
##      (see TaleTable). Nobody has heard any of them yet.
## v13: the levels in mine gain rig, the pieces of the rigging (see RigTable). Whoever has worked
##      from a lower winch finds what stands there on his next visit, so nobody gets any here.
## v14: seven lines of the shop are gone. What was paid for them is back in the purse.

const CURRENT_VERSION: int = 14


static func defaults() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"profile": {"best_score": 0, "runs": 0, "pickups": 0},
		"unlocked": [],
		"daily": {},
		"weekly": {},
		"mine": {},
		"run": {},
		"trial": {},
	}


## Version stored in the data, 0 when missing or not a whole number.
static func version_of(data: Dictionary) -> int:
	var raw: Variant = data.get("version", 0)
	if raw is int:
		var whole: int = raw
		return whole
	if raw is float:
		var number: float = raw
		if number == floor(number):
			return int(number)
	return 0


static func can_migrate(data: Dictionary) -> bool:
	var version: int = version_of(data)
	return version >= 1 and version <= CURRENT_VERSION


## Returns upgraded data at CURRENT_VERSION, or an empty dictionary when the version is
## unknown (missing, zero, or newer than this build).
static func migrate(data: Dictionary) -> Dictionary:
	if not can_migrate(data):
		return {}
	var result: Dictionary = data.duplicate(true)
	var version: int = version_of(result)
	while version < CURRENT_VERSION:
		match version:
			1:
				result = _v1_to_v2(result)
			2:
				result = _v2_to_v3(result)
			3:
				result = _v3_to_v4(result)
			4:
				result = _v4_to_v5(result)
			5:
				result = _v5_to_v6(result)
			6:
				result = _v6_to_v7(result)
			7:
				result = _v7_to_v8(result)
			8:
				result = _v8_to_v9(result)
			9:
				result = _v9_to_v10(result)
			10:
				result = _v10_to_v11(result)
			11:
				result = _v11_to_v12(result)
			12:
				result = _v12_to_v13(result)
			13:
				result = _v13_to_v14(result)
		version += 1
		result["version"] = version
	return _fill_missing(result, defaults())


static func _v1_to_v2(data: Dictionary) -> Dictionary:
	var score: int = _int_of(data.get("score", 0))
	return {"version": 2, "best_score": score, "runs": 1 if score > 0 else 0}


static func _v2_to_v3(data: Dictionary) -> Dictionary:
	return {
		"version": 3,
		"profile":
		{
			"best_score": _int_of(data.get("best_score", 0)),
			"runs": _int_of(data.get("runs", 0)),
			"pickups": 0,
		},
		"unlocked": [],
		"daily": {},
	}


static func _v3_to_v4(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	result["version"] = 4
	result["mine"] = {}
	result["run"] = {}
	return result


## A player of v4 had two layers, won at the Ember Hall and used one cable.
static func _v4_to_v5(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	result["version"] = 5
	result["trial"] = {}
	var mine: Dictionary = {}
	if result.get("mine") is Dictionary:
		mine = result["mine"]
	if not mine.is_empty():
		var layer: int = 1
		if _int_of(mine.get("best_depth", 0)) > 28:
			layer = 2
		if _int_of(mine.get("wins", 0)) > 0:
			layer = 3
		mine["cables_owned"] = ["line"]
		mine["cable"] = "line"
		mine["contracts_done"] = []
		mine["deepest_layer"] = layer
	result["mine"] = mine
	return result


## A player of v5 won by breaking the gate under the Kiln. That opens the first shift.
static func _v5_to_v6(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	result["version"] = 6
	result["weekly"] = {}
	var mine: Dictionary = {}
	if result.get("mine") is Dictionary:
		mine = result["mine"]
	if not mine.is_empty():
		mine["shifts_open"] = 1 if _int_of(mine.get("deepest_layer", 1)) >= 4 else 0
		mine["shift"] = 0
	result["mine"] = mine
	return result


## Nobody had seen the heart before v7: a win of v6 was the lock above it.
static func _v6_to_v7(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	result["version"] = 7
	var mine: Dictionary = {}
	if result.get("mine") is Dictionary:
		mine = result["mine"]
	if not mine.is_empty():
		mine["hearts"] = 0
		mine["best_endless"] = 0
	result["mine"] = mine
	return result


## There were no charts and no orders before v8. Hearts already count for the closed relics.
static func _v7_to_v8(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	result["version"] = 8
	var mine: Dictionary = {}
	if result.get("mine") is Dictionary:
		mine = result["mine"]
	if not mine.is_empty():
		mine["orders_done"] = 0
		mine["chart_seed"] = 0
		mine["last_nature"] = "plain"
	result["mine"] = mine
	return result


## Other charts had one price before v9.
static func _v8_to_v9(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	result["version"] = 9
	var mine: Dictionary = {}
	if result.get("mine") is Dictionary:
		mine = result["mine"]
	if not mine.is_empty():
		mine["redraws"] = 0
	result["mine"] = mine
	return result


static func _v9_to_v10(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	result["version"] = 10
	var mine: Dictionary = {}
	if result.get("mine") is Dictionary:
		mine = result["mine"]
	if not mine.is_empty():
		mine["feats"] = []
		mine["cable_shift"] = {}
		# The first heart always comes out of a common mine.
		mine["natures_won"] = ["plain"] if _int_of(mine.get("hearts", 0)) > 0 else []
		var seeded: int = 0
		for part: String in ["daily", "weekly"]:
			if result.get(part) is Dictionary:
				var best: Dictionary = result[part]
				seeded += best.size()
		mine["seeded"] = seeded
	result["mine"] = mine
	return result


## Who has dug before is past the first trips: he gets nothing twice and misses nothing.
static func _v10_to_v11(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	if result.get("mine") is Dictionary:
		var mine: Dictionary = result["mine"]
		var run: Variant = result.get("run", {})
		var digs: bool = run is Dictionary and not Loose.dict(run).is_empty()
		if _int_of(mine.get("descents", 0)) > 0 or digs:
			mine["first_dives"] = 5
			# The porter of their yard is that man.
			mine["rescued"] = true
	return result


static func _v11_to_v12(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	if result.get("mine") is Dictionary:
		var mine: Dictionary = result["mine"]
		if not mine.is_empty():
			mine["tales_told"] = []
			mine["tales_known"] = []
			mine["stops"] = []
	return result


static func _v12_to_v13(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	if result.get("mine") is Dictionary:
		var mine: Dictionary = result["mine"]
		if mine.get("levels") is Dictionary:
			var levels: Dictionary = mine["levels"]
			levels["rig"] = 0
	return result


## Adds keys that exist in the template but not in the data. Keeps everything else.
static func _fill_missing(data: Dictionary, template: Dictionary) -> Dictionary:
	for key: Variant in template:
		if not data.has(key):
			data[key] = template[key]
		elif data[key] is Dictionary and template[key] is Dictionary:
			var child: Dictionary = data[key]
			var child_template: Dictionary = template[key]
			data[key] = _fill_missing(child, child_template)
	return data


## The purse gets back what the levels of the lines cost that nobody sells any more.
static func _v13_to_v14(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	if not result.get("mine") is Dictionary:
		return result
	var mine: Dictionary = result["mine"]
	var levels: Dictionary = Loose.dict(mine.get("levels", {}))
	var back: int = 0
	for id: String in UpgradeTable.SOLD_BACK:
		var costs: Array = UpgradeTable.SOLD_BACK[id]
		for level: int in clampi(_int_of(levels.get(id, 0)), 0, costs.size()):
			var price: int = costs[level]
			back += price
		levels.erase(id)
	if back > 0:
		mine["levels"] = levels
		mine["money"] = _int_of(mine.get("money", 0)) + back
	return result


static func _int_of(value: Variant) -> int:
	if value is int or value is float:
		var number: float = value
		return int(number)
	return 0
