class_name CableHold
extends RefCounted
## A place in the middle of the cable that somebody holds. The rope is split there into the part
## that comes from the winch and the part that goes on to the miner, each of them is moved like any
## rope, and both are put together again: so what is hauled aside wraps around the rock as the
## end of the cable would. Static functions on a MineSim.

## Tiles of cable over the miner that a beast can take hold of.
const REACH: int = 14


## Index of the point that is held, -1 for none.
static func held(rope: CableRope) -> int:
	return maxi(rope.kinds.rfind(CableRope.HELD), rope.kinds.rfind(CableRope.GRIPPED))


## The cells over the miner where the cable hangs free: up to the last piton and no further.
static func free_cells(sim: MineSim) -> Array[Vector2i]:
	var free: Array[Vector2i] = []
	if sim.cable_cut:
		return free
	var stop: Vector2i = Vector2i(-1, -1)
	for at: int in range(sim.rope.points.size() - 1, 0, -1):
		if sim.rope.kinds[at] != CableRope.CORNER:
			stop = sim.rope.points[at] / CableRope.UNIT
			break
	var cells: Array[Vector2i] = sim.rope.cells()
	if stop == sim.cell:
		return free
	for at: int in range(cells.size() - 2, maxi(cells.size() - 2 - REACH, -1), -1):
		if cells[at] == stop or cells[at].y < 0:
			break
		free.append(cells[at])
	return free


## Takes hold of the cable in this cell. False when it does not hang free there.
static func hook(sim: MineSim, cell: Vector2i) -> bool:
	if sim.cable_cut or held(sim.rope) >= 0:
		return false
	var upper: CableRope = sim.rope.duplicate_rope()
	var lower: CableRope = CableRope.new(sim.world, sim.cell)
	for step: int in REACH:
		if upper.end_cell() == cell:
			_join(sim, upper, lower, CableRope.HELD)
			return true
		var gap: Vector2i = (cell - upper.end_cell()).abs()
		var next: CableRope = null
		if gap.x + gap.y == 1:
			next = upper.duplicate_rope()
			next.move_end(cell)
		else:
			next = MineCable.pulled(sim, upper)
		if next == null:
			return false
		upper = next
		lower.move_end(upper.end_cell())
	return false


## Hauls the place that is held one tile on. False when the cable is not long enough, or is gone.
static func haul(sim: MineSim, to: Vector2i) -> bool:
	var at: int = sim.rope.kinds.rfind(CableRope.HELD)
	if at < 1 or sim.cable_cut or sim.world.is_solid(to.x, to.y):
		return false
	var rope: CableRope = sim.rope
	var upper: CableRope = rope.duplicate_rope()
	upper.points.resize(at)
	upper.kinds.resize(at)
	upper.winds.resize(at)
	upper.end = rope.points[at]
	var lower: CableRope = CableRope.new(sim.world, rope.end_cell())
	for point: int in range(rope.points.size() - 1, at, -1):
		if rope.kinds[point] != CableRope.CORNER:
			return false
		lower.insert(rope.points[point], CableRope.CORNER, [])
		lower.winds[lower.winds.size() - 1] = -rope.winds[point]
	lower.end = rope.points[at]
	upper.move_end(to)
	lower.move_end(to)
	var used: float = upper.length() + lower.length() + sim.grip + sim.rigging.tied()
	if used > MineCable.limit(sim):
		return false
	_join(sim, upper, lower, CableRope.HELD)
	return true


## Sits down on a bend: from now on it stays, whatever happens to the rock. False for no bend.
static func sit(sim: MineSim, point: int) -> bool:
	if point < 1 or point >= sim.rope.points.size() or sim.rope.kinds[point] != CableRope.CORNER:
		return false
	var rope: CableRope = sim.rope.duplicate_rope()
	rope.kinds[point] = CableRope.GRIPPED
	sim.rope = rope
	return true


static func release(sim: MineSim) -> void:
	if sim.cable_cut or held(sim.rope) < 0:
		return
	var rope: CableRope = sim.rope.duplicate_rope()
	rope.let_go()
	sim.rope = rope


static func _join(sim: MineSim, upper: CableRope, lower: CableRope, kind: int) -> void:
	var rest: Array[Vector3i] = []
	for at: int in range(lower.points.size() - 1, 0, -1):
		rest.append(Vector3i(lower.points[at].x, lower.points[at].y, -lower.winds[at]))
	var place: Vector2i = upper.end
	upper.insert(place, kind, rest)
	upper.end = sim.rope.end
	sim.rope = upper
