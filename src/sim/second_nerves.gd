class_name SecondNerves
extends JourneySecond
## Living, the choir, and then: a spark runs down every nerve to its drum. He strikes the drum when
## the spark is there, and the next one is already on its way.

const MANY: int = 34
const RUNS: int = 120
const NEAR: int = 15
const FIRST: int = 58
const LEAST: int = 36

## Side and ticks of every spark that is under way.
var sparks: Array[Vector2i] = []
var clock: int = 0
var good: int = 0


func kind() -> int:
	return Kind.NERVES


func every() -> int:
	return maxi(FIRST - good, LEAST)


func update(sim: MineSim, way: Journey) -> bool:
	var ear: JourneyEar = way as JourneyEar
	var struck: int = ear.strike()
	if sim.cell != ear.stand(number):
		sparks.clear()
		return false
	clock += 1
	if clock >= every():
		clock = 0
		sparks.append(Vector2i(sim.rng.range_int(0, 2), 0))
	var still: Array[Vector2i] = []
	for spark: Vector2i in sparks:
		var next: Vector2i = spark + Vector2i(0, 1)
		if next.x == struck and absi(next.y - RUNS) <= NEAR:
			struck = -2
			good += 1
			_tell(sim, ear.drum(number, next.x), Journey.Second.HIT, good)
		elif next.y > RUNS + NEAR:
			good = maxi(good - 1, 0)
			_tell(sim, ear.drum(number, next.x), Journey.Second.MISSES)
		else:
			still.append(next)
	sparks = still
	if struck >= 0:
		good = maxi(good - 1, 0)
		_tell(sim, ear.drum(number, struck), Journey.Second.FAILS)
	return good >= Journey.eased(sim, MANY)


func leads(sim: MineSim, way: Journey, _reel: bool) -> bool:
	return (way as JourneyEar).hits(sim, number)


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return (way as JourneyEar).stand(number)


func press(_sim: MineSim, way: Journey) -> Vector2i:
	if (way as JourneyEar).is_held():
		return Vector2i.ZERO
	for spark: Vector2i in sparks:
		if spark.y >= RUNS - 3:
			return JourneyEar.way_to(spark.x)
	return Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(good, MANY)


func save() -> Dictionary:
	return {"good": good}


func restore(data: Dictionary) -> void:
	good = clampi(Loose.whole(data.get("good", 0)), 0, MANY)
