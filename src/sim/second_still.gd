class_name SecondStill
extends JourneySecond
## Living, the drum: eyes sleep in the walls. When the heart beats they open, and who moves then is
## seen. Between two beats he gathers what lies about.

const MANY: int = 14
const EVERY: Vector2i = Vector2i(120, 230)
const WARNS: int = 46
const OPEN: int = 44
## Ticks he may still be on his way once they are open.
const GRACE: int = 9
const LOSES: int = 2
const APART: int = 6

## Cell of the place where the next one lies, ticks until the beat (below 0: they are open), and
## what he has.
var spot: Vector2i = Vector2i(11, 9)
var left: int = 160
var taken: int = 0

var _seen: bool = false


func kind() -> int:
	return Kind.STILL


func is_warning() -> bool:
	return left > 0 and left <= WARNS


func is_open() -> bool:
	return left <= 0


func update(sim: MineSim, way: Journey) -> bool:
	left -= 1
	if left == WARNS:
		_tell(sim, sim.cell, Journey.Second.WARNS)
	elif left == 0:
		_seen = false
		_tell(sim, sim.cell, Journey.Second.COMES)
	elif left < -OPEN:
		left = sim.rng.range_int(EVERY.x, EVERY.y)
	if left < -GRACE and sim.move_left > 0 and not _seen:
		_seen = true
		taken = maxi(taken - LOSES, 0)
		_tell(sim, sim.cell, Journey.Second.FAILS)
	if sim.cell == way.places[number] + spot:
		taken += 1
		_tell(sim, sim.cell, Journey.Second.HIT, taken)
		_lay(sim)
	return taken >= Journey.eased(sim, MANY)


func _lay(sim: MineSim) -> void:
	var before: Vector2i = spot
	for turn: int in 20:
		spot = Vector2i(sim.rng.range_int(3, 13), sim.rng.range_int(2, 11))
		if absi(spot.x - before.x) + absi(spot.y - before.y) >= APART:
			return


func goal(sim: MineSim, way: Journey) -> Vector2i:
	return _here(sim, way) if left <= sim.gear.walk_ticks + 6 else way.places[number] + spot


func progress(_way: Journey) -> Vector2i:
	return Vector2i(taken, MANY)


func next() -> int:
	return Kind.ECHO


func save() -> Dictionary:
	return {"spot": [spot.x, spot.y], "left": left, "taken": taken}


func restore(data: Dictionary) -> void:
	spot = Loose.cell(data.get("spot", []), spot).clamp(Vector2i(3, 2), Vector2i(13, 11))
	left = clampi(Loose.whole(data.get("left", 160)), -OPEN, EVERY.y)
	taken = clampi(Loose.whole(data.get("taken", 0)), 0, MANY)
