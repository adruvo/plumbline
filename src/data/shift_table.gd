class_name ShiftTable
extends RefCounted
## The shifts: four steps of difficulty for mines after the first win. Every step keeps the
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
const LAST: int = 4
const COUNT: int = 5

const CUT_LOSS: float = 6.0
const HEAVY_FROM: float = 0.5
const HEAVY_DRAIN: float = 1.5
const QUAKE_TICKS: int = 5400
const QUAKE_WARN: int = 180
## Ore sells for this much more per step.
const PAY_STEP: float = 0.1

## Price of starting a mine at the surface, in the Ember Hall or in the Iron Hall.
const START_PRICE: PackedInt32Array = [0, 800, 4000]
## The layer a miner must have seen before he can start there.
const START_LAYER: PackedInt32Array = [1, 3, 4]


static func start_key(start: int) -> String:
	return ["START_SURFACE", "GAME_LAYER_3", "GAME_LAYER_4"][start]


static func pay(shift: int) -> float:
	return 1.0 + PAY_STEP * float(clampi(shift, 0, LAST))


static func name_key(shift: int) -> String:
	return "SHIFT_%d" % shift


static func text_key(shift: int) -> String:
	return "SHIFT_%d_TEXT" % shift
