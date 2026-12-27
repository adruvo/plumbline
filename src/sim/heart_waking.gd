class_name HeartWaking
extends HeartRule
## The heart of a burning mine wakes the lava under it. It climbs after him for as long as the heart
## hangs on the cable; a stick that goes off under him holds it for a while.

var _row: float = -1.0
var _held: int = 0


func tick(sim: MineSim) -> void:
	if _row < 0.0:
		_row = float(sim.heart_home.y) + HeartTable.LAVA_UNDER
	if _held > 0:
		_held -= 1
	else:
		_row -= 1.0 / float(HeartTable.LAVA_TICKS)
	if _row <= float(sim.cell.y) + 1.0:
		_row = float(sim.cell.y) + 1.0
		MineHeart.jerk(sim, HeartTable.LAVA_STRAIN / float(Loadout.TICKS_PER_SECOND))


func blast(sim: MineSim, at: Vector2i) -> void:
	if at.y >= sim.cell.y:
		_held = HeartTable.LAVA_HOLD
		sim.count("lava_held")


func lava_row() -> float:
	return _row


func save() -> Array:
	return [_row, _held]


func restore(saved: Array) -> void:
	if saved.size() == 2:
		_row = Loose.number(saved[0])
		_held = Loose.whole(saved[1])
