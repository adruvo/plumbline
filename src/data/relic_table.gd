class_name RelicTable
extends RefCounted
## Relics found in chests underground. Each changes the rules of the current descent. A record says
## what a relic needs to be of use and what it adds to the kit; what it does in the mine stands in
## PerkRules. Patents, see PatentTable, are carried and read like relics but hang in the halls.

const LODESTONE: int = 0
const SPOOL: int = 1
const LUNG: int = 2
const BIT: int = 3
## Gas gives air instead of taking it.
const CANARY: int = 4
## The cable saws through every ordinary rock, not only shale.
const SAW: int = 5
## Every piton in the cable holds a spliced-in spare metre, with no piton left one is knotted
## from the cable itself, any cable can be spliced where it was cut and a cut keeps the bag.
const KNIFE: int = 6
## Ore that lies near the miner jumps into the bag, and ore beside a tile the drill breaks,
## across the way it digs, is hooked out of the rock.
const HOOK: int = 7
## Near a piton no air is used.
const AIRPIN: int = 8
## The fuller the bag, the faster the winch.
const BALLAST: int = 9
## Boulders that come down burst into ore.
const GEODE: int = 10
## The first blackout ends at the winch instead of ending the descent.
const BELL: int = 11
## The hotter the cable, the faster the winch.
const COIL: int = 12
## Dynamite blasts a shaft straight down.
const CHARGE: int = 13
## A cable with hardly a bend feeds the miner air.
const PLUMB: int = 14
## Buds that are broken open give air.
const GREENLUNG: int = 15
## Magnet rock that holds the cable drives the drill.
const SHOE: int = 16
## The drill bites twice as hard on the last tiles of cable.
const INCH: int = 17
## Finding a room fills the tank and shows the next ones.
const ECHO: int = 18
## Sparks give air instead of taking it.
const EATER: int = 19
## Everything from here on has to be opened first, by orders and by the heart.
const FIRST_CLOSED: int = 20
## Every piton in the rock lets out more cable.
const PULLEY: int = 20
## Every bend on the cable drives the drill.
const WORM: int = 21
## Ore that does not fit into the bag hangs on the cable and comes up with it, and the
## winch feels only part of the load.
const TROLLEY: int = 22
## A piton tears out instead of the cable.
const SHEARPIN: int = 23
## The less cable is out, the slower the air runs down, and the other way round.
const AIRHOSE: int = 24
## Ore sells for more the more bends the trip had.
const BEADS: int = 25
## Dynamite goes off at the last bend and spares the cable.
const FUSE: int = 26
## The cable saws through ore in every layer, and the ore lands in the bag.
const HARVEST: int = 27
## A warm cable melts its way through every ordinary rock.
const HOTWIRE: int = 28
## Magnet rock that holds the cable lets it out instead of tying it up.
const POLE: int = 29
const COUNT: int = 30

## id, and what is not plain about it:
##   gone    no longer dealt; a mine in progress keeps it
##   from, until   layers it is of use in; or: the nature in which it is of use in every layer
##   heat, grip, sparks   what the cable has to be like
##   gear    changes of the kit: name in Loadout, factor, plus
const LIST: Array[Dictionary] = [
	{"id": "lodestone", "gone": true, "gear": [["value_multiplier", 1.2, 0]]},
	{"id": "spool", "gone": true, "gear": [["corner_friction", 0.5, 0]]},
	{"id": "lung", "gone": true, "gear": [["air_ticks", 1.4, 0]]},
	{"id": "bit", "gone": true, "gear": [["drill_power", 1, 2], ["air_drain", 1.4, 0]]},
	{"id": "canary", "until": 3, "gear": [["gas_proof", 1, 1]]},
	{"id": "saw", "gear": [["saws_any_rock", 1, 1]]},
	{"id": "knife", "gear": [["can_splice", 1, 1]]},
	{"id": "hook"},
	{"id": "airpin", "gear": [["pitons", 1, 1]]},
	{"id": "ballast"},
	{"id": "geode"},
	{"id": "bell"},
	{"id": "coil", "from": 2},
	{"id": "charge", "gear": [["dynamite", 1, 1]]},
	{"id": "plumb"},
	{"id": "greenlung", "from": 5, "or": NatureTable.LIVING},
	{"id": "shoe", "from": 4, "or": NatureTable.IRON, "grip": true},
	{"id": "inch", "gone": true},
	{"id": "echo"},
	{"id": "eater", "from": 4, "or": NatureTable.IRON, "sparks": true},
	{"id": "pulley", "gear": [["pitons", 1, 1]]},
	{"id": "worm"},
	{"id": "trolley"},
	{"id": "shearpin", "gear": [["pitons", 1, 3]]},
	{"id": "airhose"},
	{"id": "beads"},
	{"id": "fuse", "gear": [["dynamite", 1, 1]]},
	{"id": "harvest"},
	{"id": "hotwire", "from": 2, "heat": 0.5},
	{"id": "pole", "from": 4, "or": NatureTable.IRON, "grip": true},
]

## Tiles around the miner the Drag hook reaches.
const HOOK_REACH: int = 3
## Tiles of cable one knotted piton of the Splicing knife costs until the next winch.
const KNIFE_KNOT: float = 1.5
## Tiles of spare cable the Splicing knife splices in at every piton that is in the cable.
const KNIFE_SPARE: float = 1.0
## Tiles around a piton where the Breathing pin stops the air from running down.
const AIRPIN_REACH: int = 3
const CHARGE_ROWS: int = 5
const PLUMB_DRAIN: float = 0.35
## Bends the Plumb bob puts up with.
const PLUMB_BENDS: int = 2
## Share of a full bag the winch of the Counterweight runs faster by.
const BALLAST_LIFT: float = 0.5
## Share of the tank one bud is worth.
const BUD_AIR: float = 0.06
## Drill power per tile of cable the magnets hold, and the most it can give.
const SHOE_POWER: float = 0.35
const SHOE_MOST: int = 4
## Tiles of cable left from which the Last inch works.
const INCH_FROM: float = 12.0
const EATER_AIR: float = 0.1
## Tiles of cable one piton gives with the Pulley.
const PULLEY_LENGTH: float = 10.0
## Pitons the Pulley counts at most.
const PULLEY_MOST: int = 4
## Bends that make one step of drill power with the Worm gear, and the most steps.
const WORM_BENDS: int = 4
const WORM_MOST: int = 1
## Pieces of ore the Trolley can carry on the cable.
const TROLLEY_MOST: int = 12
## Share of the load the winch still feels with the Trolley.
const TROLLEY_WEIGHT: float = 0.4
## Air drain with the Air hose: with no cable out, and with all of it.
const AIRHOSE_DRAIN: Vector2 = Vector2(0.45, 1.5)
## Share of the price one bend adds with the Knotted string, and the most bends it counts.
const BEADS_PAY: float = 0.015
const BEADS_MOST: int = 8
## Heat from which the Hot wire cuts, and how hard.
const HOTWIRE_FROM: float = 0.3
const HOTWIRE_BITE: int = 3
## Tiles of cable every held tile gives with the Reversed pole, and the most of it.
const POLE_LENGTH: float = 2.5
const POLE_MOST: float = 40.0
## Share of the tank a tick in gas gives with the Brass canary, and the rooms the Echo stone shows.
const CANARY_AIR: float = 0.0012
const ECHO_ROOMS: int = 2


static func record(relic: int) -> Dictionary:
	if TwistTable.is_valid(relic):
		return TwistTable.LIST[relic - TwistTable.FIRST]
	return (
		PatentTable.LIST[relic - PatentTable.FIRST] if PatentTable.is_valid(relic) else LIST[relic]
	)


static func is_valid(relic: int) -> bool:
	return is_found(relic) or PatentTable.is_valid(relic) or TwistTable.is_valid(relic)


## One of those that lie in chests: neither a patent nor what is different in a round.
static func is_found(relic: int) -> bool:
	return relic >= 0 and relic < COUNT


static func name_key(relic: int) -> String:
	var kind: String = "PATENT" if PatentTable.is_valid(relic) else "RELIC"
	if TwistTable.is_valid(relic):
		kind = "TWIST"
	return "%s_%s" % [kind, str(record(relic)["id"]).to_upper()]


static func text_key(relic: int) -> String:
	return "%s_TEXT" % name_key(relic)


## Relics that still lie in chests.
static func dealt() -> PackedInt32Array:
	var all: PackedInt32Array = PackedInt32Array()
	for relic: int in COUNT:
		if not LIST[relic].has("gone"):
			all.append(relic)
	return all


## Those of them that are closed until an order or the heart opens them.
static func closed() -> PackedInt32Array:
	var all: PackedInt32Array = PackedInt32Array()
	for relic: int in range(FIRST_CLOSED, COUNT):
		all.append(relic)
	return all


## False for relics that would do nothing here: relics about a danger above the layer that has it,
## or that ask for another cable.
static func is_useful(relic: int, layer: int, cable: int, nature: int = NatureTable.PLAIN) -> bool:
	var about: Dictionary = LIST[relic]
	var from: int = about.get("from", 1)
	var until: int = about.get("until", 5)
	var home: int = about.get("or", NatureTable.PLAIN)
	if layer > until or (layer < from and (home == NatureTable.PLAIN or home != nature)):
		return false
	var warm: float = about.get("heat", 0.0)
	if CableTable.HEAT[cable] < warm:
		return false
	if about.has("grip") and CableTable.GRIP[cable] <= 0.0:
		return false
	return not about.has("sparks") or CableTable.SPARK_HEAT[cable] <= 0.0
