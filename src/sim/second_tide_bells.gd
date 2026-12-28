class_name SecondTideBells
extends JourneySecond
## Drowned, the tide: the brake is gone. Bells hang on both walls, and each sounds only while the
## water stands at it. He runs with the tide, up and down again, from wall to wall.

## The cells he rings them from, off the corner of the place, in their order.
const BELLS: Array[Vector2i] = [
	Vector2i(4, 14),
	Vector2i(12, 11),
	Vector2i(12, 9),
	Vector2i(4, 6),
	Vector2i(12, 8),
	Vector2i(12, 10),
	Vector2i(4, 12),
	Vector2i(4, 14),
	Vector2i(12, 10),
	Vector2i(4, 7),
]
const TIDE: int = 1500

var rung: int = 0


func kind() -> int:
	return Kind.TIDE_BELLS


func bell(way: Journey) -> Vector2i:
	return way.places[number] + BELLS[mini(rung, BELLS.size() - 1)]


func update(sim: MineSim, way: Journey) -> bool:
	var locks: JourneyLocks = way as JourneyLocks
	locks.turn_tide(TIDE)
	var next: Vector2i = bell(way)
	var wall: int = -1 if BELLS[rung].x < 8 else 1
	if sim.cell == next and way.wish.x == wall and locks.surface(3) == next.y:
		rung += 1
		_tell(sim, next + Vector2i(wall, 0), Journey.Second.HIT, rung)
	return rung >= Journey.eased(sim, BELLS.size())


## Resting in the water he would drift off.
func leads(_sim: MineSim, way: Journey, reel: bool) -> bool:
	return way.wish == Vector2i.ZERO and not reel


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return bell(way)


func press(_sim: MineSim, way: Journey) -> Vector2i:
	var due: bool = (way as JourneyLocks).surface(3) == bell(way).y
	return Vector2i(-1 if BELLS[rung].x < 8 else 1, 0) if due else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(rung, BELLS.size())


func next() -> int:
	return Kind.CRATES


func save() -> Dictionary:
	return {"rung": rung}


func restore(data: Dictionary) -> void:
	rung = clampi(Loose.whole(data.get("rung", 0)), 0, BELLS.size() - 1)
