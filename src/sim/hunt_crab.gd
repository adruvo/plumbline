class_name HuntCrab
extends HunterHabit
## The crab needs a bend: it sits down on it, and the cable stays bent there whatever becomes of
## the rock. The winch crawls. But it also carries all that hangs under it, so the bends over it do
## not count. A cable that hangs straight gives it nothing to hold on to.

const SLOW: float = 1.5
const SIGHT: float = 6.0
const UNSEEN: float = 100.0

## The warden has sewn it in: it stays and carries, but slows nobody any more.
var sewn: bool = false


## The bend it goes for, as a cell the cable runs through: the nearest to it of those that he sees,
## and only when there is none one farther up.
func goal(sim: MineSim, me: MineHunter) -> Vector2i:
	var point: int = _bend(sim, me.at)
	return _beside(sim, point) if point > 0 else MineHunter.NOWHERE


static func _bend(sim: MineSim, near: Vector2i) -> int:
	var best: int = -1
	if sim.cable_cut:
		return best
	var far: float = INF
	for at: int in range(1, sim.rope.points.size()):
		if sim.rope.kinds[at] != CableRope.CORNER or sim.rope.points[at].y < CableRope.UNIT:
			continue
		var spot: Vector2 = Vector2(sim.rope.points[at]) / CableRope.UNIT
		var away: float = spot.distance_to(Vector2(near))
		if spot.distance_to(Vector2(sim.cell)) > SIGHT:
			away += UNSEEN
		if away < far:
			far = away
			best = at
	return best


static func _beside(sim: MineSim, point: int) -> Vector2i:
	return sim.rope.open_cell(Vector2(sim.rope.points[point]))


func seize(sim: MineSim, me: MineHunter) -> bool:
	var point: int = _bend(sim, me.at)
	if point < 1:
		return false
	var cell: Vector2i = _beside(sim, point)
	if cell.x < 0 or not CableHold.sit(sim, point):
		return false
	me.from = me.at
	me.at = cell
	return true


func hold(sim: MineSim, me: MineHunter) -> void:
	if CableHold.held(sim.rope) < 0:
		me.end(sim, "cut")


func let_go(sim: MineSim, _me: MineHunter) -> void:
	CableHold.release(sim)


func slows() -> float:
	return 1.0 if sewn else SLOW
