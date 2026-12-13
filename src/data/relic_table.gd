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
const COUNT: int = 14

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
	"charge"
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


static func name_key(relic: int) -> String:
	return "RELIC_%s" % IDS[relic].to_upper()


static func text_key(relic: int) -> String:
	return "RELIC_%s_TEXT" % IDS[relic].to_upper()


## False for relics that would do nothing here: a knife for a line that splices anyway,
## heat relics above the layers that are hot.
static func is_useful(relic: int, layer: int, cable: int) -> bool:
	if relic == KNIFE:
		return CableTable.SPLICE[cable] == 0
	if relic == COIL:
		return layer >= 2
	return true
