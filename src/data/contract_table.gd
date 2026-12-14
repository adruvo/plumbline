class_name ContractTable
extends RefCounted
## Handmade goals on fixed mines. The client lends the kit, so a contract tests the player
## and not the shop. Pure data; ContractRules decides when one is done or lost.
##
## need: counters of MineSim.tally that must reach a value. cap: counters that must not go
## above one. dives and seconds: limits, 0 for none. nature: the mine is one of the charted
## kind (see NatureTable). relics: what the client lends on top of the kit.

const REPEAT_SHARE: float = 0.25

const LIST: Array[Dictionary] = [
	{
		"id": "copper",
		"seed": 1102,
		"cable": CableTable.LINE,
		"layer": 1,
		"kit": {"cable": 1, "bag": 1, "lamp": 1},
		"need": {"ore_0": 18},
		"dives": 4,
		"reward": 120,
	},
	{
		"id": "plumb",
		"seed": 1202,
		"cable": CableTable.LINE,
		"layer": 1,
		"kit": {"cable": 1, "drill": 1, "tank": 1, "lamp": 2},
		"need": {"depth_home": 26},
		"cap": {"bends_peak": 1},
		"reward": 200,
	},
	{
		"id": "rush",
		"seed": 1303,
		"cable": CableTable.LINE,
		"layer": 1,
		"kit": {"cable": 1, "drill": 1, "bag": 2, "winch": 1, "boots": 1, "scanner": 1},
		"need": {"sold": 160},
		"seconds": 150,
		"reward": 250,
	},
	{
		"id": "strongbox",
		"seed": 1404,
		"cable": CableTable.SPRING,
		"layer": 1,
		"kit": {"cable": 2, "drill": 1, "tank": 2, "winch": 1, "lamp": 2, "survey": 2},
		"need": {"strongbox": 1},
		"dives": 3,
		"rooms": [RoomTable.LOST],
		"strongbox": true,
		"reward": 350,
	},
	{
		"id": "plates",
		"seed": 3101,
		"cable": CableTable.SPRING,
		"layer": 1,
		"kit": {"cable": 2, "drill": 1, "tank": 2, "bag": 2, "winch": 1, "lamp": 2},
		"need": {"depth_home": 24},
		"dives": 3,
		"nature": NatureTable.FAULTED,
		"reward": 260,
	},
	{
		"id": "pulley",
		"seed": 3202,
		"cable": CableTable.LINE,
		"layer": 1,
		"kit": {"drill": 2, "tank": 2, "winch": 1, "lamp": 2, "pitons": 1},
		"need": {"depth_home": 27},
		"nature": NatureTable.PLAIN,
		"relics": [RelicTable.PULLEY],
		"reward": 320,
	},
	{
		"id": "silver",
		"seed": 1505,
		"cable": CableTable.SPRING,
		"layer": 2,
		"kit": {"cable": 2, "drill": 2, "tank": 2, "bag": 2, "lamp": 2, "scanner": 1},
		"need": {"ore_1": 10},
		"cap": {"cuts": 0},
		"reward": 450,
	},
	{
		"id": "saw",
		"seed": 1609,
		"cable": CableTable.CHAIN,
		"layer": 2,
		"kit": {"cable": 3, "drill": 2, "tank": 2, "bag": 2, "winch": 2, "grease": 2, "lamp": 2},
		"need": {"sawn": 12},
		"dives": 5,
		"reward": 600,
	},
	{
		"id": "rooms",
		"seed": 1707,
		"cable": CableTable.LINE,
		"layer": 2,
		"kit": {"cable": 3, "drill": 2, "tank": 2, "winch": 2, "grease": 1, "lamp": 2, "survey": 2},
		"need": {"rooms": 5},
		"dives": 3,
		"reward": 600,
	},
	{
		"id": "gold",
		"seed": 1808,
		"cable": CableTable.CHAIN,
		"layer": 2,
		"kit": {"cable": 3, "drill": 3, "bag": 3, "winch": 3, "grease": 2, "lamp": 2},
		"need": {"ore_2": 8},
		"reward": 800,
	},
	{
		"id": "hemp",
		"seed": 2121,
		"cable": CableTable.HEMP,
		"layer": 2,
		"kit": {"cable": 2, "drill": 2, "tank": 3, "winch": 2, "grease": 1, "lamp": 3},
		"need": {"depth_home": 40},
		"cap": {"fray_peak": 20},
		"reward": 700,
	},
	{
		"id": "roots",
		"seed": 3302,
		"cable": CableTable.ROOT,
		"layer": 2,
		"kit": {"cable": 2, "drill": 2, "tank": 2, "bag": 2, "winch": 2, "lamp": 2},
		"need": {"roots": 16},
		"dives": 3,
		"nature": NatureTable.HOLLOW,
		"reward": 700,
	},
	{
		"id": "glass",
		"seed": 3402,
		"cable": CableTable.GLASS,
		"layer": 2,
		"kit": {"cable": 3, "drill": 3, "tank": 2, "bag": 2, "winch": 2, "lamp": 1},
		"need": {"ore_2": 6},
		"cap": {"cuts": 0},
		"nature": NatureTable.PLAIN,
		"reward": 900,
	},
	{
		"id": "lakes",
		"seed": 3503,
		"cable": CableTable.CHAIN,
		"layer": 2,
		"kit": {"cable": 3, "drill": 3, "tank": 3, "bag": 2, "winch": 3, "grease": 1, "lamp": 2},
		"need": {"ore_3": 5},
		"seconds": 360,
		"nature": NatureTable.DROWNED,
		"reward": 900,
	},
	{
		"id": "beads",
		"seed": 3604,
		"cable": CableTable.LINE,
		"layer": 2,
		"kit": {"cable": 3, "drill": 3, "tank": 3, "bag": 3, "winch": 3, "grease": 3, "lamp": 2},
		"need": {"sold": 1200},
		"dives": 3,
		"nature": NatureTable.FAULTED,
		"relics": [RelicTable.BEADS],
		"reward": 1000,
	},
	{
		"id": "opal",
		"seed": 1909,
		"cable": CableTable.LINE,
		"layer": 3,
		"kit": {"cable": 2, "drill": 3, "tank": 3, "bag": 2, "winch": 2, "lamp": 3, "scanner": 2},
		"need": {"ore_5": 5},
		"cap": {"heat_peak": 60},
		"reward": 1200,
	},
	{
		"id": "steady",
		"seed": 2221,
		"cable": CableTable.SPRING,
		"layer": 3,
		"kit":
		{
			"cable": 3,
			"drill": 4,
			"tank": 3,
			"bag": 2,
			"winch": 3,
			"grease": 2,
			"lamp": 3,
			"jacket": 1
		},
		"need": {"sold": 2500},
		"cap": {"spilled": 0},
		"reward": 1500,
	},
	{
		"id": "sun",
		"seed": 2322,
		"cable": CableTable.HEMP,
		"layer": 3,
		"kit":
		{
			"cable": 3,
			"drill": 4,
			"tank": 3,
			"bag": 1,
			"winch": 3,
			"boots": 2,
			"lamp": 3,
			"scanner": 2
		},
		"need": {"ore_6": 4},
		"seconds": 300,
		"reward": 1600,
	},
	{
		"id": "gate",
		"seed": 2011,
		"cable": CableTable.CHAIN,
		"layer": 3,
		"kit":
		{
			"cable": 4,
			"drill": 4,
			"tank": 3,
			"bag": 2,
			"winch": 3,
			"grease": 3,
			"lamp": 3,
			"pitons": 2,
			"dynamite": 2,
			"jacket": 1
		},
		"need": {"gate": 1},
		"dives": 8,
		"reward": 2000,
	},
	{
		"id": "trolley",
		"seed": 3702,
		"cable": CableTable.LINE,
		"layer": 3,
		"kit":
		{
			"cable": 4,
			"drill": 4,
			"tank": 4,
			"bag": 1,
			"winch": 3,
			"grease": 3,
			"lamp": 3,
			"jacket": 1
		},
		"need": {"sold": 3600},
		"dives": 3,
		"nature": NatureTable.BURNING,
		"relics": [RelicTable.TROLLEY],
		"reward": 1700,
	},
	{
		"id": "wire",
		"seed": 3802,
		"cable": CableTable.LINE,
		"layer": 3,
		"kit":
		{
			"cable": 4,
			"drill": 4,
			"tank": 4,
			"bag": 2,
			"winch": 3,
			"grease": 3,
			"lamp": 3,
			"jacket": 1
		},
		"need": {"sawn": 20},
		"dives": 4,
		"nature": NatureTable.BURNING,
		"relics": [RelicTable.HOTWIRE],
		"reward": 1800,
	},
	{
		"id": "grubs",
		"seed": 3903,
		"cable": CableTable.ROOT,
		"layer": 3,
		"kit":
		{
			"cable": 4,
			"drill": 4,
			"tank": 4,
			"bag": 2,
			"winch": 3,
			"grease": 3,
			"lamp": 3,
			"jacket": 1
		},
		"need": {"rooms": 6},
		"cap": {"gnawed": 1},
		"nature": NatureTable.PLAIN,
		"reward": 1900,
	},
	{
		"id": "stariron",
		"seed": 2423,
		"cable": CableTable.LINE,
		"layer": 4,
		"kit":
		{
			"cable": 5,
			"drill": 4,
			"tank": 4,
			"bag": 2,
			"winch": 4,
			"grease": 3,
			"lamp": 3,
			"pitons": 2,
			"jacket": 2,
			"scanner": 2
		},
		"need": {"ore_7": 6},
		"cap": {"grip_peak": 8},
		"reward": 2400,
	},
	{
		"id": "sparks",
		"seed": 2522,
		"cable": CableTable.CHAIN,
		"layer": 4,
		"kit":
		{
			"cable": 5,
			"drill": 4,
			"tank": 4,
			"bag": 2,
			"winch": 4,
			"grease": 3,
			"lamp": 3,
			"pitons": 2,
			"jacket": 2,
			"scanner": 2
		},
		"need": {"ore_8": 3},
		"cap": {"sparks": 3},
		"reward": 2600,
	},
	{
		"id": "lock",
		"seed": 2630,
		"cable": CableTable.HEMP,
		"layer": 4,
		"kit":
		{
			"cable": 5,
			"drill": 5,
			"tank": 4,
			"bag": 4,
			"winch": 4,
			"grease": 3,
			"lamp": 3,
			"pitons": 2,
			"jacket": 2,
			"scanner": 2
		},
		"need": {"lock": 1},
		"dives": 6,
		"reward": 3200,
	},
	{
		"id": "pole",
		"seed": 4001,
		"cable": CableTable.CHAIN,
		"layer": 4,
		"kit":
		{
			"cable": 5,
			"drill": 4,
			"tank": 4,
			"bag": 2,
			"winch": 4,
			"grease": 3,
			"lamp": 3,
			"pitons": 2,
			"jacket": 2,
			"scanner": 2
		},
		"need": {"ore_7": 10},
		"dives": 3,
		"nature": NatureTable.IRON,
		"relics": [RelicTable.POLE],
		"reward": 2800,
	},
	{
		"id": "pearl",
		"seed": 2726,
		"cable": CableTable.SPRING,
		"layer": 5,
		"kit":
		{
			"cable": 5,
			"drill": 4,
			"tank": 4,
			"bag": 2,
			"winch": 4,
			"grease": 3,
			"lamp": 3,
			"pitons": 2,
			"jacket": 2,
			"scanner": 2
		},
		"need": {"ore_9": 8},
		"seconds": 360,
		"reward": 4000,
	},
	{
		"id": "heart",
		"seed": 2827,
		"cable": CableTable.LINE,
		"layer": 5,
		"kit":
		{
			"cable": 5,
			"drill": 5,
			"tank": 4,
			"bag": 4,
			"winch": 4,
			"grease": 3,
			"lamp": 3,
			"pitons": 2,
			"jacket": 2,
			"scanner": 2
		},
		"need": {"heart": 1},
		"cap": {"heart_lost": 1},
		"reward": 6000,
	},
	{
		"id": "healer",
		"seed": 4102,
		"cable": CableTable.HEMP,
		"layer": 5,
		"kit":
		{
			"cable": 5,
			"drill": 4,
			"tank": 4,
			"bag": 2,
			"winch": 4,
			"grease": 3,
			"lamp": 3,
			"pitons": 2,
			"jacket": 2,
			"scanner": 2
		},
		"need": {"healed": 140, "ore_9": 4},
		"nature": NatureTable.LIVING,
		"reward": 4500,
	},
	{
		"id": "shearpin",
		"seed": 4203,
		"cable": CableTable.GLASS,
		"layer": 5,
		"kit":
		{
			"cable": 5,
			"drill": 5,
			"tank": 4,
			"bag": 4,
			"winch": 4,
			"grease": 3,
			"lamp": 3,
			"pitons": 2,
			"jacket": 2,
			"scanner": 2
		},
		"need": {"heart": 1},
		"cap": {"heart_lost": 1},
		"nature": NatureTable.PLAIN,
		"relics": [RelicTable.SHEARPIN],
		"reward": 7000,
	},
]


static func count() -> int:
	return LIST.size()


static func id_of(contract: int) -> String:
	return str(LIST[contract]["id"])


## Number of the contract with this id, -1 when there is none.
static func find(id: String) -> int:
	for at: int in LIST.size():
		if id_of(at) == id:
			return at
	return -1


static func number(contract: int, key: String, missing: int = 0) -> int:
	var value: Variant = LIST[contract].get(key, missing)
	if value is int:
		var whole: int = value
		return whole
	return missing


static func table(contract: int, key: String) -> Dictionary:
	var value: Variant = LIST[contract].get(key, {})
	if value is Dictionary:
		var entries: Dictionary = value
		return entries
	return {}


static func name_key(contract: int) -> String:
	return "CONTRACT_%s" % id_of(contract).to_upper()


static func text_key(contract: int) -> String:
	return "CONTRACT_%s_TEXT" % id_of(contract).to_upper()


## Money for finishing it: the full reward once, a share of it after that.
static func reward(contract: int, done_before: bool) -> int:
	var full: int = number(contract, "reward")
	return roundi(float(full) * REPEAT_SHARE) if done_before else full
