class_name HomeTable
extends RefCounted
## What the keeper has built for the yard when the player pays for it. None of it helps in the
## mine: it is there to come home to. In the order of the prices, so that the next wish is never
## far, and the last ones are worth more than a career leaves over.

const FIRE: StringName = &"fire"
const PAINT: StringName = &"paint"
const GARDEN: StringName = &"garden"
const ORCHARD: StringName = &"orchard"
const MILL: StringName = &"mill"
const CLOCK: StringName = &"clock"
const DOME: StringName = &"dome"
const BALLOON: StringName = &"balloon"
const IDS: Array[StringName] = [FIRE, PAINT, GARDEN, ORCHARD, MILL, CLOCK, DOME, BALLOON]
const PRICES: Dictionary[StringName, int] = {
	FIRE: 250,
	PAINT: 450,
	GARDEN: 800,
	ORCHARD: 1300,
	MILL: 2000,
	CLOCK: 2800,
	DOME: 4000,
	BALLOON: 6000,
}
## The layer he has to have seen before the keeper speaks of it. By then the money is no longer
## needed for the first parts.
const LAYERS: Dictionary[StringName, int] = {
	FIRE: 2,
	PAINT: 2,
	GARDEN: 2,
	ORCHARD: 3,
	MILL: 3,
	CLOCK: 4,
	DOME: 4,
	BALLOON: 5,
}
## Colors the roof may have once somebody paints it. The first one is the old red.
const ROOFS: int = 5
## Trips after which garden and orchard look different again.
const GROWS: PackedInt32Array = [1, 3, 6, 10]


static func is_valid(id: StringName) -> bool:
	return IDS.has(id)


static func price(id: StringName) -> int:
	return PRICES[id]


## How far something that grows has come, 0 fresh in the ground to GROWS.size().
static func stage(trips: int) -> int:
	var step: int = 0
	while step < GROWS.size() and trips >= GROWS[step]:
		step += 1
	return step


static func name_key(id: StringName) -> String:
	return "HOME_%s" % String(id).to_upper()


static func text_key(id: StringName) -> String:
	return "HOME_%s_TEXT" % String(id).to_upper()
