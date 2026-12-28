class_name JourneyBells
extends RefCounted
## The second gulf of the Hollow mine: plates of iron lie over its cracked walls. The gong over them
## lifts the plates for as long as it sounds: he strikes it, goes down his cable while he swings,
## and breaks what lies open. See JourneySwing.

## The gulf it is in, how long a gong sounds, and the row between its two pairs of walls.
const PLACE: int = 1
const SOUNDS: int = 600
const MIDDLE: int = 14
## Rows of the gongs over the upper and the lower walls.
const GONGS: PackedInt32Array = [7, 16]

## Ticks the plates of the upper and of the lower walls stay up.
var open: PackedInt32Array = PackedInt32Array([0, 0])


func update() -> void:
	for half: int in 2:
		open[half] = maxi(open[half] - 1, 0)


static func half_of(row: int) -> int:
	return 0 if row < MIDDLE else 1


## row: from the top of the gulf.
func is_shut(row: int) -> bool:
	return open[half_of(row)] == 0


func strike(row: int) -> void:
	open[half_of(row)] = SOUNDS


## The row he wants to hang in for the wall in this row.
func goal(row: int) -> int:
	return GONGS[half_of(row)] if is_shut(row) else row


func save() -> Array:
	return Array(open)


func restore(data: Variant) -> void:
	open = Loose.amounts(data, 2)
