class_name Profile
extends RefCounted
## What the player keeps between descents: money, upgrade levels, records, seen hints.
## Stored in the save file under "mine". The shop rules live here too.

var money: int = 0
var levels: Dictionary = {}
var best_depth: int = 0
var best_value: int = 0
var descents: int = 0
var wins: int = 0
var total_sold: int = 0
var hints_seen: Array[String] = []
var relics_seen: PackedInt32Array = PackedInt32Array()


static func from_dict(data: Dictionary) -> Profile:
	var profile: Profile = Profile.new()
	profile.money = maxi(_whole(data.get("money", 0)), 0)
	profile.best_depth = maxi(_whole(data.get("best_depth", 0)), 0)
	profile.best_value = maxi(_whole(data.get("best_value", 0)), 0)
	profile.descents = maxi(_whole(data.get("descents", 0)), 0)
	profile.wins = maxi(_whole(data.get("wins", 0)), 0)
	profile.total_sold = maxi(_whole(data.get("total_sold", 0)), 0)
	var raw_levels: Variant = data.get("levels", {})
	if raw_levels is Dictionary:
		var stored: Dictionary = raw_levels
		for id: StringName in UpgradeTable.IDS:
			profile.levels[String(id)] = Loadout.level_of(stored, id)
	var raw_hints: Variant = data.get("hints_seen", [])
	if raw_hints is Array:
		var hints: Array = raw_hints
		for hint: Variant in hints:
			if hint is String and not profile.hints_seen.has(hint):
				profile.hints_seen.append(hint)
	var raw_relics: Variant = data.get("relics_seen", [])
	if raw_relics is Array:
		var relics: Array = raw_relics
		for relic: Variant in relics:
			var id: int = _whole(relic)
			if id >= 0 and id < RelicTable.COUNT and not profile.relics_seen.has(id):
				profile.relics_seen.append(id)
	return profile


func to_dict() -> Dictionary:
	return {
		"money": money,
		"levels": levels.duplicate(),
		"best_depth": best_depth,
		"best_value": best_value,
		"descents": descents,
		"wins": wins,
		"total_sold": total_sold,
		"hints_seen": hints_seen.duplicate(),
		"relics_seen": Array(relics_seen),
	}


func level(id: StringName) -> int:
	return Loadout.level_of(levels, id)


func is_maxed(id: StringName) -> bool:
	return level(id) >= UpgradeTable.max_level(id)


## Price of the next level, -1 when the line is finished.
func next_cost(id: StringName) -> int:
	return UpgradeTable.cost(id, level(id))


func can_buy(id: StringName) -> bool:
	var price: int = next_cost(id)
	return price >= 0 and money >= price


func buy(id: StringName) -> bool:
	if not can_buy(id):
		return false
	money -= next_cost(id)
	levels[String(id)] = level(id) + 1
	return true


## The cheapest upgrade not yet owned: the next goal the shop and the HUD point at.
func next_goal() -> StringName:
	var best: StringName = &""
	var best_price: int = -1
	for id: StringName in UpgradeTable.IDS:
		var price: int = next_cost(id)
		if price >= 0 and (best_price < 0 or price < best_price):
			best = id
			best_price = price
	return best


func earn(amount: int) -> void:
	money += maxi(amount, 0)
	total_sold += maxi(amount, 0)


## Records a finished descent. Returns true when the depth is a new record.
func record_descent(depth: int, value: int, won: bool) -> bool:
	descents += 1
	if won:
		wins += 1
	best_value = maxi(best_value, value)
	if depth > best_depth:
		best_depth = depth
		return true
	return false


## True the first time a hint id is asked for, so each hint shows once.
func claim_hint(id: String) -> bool:
	if hints_seen.has(id):
		return false
	hints_seen.append(id)
	return true


func see_relic(relic: int) -> void:
	if not relics_seen.has(relic):
		relics_seen.append(relic)


func loadout(relics: PackedInt32Array = PackedInt32Array()) -> Loadout:
	return Loadout.from_levels(levels, relics)


static func _whole(value: Variant) -> int:
	if value is int or value is float:
		var number: float = value
		return int(number)
	return 0
