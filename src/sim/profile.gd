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
## Cable types bought, by number. The splice line is always there.
var cables_owned: PackedInt32Array = PackedInt32Array([CableTable.LINE])
## The type picked last.
var cable: int = CableTable.LINE
## Ids of finished contracts.
var contracts_done: Array[String] = []
## Deepest layer ever reached, 1..5. Opens contracts and deeper starts.
var deepest_layer: int = 1
## How often the heart was brought up, and the deepest endless mine.
var hearts: int = 0
var best_endless: int = 0
## Highest shift that may be picked, and the one picked last (see ShiftTable).
var shifts_open: int = 0
var shift: int = 0


static func from_dict(data: Dictionary) -> Profile:
	var profile: Profile = Profile.new()
	profile.money = maxi(Loose.whole(data.get("money", 0)), 0)
	profile.best_depth = maxi(Loose.whole(data.get("best_depth", 0)), 0)
	profile.best_value = maxi(Loose.whole(data.get("best_value", 0)), 0)
	profile.descents = maxi(Loose.whole(data.get("descents", 0)), 0)
	profile.wins = maxi(Loose.whole(data.get("wins", 0)), 0)
	profile.total_sold = maxi(Loose.whole(data.get("total_sold", 0)), 0)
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
			var id: int = Loose.whole(relic)
			if id >= 0 and id < RelicTable.COUNT and not profile.relics_seen.has(id):
				profile.relics_seen.append(id)
	profile.deepest_layer = clampi(Loose.whole(data.get("deepest_layer", 1)), 1, 5)
	profile.hearts = maxi(Loose.whole(data.get("hearts", 0)), 0)
	profile.best_endless = maxi(Loose.whole(data.get("best_endless", 0)), 0)
	profile.shifts_open = clampi(Loose.whole(data.get("shifts_open", 0)), 0, ShiftTable.LAST)
	profile.shift = clampi(Loose.whole(data.get("shift", 0)), 0, profile.shifts_open)
	profile._read_cables(data)
	var raw_contracts: Variant = data.get("contracts_done", [])
	if raw_contracts is Array:
		var contracts: Array = raw_contracts
		for contract: Variant in contracts:
			if contract is String and ContractTable.find(str(contract)) >= 0:
				profile.finish_contract(ContractTable.find(str(contract)))
	return profile


## Cables are stored by id, so the order of the table may change.
func _read_cables(data: Dictionary) -> void:
	var raw: Variant = data.get("cables_owned", [])
	if raw is Array:
		var ids: Array = raw
		for id: Variant in ids:
			var owned: int = CableTable.IDS.find(str(id))
			if owned >= 0 and not cables_owned.has(owned):
				cables_owned.append(owned)
	var picked: int = CableTable.IDS.find(str(data.get("cable", "")))
	cable = picked if cables_owned.has(picked) else CableTable.LINE


func to_dict() -> Dictionary:
	var cable_ids: Array[String] = []
	for owned: int in cables_owned:
		cable_ids.append(CableTable.IDS[owned])
	return {
		"cables_owned": cable_ids,
		"cable": CableTable.IDS[cable],
		"contracts_done": contracts_done.duplicate(),
		"deepest_layer": deepest_layer,
		"hearts": hearts,
		"best_endless": best_endless,
		"shifts_open": shifts_open,
		"shift": shift,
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


## The shop starts small: a row of cards comes out once the miner has earned enough for it.
func sells(id: StringName) -> bool:
	var earned: int = maxi(total_sold, money)
	return level(id) > 0 or earned >= UpgradeTable.opens_at(id)


## True when there is something to choose before a mine: another cable, a harder shift, a
## lift. Who has seen layer 2 is shown the cables worth saving for.
func has_a_choice() -> bool:
	if cables_owned.size() > 1 or shifts_open > 0 or deepest_layer >= 2:
		return true
	return money >= CableTable.PRICE[CableTable.SPRING]


func can_buy(id: StringName) -> bool:
	var price: int = next_cost(id)
	return price >= 0 and money >= price and sells(id)


func buy(id: StringName) -> bool:
	if not can_buy(id):
		return false
	money -= next_cost(id)
	levels[String(id)] = level(id) + 1
	return true


func owns_cable(type: int) -> bool:
	return cables_owned.has(type)


## Picks a cable type for the next mine, buying it first when needed.
func take_cable(type: int) -> bool:
	if not CableTable.is_valid(type):
		return false
	if not owns_cable(type):
		if money < CableTable.PRICE[type]:
			return false
		money -= CableTable.PRICE[type]
		cables_owned.append(type)
	cable = type
	return true


func is_contract_done(contract: int) -> bool:
	return contracts_done.has(ContractTable.id_of(contract))


## Marks a contract as finished. Returns true the first time.
func finish_contract(contract: int) -> bool:
	if is_contract_done(contract):
		return false
	contracts_done.append(ContractTable.id_of(contract))
	return true


func reach_layer(layer: int) -> void:
	deepest_layer = clampi(maxi(deepest_layer, layer), 1, 5)


## A mine was finished on this shift. Returns true when that opens the next one.
func finish_shift(done: int) -> bool:
	if done < shifts_open or shifts_open >= ShiftTable.LAST:
		return false
	shifts_open += 1
	return true


func can_start_at(start: int) -> bool:
	if start == ShiftTable.START_ENDLESS and hearts == 0:
		return false
	return deepest_layer >= ShiftTable.START_LAYER[start] and money >= ShiftTable.START_PRICE[start]


## Pays for a start below the surface. Returns false when the miner may not or cannot.
func pay_start(start: int) -> bool:
	if not can_start_at(start):
		return false
	money -= ShiftTable.START_PRICE[start]
	return true


## The cheapest upgrade not yet owned: the next goal the shop and the HUD point at.
func next_goal() -> StringName:
	var best: StringName = &""
	var best_price: int = -1
	for id: StringName in UpgradeTable.IDS:
		var price: int = next_cost(id)
		if price >= 0 and sells(id) and (best_price < 0 or price < best_price):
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
	return Loadout.from_levels(levels, relics, cable)
