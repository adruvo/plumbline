class_name SecondFalseBeat
extends JourneySecond
## Living, the faltering heart: four small hearts beat in the corners now, and one of them out of
## time. He goes to that one and holds it until it is quiet.

const MANY: int = 10
const EVERY: int = 72
const HOLD: int = 34
## Cells of the four, and ticks a bot listens before it knows.
const SPOTS: Array[Vector2i] = [Vector2i(4, 3), Vector2i(12, 3), Vector2i(4, 11), Vector2i(12, 11)]
const HEARS: int = 80

## Which one is false, ticks of the beat, ticks since it became false, ticks he holds one, and
## those he has found.
var wrong: int = 2
var clock: int = 0
var since: int = 0
var holds: int = 0
var found: int = 0


func kind() -> int:
	return Kind.FALSE_BEAT


## Ticks since this one has beaten.
func beat_of(which: int) -> int:
	return (clock + (EVERY / 2 if which == wrong else 0)) % EVERY


func update(sim: MineSim, way: Journey) -> bool:
	clock = (clock + 1) % EVERY
	since += 1
	if clock == 0:
		_tell(sim, sim.cell, Journey.Second.COMES)
	elif clock == EVERY / 2:
		_tell(sim, way.places[number] + SPOTS[wrong], Journey.Second.TURNS)
	var here: int = SPOTS.find(sim.cell - way.places[number])
	holds = holds + 1 if here >= 0 and sim.move_left == 0 else 0
	if holds < HOLD:
		return false
	holds = 0
	if here != wrong and since < EVERY:
		return false
	if here == wrong:
		found += 1
		_tell(sim, sim.cell, Journey.Second.HIT, found)
	else:
		found = maxi(found - 1, 0)
		_tell(sim, sim.cell, Journey.Second.FAILS)
	since = 0
	wrong = (wrong + sim.rng.range_int(1, 3)) % SPOTS.size()
	return found >= Journey.eased(sim, MANY)


func goal(sim: MineSim, way: Journey) -> Vector2i:
	if since < HEARS:
		return _here(sim, way) + (Vector2i.DOWN if _is_on_one(sim, way) else Vector2i.ZERO)
	return way.places[number] + SPOTS[wrong]


func _is_on_one(sim: MineSim, way: Journey) -> bool:
	return SPOTS.has(sim.cell - way.places[number])


func progress(_way: Journey) -> Vector2i:
	return Vector2i(found, MANY)


func next() -> int:
	return Kind.BLIND


func save() -> Dictionary:
	return {"wrong": wrong, "found": found}


func restore(data: Dictionary) -> void:
	wrong = clampi(Loose.whole(data.get("wrong", 2)), 0, SPOTS.size() - 1)
	found = clampi(Loose.whole(data.get("found", 0)), 0, MANY)
