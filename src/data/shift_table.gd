class_name ShiftTable
extends RefCounted
## The shifts: eight steps of difficulty for mines after the first win. Every step keeps the
## rules of the ones before it, adds exactly one, and pays better. Pure data.

## Nothing special.
const DAY: int = 0
## Loose rock waits half as long before it falls.
const LOOSE_ROCK: int = 1
## Every cut takes a piece off the cable for the rest of the mine.
const SHORT_CABLE: int = 2
## More than half a bag makes the miner breathe harder.
const HEAVY_BAG: int = 3
## The ground shakes on a fixed beat and loose rock breaks through thin ceilings.
const QUAKES: int = 4
## Every bend slows the winch twice as much.
const RUSTY_WINCH: int = 5
## Every trip from a winch takes a piece off the cable, until the next hall.
const WORN_DRUM: int = 6
## Many bends at once since the last piton crack any cable.
const BRITTLE: int = 7
## The whole mine heals like the Living Rock, only slower: no hole stays but the one the
## cable lies in.
const CLOSING: int = 8
const LAST: int = 8
const COUNT: int = 9

const BRITTLE_BENDS: int = 10
const CUT_LOSS: float = 4.0
## The loss stops here: the heart stays in reach of a full cable after any number of cuts.
const CUT_LOSS_MOST: float = 16.0
const RUSTY_BENDS: float = 2.0
const DRUM_LOSS: float = 1.0
const HEAVY_FROM: float = 0.5
const HEAVY_DRAIN: float = 1.5
const QUAKE_TICKS: int = 5400
const QUAKE_WARN: int = 180
## Ore sells for this much more per step.
const PAY_STEP: float = 0.1

## Price of starting a mine at the surface or in one of the halls: Ember, Iron, Living.
## The last one is the mine under the heart, for whoever has brought it up once.
const START_PRICE: PackedInt32Array = [0, 800, 4000, 9000, 0, 0]
## The layer a miner must have seen before he can start there.
const START_LAYER: PackedInt32Array = [1, 3, 4, 5, 5, 5]
const START_ENDLESS: int = 4
## The Old Drum, for whoever has all seven hearts, see DrumRules.
const START_DRUM: int = 5

## The deepest start that still counts: whoever lets the lift take him past the Kiln brings
## up a heart, but opens no shift with it.
const DEEPEST_COUNTED_START: int = 1


static func start_key(start: int) -> String:
	var keys: PackedStringArray = [
		"START_SURFACE",
		"GAME_LAYER_3",
		"GAME_LAYER_4",
		"GAME_LAYER_5",
		"START_ENDLESS",
		"START_DRUM"
	]
	return keys[start]


static func pay(shift: int) -> float:
	return 1.0 + PAY_STEP * float(clampi(shift, 0, LAST))


static func name_key(shift: int) -> String:
	return "SHIFT_%d" % shift


static func text_key(shift: int) -> String:
	return "SHIFT_%d_TEXT" % shift
