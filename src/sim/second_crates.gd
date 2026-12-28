class_name SecondCrates
extends JourneySecond
## Drowned, the tide, and then: crates come up with the water, and every one belongs into another
## hole in the wall. While he leans on the brake the water stands still, and the crate drifts to
## its wall. He has to brake at the right height.

const MANY: int = 6
const TIDE: int = 720
const DRIFTS: float = 2.0
const MIDDLE: float = 8.0
## The holes as cells from the corner of the place.
const HOLES: Array[Vector2i] = [Vector2i(3, 9), Vector2i(13, 6), Vector2i(13, 13)]
const REACHED: float = 1.0

var hole: int = 0
var at: float = MIDDLE
var stowed: int = 0


func kind() -> int:
	return Kind.CRATES


func begin(sim: MineSim, way: Journey) -> void:
	(way as JourneyLocks).brake = 0
	_next(sim)


func _next(sim: MineSim) -> void:
	at = MIDDLE
	hole = (hole + sim.rng.range_int(1, HOLES.size() - 1)) % HOLES.size()


func is_right(way: Journey) -> bool:
	return (way as JourneyLocks).surface(3) == way.places[number].y + HOLES[hole].y


func update(sim: MineSim, way: Journey) -> bool:
	var locks: JourneyLocks = way as JourneyLocks
	if locks.brake <= 0:
		locks.turn_tide(TIDE)
		at = move_toward(at, MIDDLE, DRIFTS * SECOND)
		return false
	locks.brake -= 1
	at = move_toward(at, float(HOLES[hole].x), DRIFTS * SECOND)
	if absf(at - float(HOLES[hole].x)) > REACHED:
		return false
	locks.brake = 0
	if not is_right(way):
		at = MIDDLE
		_tell(sim, way.places[number] + HOLES[hole], Journey.Second.FAILS)
		return false
	stowed += 1
	_tell(sim, way.places[number] + HOLES[hole], Journey.Second.HIT, stowed)
	_next(sim)
	return stowed >= Journey.eased(sim, MANY)


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return way.places[number] + Vector2i(4, 3)


func press(_sim: MineSim, way: Journey) -> Vector2i:
	var brakes: bool = is_right(way) and (way as JourneyLocks).brake <= 0 and at == MIDDLE
	return Vector2i.LEFT if brakes else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(stowed, MANY)


func save() -> Dictionary:
	return {"hole": hole, "stowed": stowed}


func restore(data: Dictionary) -> void:
	hole = clampi(Loose.whole(data.get("hole", 0)), 0, HOLES.size() - 1)
	stowed = clampi(Loose.whole(data.get("stowed", 0)), 0, MANY)
