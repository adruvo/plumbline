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
## How often a word over the mine was said, see MineVoice: after the third time it is known.
var words_said: Dictionary[String, int] = {}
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
## Times the Old Drum came up, see DrumRules.
var drums: int = 0
## One bit for each kind of round he has had, see TwistRules.HAD.
var twists: int = 0
## One bit for each kind of mine with a heart of its own he was down in, by NatureTable.
var mines_seen: int = 0
## Three bits for each of them: the places that are still open there, see JourneyTries.
var places_open: int = 0
## Metre his last endless descent ended at and what lies there, see EndlessRules.leave_pack.
var pack: Vector2i = Vector2i.ZERO
## The same for his last blackout in any other mine, see StakeRules.
var lost_pack: Vector2i = Vector2i.ZERO
## Highest shift that may be picked, and the one picked last (see ShiftTable).
var shifts_open: int = 0
var shift: int = 0
## Orders filled (see OrderTable), and the closed relics they opened.
var orders_done: int = 0
var opened: PackedInt32Array = PackedInt32Array()
## What the charts are drawn from, and the nature of the mine before.
var chart_seed: int = 0
var last_nature: int = NatureTable.PLAIN
## How often other charts were drawn since the last mine: each time costs more.
var redraws: int = 0
## Achievements earned on this device (AchievementTable ids), in the order they came.
var feats: Array[String] = []
## The ledger of mastery: the highest shift a heart came up on with each cable, -1 for none,
## and the natures a heart came out of.
var cable_shift: PackedInt32Array = PackedInt32Array()
var natures_won: PackedInt32Array = PackedInt32Array()
## The mine he has set the Great Winch for, -1 for none, and the relics of the last mine.
var wish: int = -1
var heirlooms: PackedInt32Array = PackedInt32Array()
## Daily and weekly digs finished.
var seeded: int = 0
## First trips made, see TaleTable, and whether the man behind the rock was brought up.
var first_dives: int = 0
var rescued: bool = false
## Tales of the later trips that were told, and the ones the miner met, see TaleTable.
var tales_told: PackedInt32Array = PackedInt32Array()
var tales_known: PackedInt32Array = PackedInt32Array()
## Kinds of jobs he took at least once, see JobTable.
var jobs_known: PackedInt32Array = PackedInt32Array()
## Small finds on the shelf at home, see CurioTable.
var curios: PackedInt32Array = PackedInt32Array()
## What held him back on his last trip, see TripLog.
var stops: PackedInt32Array = PackedInt32Array()
## What he had built in the yard, see HomeTable.
var home: Homestead = Homestead.new()


func _init() -> void:
	cable_shift.resize(CableTable.COUNT)
	cable_shift.fill(-1)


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
		profile.levels[String(RigTable.ID)] = RigTable.level_of(stored)
	var raw_hints: Variant = data.get("hints_seen", [])
	if raw_hints is Array:
		var hints: Array = raw_hints
		for hint: Variant in hints:
			if hint is String and not profile.hints_seen.has(hint):
				profile.hints_seen.append(hint)
	var raw_words: Dictionary = Loose.dict(data.get("words_said"))
	for word: Variant in raw_words:
		if word is String:
			profile.words_said[str(word)] = maxi(Loose.whole(raw_words[word]), 0)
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
	profile.drums = maxi(Loose.whole(data.get("drums", 0)), 0)
	profile.twists = maxi(Loose.whole(data.get("twists", 0)), 0)
	profile.mines_seen = maxi(Loose.whole(data.get("mines_seen", 0)), 0)
	profile.places_open = maxi(Loose.whole(data.get("places_open", 0)), 0)
	profile.pack = Loose.pair(data.get("pack", []))
	profile.lost_pack = Loose.pair(data.get("lost_pack", []))
	profile.shifts_open = clampi(Loose.whole(data.get("shifts_open", 0)), 0, ShiftTable.LAST)
	profile.shift = clampi(Loose.whole(data.get("shift", 0)), 0, profile.shifts_open)
	profile.orders_done = maxi(Loose.whole(data.get("orders_done", 0)), 0)
	profile._read_opened(data)
	profile.chart_seed = Loose.whole(data.get("chart_seed", 0))
	profile.last_nature = maxi(NatureTable.IDS.find(str(data.get("last_nature", "plain"))), 0)
	profile.redraws = maxi(Loose.whole(data.get("redraws", 0)), 0)
	profile.first_dives = clampi(Loose.whole(data.get("first_dives", 0)), 0, TaleTable.OPENINGS)
	profile.rescued = data.get("rescued", false) == true
	profile.tales_told = MineTales.numbers_of(data.get("tales_told", []))
	profile.tales_known = MineTales.numbers_of(data.get("tales_known", []))
	profile.jobs_known = JobBoard.numbers_of(data.get("jobs_known", []))
	profile.curios = CurioTable.numbers_of(data.get("curios", []))
	profile.stops = TripLog.numbers_of(data.get("stops", []))
	profile.home = Homestead.from_dict(data.get("home", {}))
	profile._read_cables(data)
	profile._read_ledger(data)
	profile.wish = NatureTable.IDS.find(str(data.get("wish", "")))
	for relic: Variant in Loose.list(data.get("heirlooms", [])):
		if RelicTable.is_valid(Loose.whole(relic)):
			profile.heirlooms.append(Loose.whole(relic))
	var raw_contracts: Variant = data.get("contracts_done", [])
	if raw_contracts is Array:
		var contracts: Array = raw_contracts
		for contract: Variant in contracts:
			if contract is String and ContractTable.find(str(contract)) >= 0:
				profile.finish_contract(ContractTable.find(str(contract)))
	return profile


## Until 0.23.0 the orders opened one relic after the other.
func _read_opened(data: Dictionary) -> void:
	var closed: PackedInt32Array = RelicTable.closed()
	if not data.has("opened"):
		opened = closed.slice(0, mini(orders_done, closed.size()))
		return
	for relic: Variant in Loose.list(data["opened"]):
		if closed.has(Loose.whole(relic)) and not opened.has(Loose.whole(relic)):
			opened.append(Loose.whole(relic))


## Feats, the ledger and the seeded digs. Ids, not numbers, so the tables may grow.
func _read_ledger(data: Dictionary) -> void:
	seeded = maxi(Loose.whole(data.get("seeded", 0)), 0)
	var raw_feats: Variant = data.get("feats", [])
	if raw_feats is Array:
		var ids: Array = raw_feats
		for id: Variant in ids:
			if AchievementTable.IDS.has(str(id)) and not feats.has(str(id)):
				feats.append(str(id))
	var raw_shifts: Variant = data.get("cable_shift", {})
	if raw_shifts is Dictionary:
		var shifts: Dictionary = raw_shifts
		for id: Variant in shifts:
			var type: int = CableTable.IDS.find(str(id))
			if type >= 0 and (shifts[id] is int or shifts[id] is float):
				cable_shift[type] = clampi(Loose.whole(shifts[id]), -1, ShiftTable.LAST)
	var raw_natures: Variant = data.get("natures_won", [])
	if raw_natures is Array:
		var natures: Array = raw_natures
		for id: Variant in natures:
			var nature: int = NatureTable.IDS.find(str(id))
			if nature >= 0 and not natures_won.has(nature):
				natures_won.append(nature)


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
		"drums": drums,
		"twists": twists,
		"mines_seen": mines_seen,
		"places_open": places_open,
		"pack": [pack.x, pack.y],
		"lost_pack": [lost_pack.x, lost_pack.y],
		"shifts_open": shifts_open,
		"shift": shift,
		"orders_done": orders_done,
		"opened": Array(opened),
		"chart_seed": chart_seed,
		"last_nature": NatureTable.IDS[last_nature],
		"redraws": redraws,
		"feats": feats.duplicate(),
		"cable_shift": _shift_dict(),
		"natures_won": _nature_ids(),
		"wish": NatureTable.IDS[wish] if wish >= 0 else "",
		"heirlooms": Array(heirlooms),
		"seeded": seeded,
		"first_dives": first_dives,
		"rescued": rescued,
		"tales_told": MineTales.ids_of(tales_told),
		"tales_known": MineTales.ids_of(tales_known),
		"jobs_known": JobBoard.ids_of(jobs_known),
		"curios": CurioTable.ids_of(curios),
		"stops": TripLog.ids_of(stops),
		"home": home.to_dict(),
		"money": money,
		"levels": levels.duplicate(),
		"best_depth": best_depth,
		"best_value": best_value,
		"descents": descents,
		"wins": wins,
		"total_sold": total_sold,
		"hints_seen": hints_seen.duplicate(),
		"words_said": words_said.duplicate(),
		"relics_seen": Array(relics_seen),
	}


func _shift_dict() -> Dictionary:
	var result: Dictionary = {}
	for type: int in CableTable.COUNT:
		if cable_shift[type] >= 0:
			result[CableTable.IDS[type]] = cable_shift[type]
	return result


func _nature_ids() -> Array[String]:
	var ids: Array[String] = []
	for nature: int in natures_won:
		ids.append(NatureTable.IDS[nature])
	return ids


## A heart came up: the ledger keeps the cable, the shift and the nature. Returns true when
## the cable had not brought a heart up on this shift before.
func record_heart(type: int, on_shift: int, nature: int) -> bool:
	if not CableTable.is_valid(type):
		return false
	if not natures_won.has(nature) and nature >= 0 and nature < NatureTable.IDS.size():
		natures_won.append(nature)
	if on_shift <= cable_shift[type]:
		return false
	cable_shift[type] = clampi(on_shift, 0, ShiftTable.LAST)
	return true


func level(id: StringName) -> int:
	return Loadout.level_of(levels, id)


func is_maxed(id: StringName) -> bool:
	return level(id) >= UpgradeTable.max_level(id)


## Price of the next level, -1 when the line is finished.
func next_cost(id: StringName) -> int:
	return UpgradeTable.cost(id, level(id))


## The shop starts small: a row of cards comes out once the miner has earned enough for it.
func sells(id: StringName) -> bool:
	if UpgradeTable.FOUND.has(id):
		return level(id) > 0 or hearts > 0 or deepest_layer > UpgradeTable.FOUND[id]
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


## Charts are for a miner who has seen the Magnet Vault: by then he knows every rule that
## can turn up in a strange place, and his drill bites them all.
func has_charts() -> bool:
	return deepest_layer >= 4


## The mines on offer, the same ones until he has dug in one of them.
func charts() -> Array[Chart]:
	return Chart.offer(
		chart_seed + descents * 7907,
		last_nature,
		RelicShelf.still_closed(self),
		GreatWinch.wish(self)
	)


func redraw_price() -> int:
	return PaidHelp.redraw_price(redraws)


## Has three other charts drawn. Returns false when the miner cannot pay for that.
func redraw_charts() -> bool:
	if not pay(redraw_price()):
		return false
	redraws += 1
	chart_seed += 104729
	return true


## A mine was finished on this shift, begun at this start. Returns true when that opens the
## next one. A lift that skips most of the mine does not count.
func finish_shift(done: int, start: int = 0) -> bool:
	if start > ShiftTable.DEEPEST_COUNTED_START:
		return false
	if done < shifts_open or shifts_open >= ShiftTable.LAST:
		return false
	shifts_open += 1
	return true


func can_start_at(start: int) -> bool:
	if start == ShiftTable.START_ENDLESS and hearts == 0:
		return false
	if start == ShiftTable.START_DRUM and not DrumRules.is_open(self):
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


## Takes money out of the purse. Returns false, and takes nothing, when there is too little.
func pay(price: int) -> bool:
	if price < 0 or money < price:
		return false
	money -= price
	return true


func earn(amount: int) -> void:
	money += maxi(amount, 0)
	total_sold += maxi(amount, 0)


## Records a finished descent. Returns true when the depth is a new record.
func record_descent(depth: int, value: int, won: bool) -> bool:
	descents += 1
	redraws = 0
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
