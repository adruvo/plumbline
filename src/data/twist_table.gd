class_name TwistTable
extends RefCounted
## What is different in a round of the endless mine: two are laid out at the winch it begins at,
## he takes one. They are carried like relics, with numbers after the patents (see RelicTable), and
## are gone with the round. A mine with a heart of its own has one as well, from the winch of its
## third layer to the next one. What they do in the mine stands in TwistRules.

const FIRST: int = 40
const COUNT: int = 7
## Air comes from below, the winch pulls only with a weight, hunters come in pairs, the lamp is out,
## a long thin cable, sticks instead of a drill, the roof follows him.
const DEEPAIR: int = 40
const COUNTERWEIGHT: int = 41
const PAIR: int = 42
const NIGHT: int = 43
const THREAD: int = 44
const POWDER: int = 45
const ROOF: int = 46

## What is left of the drill with the sticks.
const BITE: float = 0.7
const LIST: Array[Dictionary] = [
	{"id": "deepair"},
	{"id": "counterweight"},
	{"id": "pair"},
	{"id": "night", "gear": [["lamp_radius", 0, 2.2], ["pitons", 1, 5]]},
	{"id": "thread", "gear": [["cable_length", 1.4, 0], ["brittle", 0, 4]]},
	{"id": "powder", "gear": [["drill_power", BITE, 0], ["dynamite", 1, 2]]},
	{"id": "roof"},
]
## The one every mine with a heart of its own is known for, by NatureTable.
const OF_MINE: PackedInt32Array = [ROOF, THREAD, COUNTERWEIGHT, DEEPAIR, PAIR, POWDER, NIGHT]
## Share of the tank a winch fills, and what one new row of a trip gives.
const HALF_TANK: float = 0.5
const ROW_AIR: float = 0.035
## Share of a full bag from which the winch pulls, and how much faster it runs then.
const WEIGHT: float = 0.34
const DROP_SPEED: float = 0.5
## What a beaten beast of a pair brings, in coins.
const TROPHY: int = 600
## Tiles a piton lights up in the dark.
const PIN_LIGHT: int = 3
## Ticks until the next stick is in his belt.
const STICK: int = 540
## Ticks between two falls of the roof, how long it cracks before that, and pieces that fall.
const FALLS: int = 900
const CRACKS: int = 90
const PIECES: int = 3

## Those that would make what is to be done in a mine impossible, by NatureTable.
static var never: Array[PackedInt32Array] = [
	PackedInt32Array([]),
	PackedInt32Array([COUNTERWEIGHT, ROOF]),
	PackedInt32Array([THREAD]),
	PackedInt32Array([COUNTERWEIGHT]),
	PackedInt32Array([COUNTERWEIGHT]),
	PackedInt32Array([]),
	PackedInt32Array([COUNTERWEIGHT])
]


static func is_valid(twist: int) -> bool:
	return twist >= FIRST and twist < FIRST + COUNT
