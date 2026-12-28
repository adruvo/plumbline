class_name HeartTable
extends RefCounted
## The seven hearts, one for each nature of a mine in the order of NatureTable, and what each opens
## in the Great Winch, see docs/hearts.md. Pure data; the rules are in HeartRule and its files.

enum Gift { UNDER, PATENTS, MAP, CABLES, GRIP, KEEPER, HEIRLOOM }

const COUNT: int = NatureTable.COUNT
const IDS: PackedStringArray = [
	"heavy", "swinging", "broken", "floating", "clinging", "waking", "listening"
]
const COLORS: PackedColorArray = [
	Color("e8576a"),
	Color("8fd0ff"),
	Color("d9a066"),
	Color("4fc6c0"),
	Color("9d8cf0"),
	Color("ff9a3c"),
	Color("8fd45f"),
]
## Tiles of cable below the last bend or piton that the Swinging heart bears, and what each more
## strains in a second of pulling.
const CALM_LENGTH: float = 5.0
const SWING: float = 0.09
## A cable longer than this swings no harder.
const SWING_MOST: float = 10.0
const SWING_REST: float = 0.02
## Half of the Broken heart: this prize tells its lump from every other one.
const HALF: int = 9999999
const HALVES: int = 2
const HALF_ASIDE: int = 3
## How much harder every heart of the yard, the first to the seventh, pulls at the cable.
const WEIGHT: PackedFloat32Array = [1.0, 0.85, 0.95, 1.05, 1.15, 1.2, 1.25]
## What it loses of that each time it sank back in this mine, and how often that counts.
const TIRED: float = 0.2
const TIRES: int = 3
## What the Floating heart strains in a tile up with an empty bag, and what a full one takes off.
const LIFT: float = 0.045
const BALLAST: float = 0.9
## What a piton takes off the strain of the Floating heart, one in so many rows.
const NAIL: float = 0.45
const NAIL_ROWS: int = 5
## Strain a second of pulling for rock on his left and on his right.
const CLING: float = 0.22
## Lava behind the Waking heart: rows under the chamber it starts at, ticks for a row, ticks a stick
## under him holds it, and what it strains in a second once it is there.
const LAVA_UNDER: float = 4.0
const LAVA_TICKS: int = 40
const LAVA_HOLD: int = 480
const LAVA_STRAIN: float = 1.4
## Moving on a beat of the Listening heart, and what a pull strains otherwise.
const CAUGHT: float = 0.6
const SOFT_PULL: float = 0.04
const SOFT_REST: float = 0.05


static func name_key(heart: int) -> String:
	return "HEART_%s" % IDS[heart].to_upper()


## How it comes up, in one sentence.
static func rule_key(heart: int) -> String:
	return name_key(heart) + "_RULE"


## The same in a mine that is a journey, see Journey: the broken heart goes up on the beam there,
## and the floating one swims ahead.
static func journey_key(heart: int) -> String:
	match heart:
		NatureTable.FAULTED:
			return "HEART_WEIGHED_RULE"
		NatureTable.DROWNED:
			return "HEART_TOWING_RULE"
		NatureTable.IRON:
			return "HEART_LEANING_RULE"
		NatureTable.BURNING:
			return "HEART_KILN_RULE"
		NatureTable.LIVING:
			return "HEART_HEARING_RULE"
	return rule_key(heart)


static func gift_key(heart: int) -> String:
	return name_key(heart) + "_GIFT"
