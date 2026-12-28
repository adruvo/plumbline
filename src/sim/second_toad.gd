class_name SecondToad
extends JourneySecond
## Faulted, first scales, and then: a fat toad wants what is in the pans, and it is as heavy as he
## is. It crouches, and then it leaps into a pan. He has to be in the other one when it lands, or
## the beam throws them both.

const MANY: int = 14
const CROUCHES: int = 176
const FASTER: int = 3
const SITS: int = 20
const LOSES: int = 2
## How often it only stretches and stays where it is.
const FEINT: float = 0.28

## The pan it sits in, the one it leaps into next, ticks since it landed, and leaps he met.
var side: int = -1
var wants: int = 1
var clock: int = 0
var met: int = 0


func kind() -> int:
	return Kind.TOAD


func begin(sim: MineSim, _way: Journey) -> void:
	_choose(sim)


func _choose(sim: MineSim) -> void:
	clock = 0
	wants = side if sim.rng.chance(FEINT) else -side


func leaps_after() -> int:
	return SITS + CROUCHES - FASTER * met


## Which pan it looks at can be seen.
func is_crouching() -> bool:
	return clock >= SITS


func at_cell(way: Journey, pan: int) -> Vector2i:
	return Vector2i(Journey.SHAFT + pan * 6, way.area(number).end.y - 2)


func update(sim: MineSim, way: Journey) -> bool:
	clock += 1
	if clock == SITS:
		_tell(sim, at_cell(way, side), Journey.Second.WARNS)
	if clock < leaps_after():
		return false
	side = wants
	if (way as JourneyScales).pan_at(number, sim.cell) == -side:
		met += 1
		_tell(sim, at_cell(way, side), Journey.Second.HIT, met)
	else:
		met = maxi(met - LOSES, 0)
		_tell(sim, sim.cell, Journey.Second.FAILS)
	_choose(sim)
	return met >= Journey.eased(sim, MANY)


## He waits in the middle until he sees where it looks.
func goal(_sim: MineSim, way: Journey) -> Vector2i:
	if not is_crouching():
		return Vector2i(-1, -1) if clock < 2 else at_cell(way, -side)
	return at_cell(way, -wants)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(met, MANY)


func save() -> Dictionary:
	return {"side": side, "met": met}


func restore(data: Dictionary) -> void:
	side = -1 if Loose.whole(data.get("side", -1)) < 0 else 1
	wants = -side
	met = clampi(Loose.whole(data.get("met", 0)), 0, MANY)
