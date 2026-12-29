class_name HeartTowing
extends HeartFloating
## The heart of a drowned mine since 0.30.0: the chamber floods, the heart swims up ahead of him and
## takes him along. He holds it back, above all when it is about to tug. See JourneyLocks.

## Ticks from one tug to the next, and those it can be seen coming.
const EVERY: int = 330
const WARNS: int = 80
## Strain of a tug that nobody held, with an empty bag, and what holding takes off in a second.
const TUG: float = 0.42
const HOLD: float = 0.5

var snags: HeartSnags = HeartSnags.new()

var _clock: int = 0
var _holds: bool = false


## Ticks until it tugs.
func left() -> int:
	return int(float(EVERY) * snags.share()) - _clock


func is_tugging() -> bool:
	return left() <= WARNS


## holds: he presses down. Returns true when he stands still for it.
func tow(sim: MineSim, holds: bool) -> bool:
	_holds = holds
	if holds:
		MineHeart.jerk(sim, -HOLD / float(Loadout.TICKS_PER_SECOND))
	return holds or snags.is_held


func tick(sim: MineSim) -> void:
	super(sim)
	snags.tick(sim)
	_clock += 1
	if left() == WARNS:
		Journey.tell(sim, sim.cell, Journey.Sign.TUG, 1)
	if left() > 0:
		return
	_clock = 0
	Journey.tell(sim, sim.cell, Journey.Sign.TUG)
	snags.pulled(sim, _holds)
	if not _holds:
		MineHeart.jerk(sim, looms(sim))


func looms(sim: MineSim) -> float:
	return TUG * (1.0 - 0.5 * ballast(sim))


func save() -> Array:
	var all: Array = super()
	all.append(_clock)
	all.append(snags.save())
	return all


func restore(saved: Array) -> void:
	super(saved.slice(0, 2))
	_clock = clampi(Loose.whole(saved[2]) if saved.size() > 2 else 0, 0, EVERY - 1)
	if saved.size() > 3:
		snags.restore(Loose.list(saved[3]))
