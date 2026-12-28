class_name SecondEcho
extends JourneySecond
## Living, the drum, and then: something in the wall answers him. With every beat a ring goes out
## from him as far as it is away from him, and no further. Where three rings meet he finds it.

const MANY: int = 9
const EVERY: int = 84
## Rings from one place before it tells the bot where it is.
const RINGS: int = 2
const NEAR: float = 1.1
const APART: int = 7

## Cell of the place it is in, ticks since the last ring, rings for this one, and those he found.
var spot: Vector2i = Vector2i(12, 4)
var clock: int = 0
var rings: int = 0
var found: int = 0
## Where he was when the last ring went out, for the picture.
var from: Vector2i = Vector2i.ZERO


func kind() -> int:
	return Kind.ECHO


func far(way: Journey, cell: Vector2i) -> float:
	return Vector2(cell - way.places[number]).distance_to(Vector2(spot))


func update(sim: MineSim, way: Journey) -> bool:
	clock += 1
	if clock < EVERY:
		return false
	clock = 0
	from = sim.cell
	rings += 1
	if far(way, sim.cell) > NEAR:
		_tell(sim, sim.cell, Journey.Second.COMES, clampi(roundi(far(way, sim.cell)), 1, 15))
		return false
	found += 1
	rings = 0
	_tell(sim, way.places[number] + spot, Journey.Second.HIT, found)
	var before: Vector2i = spot
	for turn: int in 20:
		spot = Vector2i(sim.rng.range_int(3, 13), sim.rng.range_int(2, 11))
		if absi(spot.x - before.x) + absi(spot.y - before.y) >= APART:
			break
	return found >= Journey.eased(sim, MANY)


func goal(sim: MineSim, way: Journey) -> Vector2i:
	return _here(sim, way) if rings < RINGS else way.places[number] + spot


func progress(_way: Journey) -> Vector2i:
	return Vector2i(found, MANY)


func save() -> Dictionary:
	return {"spot": [spot.x, spot.y], "found": found}


func restore(data: Dictionary) -> void:
	spot = Loose.cell(data.get("spot", []), spot).clamp(Vector2i(3, 2), Vector2i(13, 11))
	found = clampi(Loose.whole(data.get("found", 0)), 0, MANY)
