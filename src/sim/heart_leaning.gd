class_name HeartLeaning
extends HeartRule
## The heart of an iron mine since 0.30.0: it has a pole of its own, and every few seconds one wall
## of the shaft draws it. A ring shows which one: he leans to the other side until it lets go. See
## JourneyPoles.

const EVERY: int = 260
const WARNS: int = 75
const DRAG: float = 0.46
## How long before the pull he has to lean, at least.
const LEANS: int = 14
const PULLS: float = 0.05

## -1 when the left wall draws next, 1 for the right one, and ticks since the last pull.
var side: int = 1
var clock: int = 0

var snags: HeartSnags = HeartSnags.new()

var _leaned: int = 0


## Ticks from one pull to the next.
func every() -> int:
	return int(float(EVERY) * snags.share())


func is_drawn() -> bool:
	return clock >= every() - WARNS


## He presses to a side. True when he stands for it.
func lean(way: int) -> bool:
	_leaned = _leaned + 1 if way == -side and is_drawn() else 0
	return way != 0 or snags.is_held


func tick(sim: MineSim) -> void:
	snags.tick(sim)
	clock += 1
	if clock == every() - WARNS:
		side = -1 if sim.rng.chance(0.5) else 1
		Journey.tell(sim, sim.cell, Journey.Sign.TUG, 2 + side)
	if clock < every():
		return
	clock = 0
	Journey.tell(sim, sim.cell + Vector2i(side, 0), Journey.Sign.TUG, 4 if _leaned >= LEANS else 0)
	if _leaned < LEANS:
		MineHeart.jerk(sim, DRAG)
	snags.pulled(sim, _leaned >= LEANS)
	_leaned = 0


func pull(_sim: MineSim) -> float:
	return PULLS


func rest(_sim: MineSim) -> float:
	return REST


func looms(_sim: MineSim) -> float:
	return DRAG


func beat(_sim: MineSim) -> void:
	pass


func save() -> Array:
	return [side, clock, snags.save()]


func restore(saved: Array) -> void:
	if saved.size() == 3:
		side = -1 if Loose.whole(saved[0]) < 0 else 1
		clock = clampi(Loose.whole(saved[1]), 0, EVERY - 1)
		snags.restore(Loose.list(saved[2]))
