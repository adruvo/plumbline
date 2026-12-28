class_name SecondDrip
extends JourneySecond
## Faulted, the stones, and then: water drips into the left pan and does not stop. Three sacks of
## different weight hang over him. He has to lay the right one into the other pan in time, and
## neither pan may get too far ahead.

const FULL: float = 56.0
## Weight a second that drips in at first and at the end, and in a gush.
const DRIPS: Vector2 = Vector2(0.8, 1.5)
const GUSH: float = 2.1
const GUSH_EVERY: int = 480
const GUSH_TICKS: int = 110
const APART: float = 9.0
const BACK: float = 14.0
## The sacks over him, as cells from the corner of the place, and what each of them weighs.
const RACKS: Array[Vector2i] = [Vector2i(5, 2), Vector2i(8, 2), Vector2i(11, 2)]
const WEIGHTS: PackedInt32Array = [2, 4, 7]
const TAKES: int = 10

var water: float = 0.0
var sacks: int = 0
## The sack in his hands, -1 for none.
var held: int = -1
var clock: int = 0

var _still: int = 0


func kind() -> int:
	return Kind.DRIP


func begin(_sim: MineSim, way: Journey) -> void:
	_show(way)


func _show(way: Journey) -> void:
	(way as JourneyScales).show_pans(number, Vector2i(roundi(water), sacks))


func is_gushing() -> bool:
	return clock % GUSH_EVERY > GUSH_EVERY - GUSH_TICKS


func full(sim: MineSim) -> float:
	return float(Journey.eased(sim, int(FULL)))


func update(sim: MineSim, way: Journey) -> bool:
	clock += 1
	var speed: float = lerpf(DRIPS.x, DRIPS.y, water / FULL)
	if clock % GUSH_EVERY == GUSH_EVERY - GUSH_TICKS:
		_tell(sim, _pan(way, -1), Journey.Second.WARNS)
	water += (GUSH if is_gushing() else speed) * SECOND
	if clock % 30 == 0:
		_tell(sim, _pan(way, -1), Journey.Second.RUNS)
	_carry(sim, way)
	if absf(water - float(sacks)) > APART:
		water = maxf(water - BACK, 0.0)
		sacks = roundi(water)
		_tell(sim, sim.cell, Journey.Second.FAILS)
	_show(way)
	return water >= full(sim)


func _carry(sim: MineSim, way: Journey) -> void:
	var stands: bool = sim.move_left == 0 and way.wish == Vector2i.ZERO and not sim.reeling
	_still = _still + 1 if stands else 0
	if _still < TAKES:
		return
	var rack: int = RACKS.find(sim.cell - way.places[number])
	if rack >= 0 and rack != held:
		held = rack
		_tell(sim, sim.cell, Journey.Second.TAKES)
	elif held >= 0 and (way as JourneyScales).pan_at(number, sim.cell) == 1:
		sacks += WEIGHTS[held]
		held = -1
		_tell(sim, sim.cell, Journey.Second.LAYS)


func _pan(way: Journey, side: int) -> Vector2i:
	return Vector2i(Journey.SHAFT + side * 6, way.area(number).end.y - 2)


## The sack that fits best to what will have dripped in when he is back at the pan.
func goal(_sim: MineSim, way: Journey) -> Vector2i:
	var missing: float = water - float(sacks) + 2.0
	if held >= 0:
		if missing + 3.0 < float(WEIGHTS[held]):
			return Vector2i(Journey.SHAFT + 4, way.places[number].y + 4)
		return _pan(way, 1)
	var best: int = 0
	for rack: int in WEIGHTS.size():
		if absf(missing - WEIGHTS[rack]) < absf(missing - WEIGHTS[best]):
			best = rack
	return way.places[number] + RACKS[best]


func progress(_way: Journey) -> Vector2i:
	return Vector2i(mini(roundi(water), int(FULL)), int(FULL))


func save() -> Dictionary:
	return {"water": water, "sacks": sacks, "clock": clock}


func restore(data: Dictionary) -> void:
	water = clampf(Loose.number(data.get("water", 0.0)), 0.0, FULL)
	sacks = clampi(Loose.whole(data.get("sacks", 0)), 0, 99)
	clock = maxi(Loose.whole(data.get("clock", 0)), 0)
