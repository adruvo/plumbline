class_name SecondBellows
extends JourneySecond
## Burning, the cold way: the lava froze because the fire is too low. His lever works the bellows
## now: stroke by stroke he keeps the fire at the mark, and the mark moves.

const MANY: int = 26 * Loadout.TICKS_PER_SECOND
const STROKE: float = 0.115
const FALLS: float = 0.0036
const WIDE: float = 0.12
## Where the mark stands, one after the other, and good ticks until it moves.
const MARKS: PackedFloat32Array = [0.5, 0.78, 0.36, 0.64, 0.86, 0.45]
const STAYS: int = 270
const LOSES: int = 3

var fire: float = 0.2
var good: int = 0

var _was_good: bool = false


func kind() -> int:
	return Kind.BELLOWS


func mark() -> float:
	return MARKS[(good / STAYS) % MARKS.size()]


func is_good() -> bool:
	return absf(fire - mark()) <= WIDE


func update(sim: MineSim, way: Journey) -> bool:
	fire = maxf(fire - FALLS, 0.0)
	if is_good():
		good += 1
		if good % 60 == 0:
			_tell(sim, way.marked(number, "s")[0], Journey.Second.HIT, good / 60)
		if good % STAYS == 0:
			_tell(sim, way.marked(number, "s")[0], Journey.Second.RUNS)
	elif sim.ticks % LOSES == 0 and good % STAYS > 0:
		good -= 1
	if _was_good and fire > mark() + WIDE:
		_tell(sim, way.marked(number, "s")[0], Journey.Second.FAILS)
	_was_good = is_good()
	return good >= Journey.eased(sim, MANY)


func leads(sim: MineSim, way: Journey, _reel: bool) -> bool:
	var pull: int = (way as JourneyForge).pulls(sim, number)
	if pull == 2:
		fire = minf(fire + STROKE, 1.0)
		_tell(sim, sim.cell, Journey.Second.SHOOTS)
	return pull > 0


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return (way as JourneyForge).stand(number)


func press(_sim: MineSim, way: Journey) -> Vector2i:
	var forge: JourneyForge = way as JourneyForge
	var enough: bool = fire > mark() - WIDE * 0.4
	return Vector2i.ZERO if enough or forge.is_held() else forge.lever_way(number)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(good / Loadout.TICKS_PER_SECOND, MANY / Loadout.TICKS_PER_SECOND)


func next() -> int:
	return Kind.EBB


func save() -> Dictionary:
	return {"fire": snappedf(fire, 0.001), "good": good}


func restore(data: Dictionary) -> void:
	fire = clampf(Loose.number(data.get("fire", 0.2)), 0.0, 1.0)
	good = clampi(Loose.whole(data.get("good", 0)), 0, MANY)
