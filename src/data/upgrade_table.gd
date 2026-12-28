class_name UpgradeTable
extends RefCounted
## The shop: ten upgrade lines with their values and prices per level. Pure data.
## VALUES[id][level] is the stat at that level, COSTS[id][level] the price to reach
## level + 1. Level 0 is what a new miner owns.

## The groups of the wall, by what a part is for.
enum Group { ROPE, DIG, AIR, HAUL, SIGHT }

const CABLE: StringName = &"cable"
const DRILL: StringName = &"drill"
const TANK: StringName = &"tank"
const BAG: StringName = &"bag"
const LAMP: StringName = &"lamp"
const WINCH: StringName = &"winch"
const PITONS: StringName = &"pitons"
const DYNAMITE: StringName = &"dynamite"
## Two tools that are found in the mine before anybody sells more of them, see TaleTable.
const RUNNER: StringName = &"runner"
const FORK: StringName = &"fork"

const GROUPS: Array[Array] = [
	[CABLE, PITONS],
	[DRILL, DYNAMITE],
	[TANK, WINCH],
	[BAG, RUNNER],
	[LAMP, FORK],
]
## Found in the mine before anybody sells more of them.
const TOOLS: Array[StringName] = [RUNNER, FORK]
const GROUP_KEYS: PackedStringArray = [
	"SHOP_GROUP_ROPE", "SHOP_GROUP_DIG", "SHOP_GROUP_AIR", "SHOP_GROUP_HAUL", "SHOP_GROUP_SIGHT"
]
const IDS: Array[StringName] = [
	CABLE, DRILL, TANK, BAG, LAMP, WINCH, PITONS, DYNAMITE, RUNNER, FORK
]

const VALUES: Dictionary[StringName, Array] = {
	CABLE: [20.0, 30.0, 42.0, 56.0, 72.0, 90.0],
	DRILL: [1.0, 2.0, 3.0, 5.0, 7.0, 10.0],
	TANK: [50.0, 70.0, 95.0, 125.0, 160.0, 200.0],
	BAG: [6.0, 10.0, 15.0, 22.0, 30.0, 40.0],
	LAMP: [4.0, 5.0, 6.5, 8.0],
	WINCH: [10.0, 12.0, 15.0, 19.0, 24.0],
	PITONS: [0.0, 1.0, 2.0, 3.0],
	DYNAMITE: [0.0, 1.0, 2.0, 3.0],
	RUNNER: [0.0, 1.0, 2.0, 3.0],
	FORK: [0.0, 45.0, 80.0, 130.0],
}

const COSTS: Dictionary[StringName, Array] = {
	CABLE: [50, 360, 1750, 4800, 7500],
	DRILL: [60, 1800, 3300, 6500, 17000],
	TANK: [40, 250, 1500, 5700, 11000],
	BAG: [45, 300, 1700, 6400, 14000],
	LAMP: [50, 320, 1700],
	WINCH: [70, 480, 3400, 15000],
	PITONS: [90, 550, 2300],
	DYNAMITE: [260, 630, 2800],
	RUNNER: [1400, 6900, 16000],
	FORK: [2500, 10000, 20000],
}

## What a bend costs the winch at each of its levels, and how fast each cable heats up.
const FRICTION: PackedFloat32Array = [0.2, 0.17, 0.14, 0.11, 0.08]
const HEATING: PackedFloat32Array = [1.0, 1.0, 0.9, 0.8, 0.7, 0.6]
## Ticks of one step on foot.
const WALK: int = 7
## Lines that were sold until 0.21.0, with what every level of them cost, see SaveMigrations.
const SOLD_BACK: Dictionary[String, Array] = {
	"grease": [60, 400, 1950],
	"boots": [60, 440, 2100],
	"scanner": [100, 900],
	"sheath": [200, 2200],
	"jacket": [900, 6700],
	"beacon": [500, 5200],
	"survey": [150, 1600],
}

## Fixed kit of the daily run so every player digs with the same gear.
const DAILY_LEVELS: Dictionary[StringName, int] = {
	CABLE: 2,
	DRILL: 2,
	TANK: 2,
	BAG: 2,
	LAMP: 1,
	WINCH: 1,
	PITONS: 1,
	DYNAMITE: 1,
	RUNNER: 0,
	FORK: 0,
}

## Kit of the weekly dig, which starts in the Ember Hall.
const WEEKLY_LEVELS: Dictionary[StringName, int] = {
	CABLE: 4,
	DRILL: 4,
	TANK: 4,
	BAG: 3,
	LAMP: 2,
	WINCH: 3,
	PITONS: 2,
	DYNAMITE: 2,
	RUNNER: 1,
	FORK: 0,
}

## Cards in a row of the shop, and the money a miner must have earned before a row comes out.
const ROW: int = 5
const ROW_OPENS: PackedInt32Array = [0, 60]
## The layer a miner has to know before a tool is sold that he did not find: nobody goes without.
const FOUND: Dictionary[StringName, int] = {RUNNER: 3, FORK: 4}


static func opens_at(id: StringName) -> int:
	return ROW_OPENS[clampi(IDS.find(id) / ROW, 0, ROW_OPENS.size() - 1)]


static func group(id: StringName) -> int:
	for at: int in GROUPS.size():
		if GROUPS[at].has(id):
			return at
	return Group.ROPE


static func max_level(id: StringName) -> int:
	return VALUES[id].size() - 1 if VALUES.has(id) else 0


static func value(id: StringName, level: int) -> float:
	if not VALUES.has(id):
		return 0.0
	var values: Array = VALUES[id]
	var stat: float = values[clampi(level, 0, values.size() - 1)]
	return stat


## Price of the step from level to level + 1, -1 when the line is finished or unknown.
static func cost(id: StringName, level: int) -> int:
	if not COSTS.has(id):
		return -1
	var costs: Array = COSTS[id]
	if level < 0 or level >= costs.size():
		return -1
	var price: int = costs[level]
	return price


static func name_key(id: StringName) -> String:
	return "UPGRADE_%s" % String(id).to_upper()


static func text_key(id: StringName) -> String:
	return "UPGRADE_%s_TEXT" % String(id).to_upper()
