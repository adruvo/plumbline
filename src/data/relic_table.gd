class_name RelicTable
extends RefCounted
## Relics found in chests underground. Each changes the rules of the current descent.

const LODESTONE: int = 0
const SPOOL: int = 1
const LUNG: int = 2
const BIT: int = 3
const CANARY: int = 4
## The cable saws through every ordinary rock, not only shale.
const SAW: int = 5
## Any cable can be spliced where it was cut.
const KNIFE: int = 6
## Ore that falls near the miner jumps into the bag.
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
## A cable without a single bend feeds the miner air.
const PLUMB: int = 14
## Buds that are broken open give air.
const GREENLUNG: int = 15
## Magnet rock that holds the cable drives the drill.
const SHOE: int = 16
## The drill bites twice as hard on the last tiles of cable.
const INCH: int = 17
## Finding a room fills the tank.
const ECHO: int = 18
## Sparks give air instead of taking it.
const EATER: int = 19
const COUNT: int = 20

const IDS: PackedStringArray = [
	"lodestone",
	"spool",
	"lung",
	"bit",
	"canary",
	"saw",
	"knife",
	"hook",
	"airpin",
	"ballast",
	"geode",
	"bell",
	"coil",
	"charge",
	"plumb",
	"greenlung",
	"shoe",
	"inch",
	"echo",
	"eater"
]

## Ore sells for this much more with the Lodestone.
const LODESTONE_VALUE: float = 1.25
## Corner friction is multiplied by this with the Silk spool.
const SPOOL_FRICTION: float = 0.5
## Air capacity multiplier of the Iron lung.
const LUNG_AIR: float = 1.3
## Hungry bit: extra drill power and the price in air.
const BIT_POWER: int = 2
const BIT_AIR_DRAIN: float = 1.2
## Tiles around the miner the Drag hook reaches.
const HOOK_REACH: int = 3
## Tiles around a piton where the Breathing pin stops the air from running down.
const AIRPIN_REACH: int = 2
const CHARGE_ROWS: int = 5
const PLUMB_DRAIN: float = 0.5
## Share of the tank one bud is worth.
const BUD_AIR: float = 0.01
## Drill power per tile of cable the magnets hold, and the most it can give.
const SHOE_POWER: float = 0.5
const SHOE_MOST: int = 6
## Tiles of cable left from which the Last inch works.
const INCH_FROM: float = 8.0
const EATER_AIR: float = 0.1


static func name_key(relic: int) -> String:
	return "RELIC_%s" % IDS[relic].to_upper()


static func text_key(relic: int) -> String:
	return "RELIC_%s_TEXT" % IDS[relic].to_upper()


## False for relics that would do nothing here: a knife for a line that splices anyway,
## relics about a danger above the layer that has it.
static func is_useful(relic: int, layer: int, cable: int) -> bool:
	if relic == KNIFE:
		return CableTable.SPLICE[cable] == 0
	if relic == COIL:
		return layer >= 2
	if relic == GREENLUNG:
		return layer >= 5
	if relic == SHOE:
		return layer >= 4 and CableTable.GRIP[cable] > 0.0
	if relic == EATER:
		return layer >= 4 and CableTable.SPARK_HEAT[cable] <= 0.0
	return true
