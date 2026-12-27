class_name PatentTable
extends RefCounted
## The machines that hang in the three halls, two in each, one of them for the rest of the mine.
## They are carried like relics and have numbers after them, see RelicTable. Records as there; what
## they do in the mine stands in PerkRules.

const FIRST: int = 30
const LONGDRUM: int = 30
const TWINHOOK: int = 31
const RIVETGUN: int = 32
const PLUMBDRILL: int = 33
const BREATHER: int = 34
const FUSELINE: int = 35
const COUNT: int = 6
const HALLS: int = 3

const LIST: Array[Dictionary] = [
	{"id": "longdrum", "gear": [["cable_length", 1, 25]]},
	{"id": "twinhook", "gear": [["bag_size", 2, 0], ["corner_friction", 2, 0]]},
	{"id": "rivetgun", "gear": [["pitons", 1, 9], ["air_ticks", 0.75, 0]]},
	{"id": "plumbdrill"},
	{"id": "breather"},
	{"id": "fuseline", "gear": [["dynamite", 1, 2]]},
]
## Pieces the bag of the Long drum holds at most.
const DRUM_BAG: int = 10
## Bends up to which the Plumb drill bites harder, and above which it slips.
const STRAIGHT: int = 1
const CROOKED: int = 3
const BITE: int = 2
## Share of the air that is still used on a whole Breather line.
const BREATH: float = 0.3
## Ticks between one piton of the Fuse line and the next.
const STAGGER: int = 7


static func is_valid(patent: int) -> bool:
	return patent >= FIRST and patent < FIRST + COUNT


static func hall_of(patent: int) -> int:
	return (patent - FIRST) / 2


## side: 0 for the one on the left of the winch, 1 for the right.
static func of(hall: int, side: int) -> int:
	return FIRST + hall * 2 + side


static func other(patent: int) -> int:
	return FIRST + ((patent - FIRST) ^ 1)
