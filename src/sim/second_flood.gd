class_name SecondFlood
extends JourneySecond
## Drowned, the locks: the barge is down, and water breaks into all three locks at once. Every wheel
## empties its own now. None may run over until the pumps have it.

const HOLDS: int = 60 * 45
## Rows a second that come in at first and at the end, and that a wheel lets out.
const COMES_IN: Vector2 = Vector2(0.17, 0.36)
const LETS_OUT: float = 2.7
const LOCKS: int = 3
const BACK: int = 60 * 7
const NEAR_FULL: float = 0.8

var held: int = 0

var _burst: int = 0


func kind() -> int:
	return Kind.FLOOD


func begin(_sim: MineSim, way: Journey) -> void:
	for lock: int in LOCKS:
		(way as JourneyLocks).levels[JourneyLocks.LOCKS + lock] = 1.0


## The lock whose wheel he leans on, -1 for none.
func lock_at(sim: MineSim, way: Journey) -> int:
	if way.wish.x == 0 or way.mark_at(number, sim.cell + way.wish) != "2":
		return -1
	return (sim.cell.y - way.places[number].y - 3) / 6


func update(sim: MineSim, way: Journey) -> bool:
	var locks: JourneyLocks = way as JourneyLocks
	held += 1
	if sim.ticks % 240 == 0:
		_burst = sim.rng.range_int(0, LOCKS - 1)
		_tell(sim, wheel_of(way, _burst), Journey.Second.WARNS)
	var share: float = float(held) / float(HOLDS)
	var turns: int = lock_at(sim, way)
	for lock: int in LOCKS:
		var tub: int = JourneyLocks.LOCKS + lock
		var step: float = lerpf(COMES_IN.x, COMES_IN.y, share) * (1.5 if lock == _burst else 1.0)
		if lock == turns:
			step -= LETS_OUT
		locks.levels[tub] = maxf(locks.levels[tub] + step * SECOND, 0.0)
		if locks.levels[tub] >= JourneyLocks.full(tub):
			locks.levels[tub] = 1.0
			held = maxi(held - BACK, 0)
			_tell(sim, wheel_of(way, lock), Journey.Second.FAILS)
	if turns >= 0 and sim.ticks % 24 == 0:
		_tell(sim, sim.cell + way.wish, Journey.Second.RUNS)
	return held >= Journey.eased(sim, HOLDS)


func leads(sim: MineSim, way: Journey, reel: bool) -> bool:
	return not reel and lock_at(sim, way) >= 0


## The cell of the wheel of a lock.
static func wheel_of(way: Journey, lock: int) -> Vector2i:
	return way.places[way.count() - 1] + Vector2i(0, 3 + 6 * lock)


func burst() -> int:
	return _burst


## The one that is going to run over first, but he stays with one until it is nearly empty.
func goal(sim: MineSim, way: Journey) -> Vector2i:
	var locks: JourneyLocks = way as JourneyLocks
	var now: int = lock_at(sim, way)
	var best: int = 0
	for lock: int in LOCKS:
		var level: float = locks.levels[JourneyLocks.LOCKS + lock]
		if level > locks.levels[JourneyLocks.LOCKS + best]:
			best = lock
	if now >= 0 and locks.levels[JourneyLocks.LOCKS + now] > 0.4:
		var over: float = locks.levels[JourneyLocks.LOCKS + best]
		best = best if over > JourneyLocks.full(JourneyLocks.LOCKS) * NEAR_FULL else now
	return wheel_of(way, best) + Vector2i.RIGHT


func press(_sim: MineSim, _way: Journey) -> Vector2i:
	return Vector2i.LEFT


func progress(_way: Journey) -> Vector2i:
	return Vector2i(held / 60, HOLDS / 60)


func save() -> Dictionary:
	return {"held": held}


func restore(data: Dictionary) -> void:
	held = clampi(Loose.whole(data.get("held", 0)), 0, HOLDS)
