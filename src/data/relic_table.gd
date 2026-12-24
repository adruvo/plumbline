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
## Finding a room fills the tank.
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
	"eater",
	"pulley",
	"worm",
	"trolley",
	"shearpin",
	"airhose",
	"beads",
	"fuse",
	"harvest",
	"hotwire",
	"pole"
]

## Ore sells for this much more with the Lodestone.
const LODESTONE_VALUE: float = 1.2
## Corner friction is multiplied by this with the Silk spool.
const SPOOL_FRICTION: float = 0.5
## Air capacity multiplier of the Iron lung.
const LUNG_AIR: float = 1.4
## Hungry bit: extra drill power and the price in air.
const BIT_POWER: int = 2
const BIT_AIR_DRAIN: float = 1.4
## Tiles around the miner the Drag hook reaches.
const HOOK_REACH: int = 3
## Tiles of cable one knotted piton of the Splicing knife costs until the next winch.
const KNIFE_KNOT: float = 1.5
## Tiles of spare cable the Splicing knife splices in at every piton that is in the cable.
const KNIFE_SPARE: float = 1.0
## Tiles around a piton where the Breathing pin stops the air from running down.
const AIRPIN_REACH: int = 3
const CHARGE_ROWS: int = 5
const PLUMB_DRAIN: float = 0.5
## Bends the Plumb bob puts up with.
const PLUMB_BENDS: int = 2
## Share of a full bag the winch of the Counterweight runs faster by.
const BALLAST_LIFT: float = 0.5
## Share of the tank one bud is worth.
const BUD_AIR: float = 0.03
## Drill power per tile of cable the magnets hold, and the most it can give.
const SHOE_POWER: float = 0.35
const SHOE_MOST: int = 4
## Tiles of cable left from which the Last inch works.
const INCH_FROM: float = 12.0
const EATER_AIR: float = 0.1
## Tiles of cable one piton gives with the Pulley.
const PULLEY_LENGTH: float = 8.0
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
const POLE_LENGTH: float = 1.5
const POLE_MOST: float = 24.0


static func name_key(relic: int) -> String:
	return "RELIC_%s" % IDS[relic].to_upper()


static func text_key(relic: int) -> String:
	return "RELIC_%s_TEXT" % IDS[relic].to_upper()


## False for relics that would do nothing here: relics about a danger above the layer that
## has it. Nor the bit over the Kiln: with it the first drill is through the door of the Ember
## Hall, and the shale is over before it began.
static func is_useful(relic: int, layer: int, cable: int, nature: int = NatureTable.PLAIN) -> bool:
	var magnets: bool = layer >= 4 or nature == NatureTable.IRON
	if relic == CANARY:
		return layer <= 3
	if relic == COIL:
		return layer >= 2
	if relic == BIT:
		return layer >= 3
	if relic == GREENLUNG:
		return layer >= 5 or nature == NatureTable.LIVING
	if relic == HOTWIRE:
		return layer >= 2 and CableTable.HEAT[cable] >= 0.5
	if relic == SHOE:
		return magnets and CableTable.GRIP[cable] > 0.0
	if relic == POLE:
		return magnets and CableTable.GRIP[cable] > 0.0
	if relic == EATER:
		return magnets and CableTable.SPARK_HEAT[cable] <= 0.0
	return true
