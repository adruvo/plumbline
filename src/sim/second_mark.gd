class_name SecondMark
extends JourneySecond
## Drowned, the twins, and then: a ring of light wanders up and down the wall of the left tub. The
## water has to stay in it, and the two wheels are far apart.

const HOLDS: int = 60 * 24
const NEAR: float = 0.9
## Rows a second the ring wanders at first and at the end, and ticks it stands still at a stop.
const WANDERS: Vector2 = Vector2(0.55, 1.05)
const RESTS: int = 150
const LEAST: float = 2.0

## Rows of water the ring asks for, where it goes, and ticks he had the water in it.
var mark: float = 6.0
var aim: float = 6.0
var held: int = 0

var _rests: int = RESTS


func kind() -> int:
	return Kind.MARK


func begin(_sim: MineSim, way: Journey) -> void:
	mark = (way as JourneyLocks).levels[1]
	aim = mark


func off(way: Journey) -> float:
	return mark - (way as JourneyLocks).levels[1]


func update(sim: MineSim, way: Journey) -> bool:
	var most: float = JourneyLocks.full(1) - LEAST
	if is_equal_approx(mark, aim):
		_rests -= 1
		if _rests <= 0:
			_rests = RESTS
			for round: int in 9:
				aim = sim.rng.range_float(LEAST, most)
				if absf(aim - mark) > 2.5:
					break
			_tell(sim, Vector2i(way.places[number].x + 1, sim.cell.y), Journey.Second.TURNS)
	var speed: float = lerpf(WANDERS.x, WANDERS.y, float(held) / float(HOLDS))
	mark = move_toward(mark, aim, speed * SECOND)
	if absf(off(way)) <= NEAR:
		held += 1
		if held % 240 == 0:
			_tell(sim, sim.cell, Journey.Second.HIT, held / 240)
	return held >= Journey.eased(sim, HOLDS)


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	var lead: float = off(way) + clampf(aim - mark, -0.5, 0.5)
	return way.places[number] + Vector2i(2 if lead > 0.0 else 14, 3)


func press(_sim: MineSim, way: Journey) -> Vector2i:
	var lead: float = off(way) + clampf(aim - mark, -0.5, 0.5)
	if absf(lead) < 0.25:
		return Vector2i.ZERO
	return Vector2i.LEFT if lead > 0.0 else Vector2i.RIGHT


func progress(_way: Journey) -> Vector2i:
	return Vector2i(held / 60, HOLDS / 60)


func save() -> Dictionary:
	return {"mark": mark, "aim": aim, "held": held}


func restore(data: Dictionary) -> void:
	var most: float = JourneyLocks.full(1)
	mark = clampf(Loose.number(data.get("mark", 6.0)), 0.0, most)
	aim = clampf(Loose.number(data.get("aim", 6.0)), 0.0, most)
	held = clampi(Loose.whole(data.get("held", 0)), 0, HOLDS)
