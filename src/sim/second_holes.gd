class_name SecondHoles
extends JourneySecond
## Faulted, second scales: now both pans are full of sand and both have a hole. Whoever stands on a
## pan stops it. He lets both run empty and keeps them level on the way.

const FULL: float = 60.0
## Sand a second out of the slow and out of the fast hole, and ticks until they change.
const SLOW: float = 1.1
const FAST: float = 2.6
const CHANGES: int = 300
const APART: float = 9.0
## What both are filled up to when it tipped over.
const AGAIN: float = 24.0

var left: float = FULL
var right: float = FULL
var fast: int = -1

var _clock: int = 0


func kind() -> int:
	return Kind.HOLES


func begin(sim: MineSim, way: Journey) -> void:
	left = float(Journey.eased(sim, int(FULL)))
	right = left
	(way as JourneyScales).show_pans(number, Vector2i(roundi(left), roundi(right)))


func update(sim: MineSim, way: Journey) -> bool:
	var scales: JourneyScales = way as JourneyScales
	_clock += 1
	if _clock >= CHANGES:
		_clock = 0
		fast = -fast
		_tell(sim, Vector2i(Journey.SHAFT + fast * 6, sim.cell.y), Journey.Second.TURNS)
	var stands: int = scales.pan_at(number, sim.cell)
	if stands != -1:
		left = maxf(left - (FAST if fast < 0 else SLOW) * SECOND, 0.0)
	if stands != 1:
		right = maxf(right - (FAST if fast > 0 else SLOW) * SECOND, 0.0)
	scales.show_pans(number, Vector2i(roundi(left), roundi(right)))
	if sim.ticks % 20 == 0 and left + right > 0.0:
		var side: int = 6 if stands == -1 else (-6 if stands == 1 else fast * 6)
		_tell(sim, Vector2i(Journey.SHAFT + side, way.area(number).end.y - 2), Journey.Second.RUNS)
	if absf(left - right) > APART:
		var more: float = minf(maxf(left, right) + AGAIN, FULL)
		left = more
		right = more
		_tell(sim, sim.cell, Journey.Second.FAILS)
	return left <= 0.0 and right <= 0.0


## The hole of the lighter pan is the one to stop.
func goal(_sim: MineSim, way: Journey) -> Vector2i:
	var row: int = way.area(number).end.y - 2
	return Vector2i(Journey.SHAFT + (6 if left > right else -6), row)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(roundi(FULL - maxf(left, right)), roundi(FULL))


func next() -> int:
	return Kind.LEVER


func save() -> Dictionary:
	return {"left": left, "right": right, "fast": fast}


func restore(data: Dictionary) -> void:
	left = clampf(Loose.number(data.get("left", FULL)), 0.0, FULL)
	right = clampf(Loose.number(data.get("right", FULL)), 0.0, FULL)
	fast = 1 if Loose.whole(data.get("fast", -1)) > 0 else -1
