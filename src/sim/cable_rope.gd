class_name CableRope
extends RefCounted
## The cable as a taut rope from the winch to the miner. It bends only at tile corners
## it is wrapped around (and at pitons), exactly like a real rope pulled tight.
##
## Integer math on a grid of 4 units per tile: tile corners are at multiples of 4, cell
## centers at 4n + 2. The miner end moves one cell at a time; the segment between the last
## pivot and the miner sweeps a triangle, corners inside it become new pivots, and a pivot
## is dropped again when the rope straightens past it.

const UNIT: int = 4
const ANCHOR: int = 0
const CORNER: int = 1
const PITON: int = 2
## A beast has hauled the rope to this place, or sits on this bend, see CableHold.
const HELD: int = 3
const GRIPPED: int = 4
const QUADRANTS: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)
]

var world: MineWorld
var points: Array[Vector2i] = []
var kinds: PackedInt32Array = PackedInt32Array()
var winds: PackedInt32Array = PackedInt32Array()
var end: Vector2i = Vector2i.ZERO

## The last answer of cells(): several rules of a tick ask for the same rope.
var _cells: Array[Vector2i] = []
var _cells_of: Array[Vector2i] = []
var _cells_end: Vector2i = Vector2i(-1, -1)
var _cells_rock: int = -1


func _init(mine: MineWorld, anchor_cell: Vector2i = Vector2i.ZERO) -> void:
	world = mine
	reset(anchor_cell)


static func center(cell: Vector2i) -> Vector2i:
	return cell * UNIT + Vector2i(2, 2)


static func cross(a: Vector2i, b: Vector2i) -> int:
	return a.x * b.y - a.y * b.x


static func dot(a: Vector2i, b: Vector2i) -> int:
	return a.x * b.x + a.y * b.y


## A fresh cable: anchored at the cell and with the miner in the same cell.
func reset(anchor_cell: Vector2i) -> void:
	points.clear()
	kinds.clear()
	winds.clear()
	_push(center(anchor_cell), ANCHOR, 0)
	end = center(anchor_cell)


func duplicate_rope() -> CableRope:
	var copy: CableRope = CableRope.new(world)
	copy.points = points.duplicate()
	copy.kinds = kinds.duplicate()
	copy.winds = winds.duplicate()
	copy.end = end
	return copy


## Moves the miner end to an adjacent cell and rewraps.
func move_end(cell: Vector2i) -> void:
	var target: Vector2i = center(cell)
	if target == end:
		return
	_sweep(end, target)
	end = target


## Rope length in tiles.
func length() -> float:
	var total: float = 0.0
	for at: int in points.size():
		var next: Vector2i = points[at + 1] if at + 1 < points.size() else end
		total += Vector2(next - points[at]).length()
	return total / float(UNIT)


## Length the rope would have with the miner in the given adjacent cell.
func length_if_moved(cell: Vector2i) -> float:
	var copy: CableRope = duplicate_rope()
	copy.move_end(cell)
	return copy.length()


## Corners between the miner and the nearest piton (or the winch). These slow the reel.
## What a beast hauled aside counts as a bend, one that sits on a bend carries what hangs under it.
func corner_count() -> int:
	var count: int = 0
	for at: int in range(points.size() - 1, 0, -1):
		if kinds[at] == PITON or kinds[at] == GRIPPED:
			break
		count += 1
	return count


## Index of the corner nearest to the miner, -1 when the rope runs straight.
func last_corner() -> int:
	return kinds.rfind(CORNER)


func total_corners() -> int:
	return kinds.count(CORNER)


func piton_count() -> int:
	return kinds.count(PITON)


## Hammers a piton in at the miner's cell. False when one is already there.
func place_piton() -> bool:
	if points[points.size() - 1] == end:
		return false
	_push(end, PITON, 0)
	return true


## Takes the piton back when the miner stands on it and nothing is wrapped after it.
func take_piton_at_end() -> bool:
	var last: int = points.size() - 1
	if kinds[last] != PITON or points[last] != end:
		return false
	_pop()
	return true


## The piton nearest to the miner tears out and the rope pulls tight without it. False when
## there is none.
func tear_piton() -> bool:
	var at: int = kinds.rfind(PITON)
	if at < 0:
		return false
	_remove_pivot(at)
	relax()
	return true


## Whatever held the rope lets go of it: it pulls tight again.
func let_go() -> void:
	for at: int in range(points.size() - 1, 0, -1):
		if at >= points.size():
			continue
		if kinds[at] == HELD:
			_remove_pivot(at)
		elif kinds[at] == GRIPPED:
			kinds[at] = CORNER
	relax()


## A pivot in the middle of the rope, for what holds it there, see CableHold.
func insert(point: Vector2i, kind: int, rest: Array[Vector3i]) -> void:
	_push(point, kind, 0)
	for pivot: Vector3i in rest:
		_push(Vector2i(pivot.x, pivot.y), CORNER, pivot.z)


## True when the rope passes through the inside of the cell.
func crosses_cell(cell: Vector2i) -> bool:
	var low: Vector2 = Vector2(cell * UNIT)
	var high: Vector2 = low + Vector2(UNIT, UNIT)
	for at: int in points.size():
		var next: Vector2i = points[at + 1] if at + 1 < points.size() else end
		if _segment_enters(Vector2(points[at]), Vector2(next), low, high):
			return true
	return false


## The rock a corner pivot is wrapped around, or (-1, -1) when the point is no corner.
func corner_tile(at: int) -> Vector2i:
	if at <= 0 or at >= points.size() or kinds[at] != CORNER:
		return Vector2i(-1, -1)
	var next: Vector2i = points[at + 1] if at + 1 < points.size() else end
	var d_in: Vector2i = points[at] - points[at - 1]
	var d_out: Vector2i = next - points[at]
	for quadrant: Vector2i in QUADRANTS:
		if not _quadrant_solid(points[at], quadrant):
			continue
		if winds[at] * cross(d_in, quadrant) > 0 and winds[at] * cross(d_out, quadrant) > 0:
			return Vector2i(
				points[at].x / UNIT + (-1 if quadrant.x < 0 else 0),
				points[at].y / UNIT + (-1 if quadrant.y < 0 else 0)
			)
	return Vector2i(-1, -1)


## The cells the rope runs through, winch first, sampled twice per tile. For reading only:
## the next call gets the same list while neither the rope nor the rock has changed.
func cells() -> Array[Vector2i]:
	if _cells_rock != world.changes or _cells_end != end or _cells_of != points:
		_cells = _sample_cells()
		_cells_of = points.duplicate()
		_cells_end = end
		_cells_rock = world.changes
	return _cells


func _sample_cells() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for at: int in points.size():
		var next: Vector2i = points[at + 1] if at + 1 < points.size() else end
		var steps: int = maxi(ceili(Vector2(next - points[at]).length() / 2.0), 1)
		for step: int in steps + 1:
			var point: Vector2 = Vector2(points[at]).lerp(Vector2(next), float(step) / float(steps))
			var cell: Vector2i = open_cell(point)
			if cell.x >= 0 and (found.is_empty() or found[-1] != cell):
				found.append(cell)
	return found


## The open cell a point of the rope is in. A taut rope lies along the faces of the rock, on
## the line between two tiles: then it is the open one of them, whichever side that is.
## (-1, -1) when there is none.
func open_cell(point: Vector2) -> Vector2i:
	var cell: Vector2i = Vector2i((point / float(UNIT)).floor())
	if not world.is_solid(cell.x, cell.y):
		return cell
	if fposmod(point.x, float(UNIT)) == 0.0 and not world.is_solid(cell.x - 1, cell.y):
		return cell + Vector2i.LEFT
	if fposmod(point.y, float(UNIT)) == 0.0 and not world.is_solid(cell.x, cell.y - 1):
		return cell + Vector2i.UP
	return Vector2i(-1, -1)


## The cell the miner end is in.
func end_cell() -> Vector2i:
	return Vector2i((Vector2(end) / float(UNIT)).floor())


## Call after a tile was removed: drops pivots that lost their corner and pulls the
## rope tight again.
func relax() -> void:
	var guard: int = 0
	var changed: bool = true
	while changed and guard < 200:
		changed = false
		guard += 1
		for at: int in range(1, points.size()):
			if kinds[at] != CORNER:
				continue
			var next: Vector2i = points[at + 1] if at + 1 < points.size() else end
			if not _corner_holds(points[at - 1], points[at], next, winds[at]):
				_remove_pivot(at)
				changed = true
				break


## The rope as points in tile units (cell centers are at n + 0.5), winch first.
func polyline() -> PackedVector2Array:
	var line: PackedVector2Array = PackedVector2Array()
	for point: Vector2i in points:
		line.append(Vector2(point) / float(UNIT))
	line.append(Vector2(end) / float(UNIT))
	return line


func to_array() -> Array:
	var data: Array = []
	for at: int in points.size():
		data.append([points[at].x, points[at].y, kinds[at], winds[at]])
	data.append([end.x, end.y, -1, 0])
	return data


func from_array(data: Array) -> bool:
	if data.size() < 2:
		return false
	points.clear()
	kinds.clear()
	winds.clear()
	for at: int in data.size():
		var raw: Variant = data[at]
		if not raw is Array:
			return false
		var row: Array = raw
		if row.size() < 4:
			return false
		var point: Vector2i = Vector2i(Loose.whole(row[0]), Loose.whole(row[1]))
		if at == data.size() - 1:
			end = point
		else:
			_push(point, Loose.whole(row[2]), Loose.whole(row[3]))
	return true


func _push(point: Vector2i, kind: int, wind: int) -> void:
	points.append(point)
	kinds.append(kind)
	winds.append(wind)


func _pop() -> void:
	var last: int = points.size() - 1
	points.remove_at(last)
	kinds.remove_at(last)
	winds.remove_at(last)


## Removes pivot at and tightens: the part before it is swept from the removed pivot to
## the next point, then the rest of the rope is attached again.
func _remove_pivot(at: int) -> void:
	var removed: Vector2i = points[at]
	var tail_points: Array[Vector2i] = points.slice(at + 1)
	var tail_kinds: PackedInt32Array = kinds.slice(at + 1)
	var tail_winds: PackedInt32Array = winds.slice(at + 1)
	points.resize(at)
	kinds.resize(at)
	winds.resize(at)
	var target: Vector2i = tail_points[0] if not tail_points.is_empty() else end
	_sweep(removed, target)
	for index: int in tail_points.size():
		_push(tail_points[index], tail_kinds[index], tail_winds[index])


## A corner pivot holds while the rope still bends its way around a solid tile there.
func _corner_holds(before: Vector2i, corner: Vector2i, after: Vector2i, wind: int) -> bool:
	var d_in: Vector2i = corner - before
	var d_out: Vector2i = after - corner
	if wind * cross(d_in, d_out) < 0:
		return false
	for quadrant: Vector2i in QUADRANTS:
		if not _quadrant_solid(corner, quadrant):
			continue
		if wind * cross(d_in, quadrant) > 0 and wind * cross(d_out, quadrant) > 0:
			return true
	return false


func _quadrant_solid(corner: Vector2i, quadrant: Vector2i) -> bool:
	var tile_x: int = corner.x / UNIT + (-1 if quadrant.x < 0 else 0)
	var tile_y: int = corner.y / UNIT + (-1 if quadrant.y < 0 else 0)
	return world.is_solid(tile_x, tile_y)


## The end of the rope moves in a straight line from m0 to m1. Wraps and unwraps the
## pivots at the end of the list until the last segment is straight and free.
func _sweep(m0: Vector2i, m1: Vector2i) -> void:
	var from: Vector2i = m0 - points[points.size() - 1]
	for guard: int in 96:
		var last: int = points.size() - 1
		var pivot: Vector2i = points[last]
		var to: Vector2i = m1 - pivot
		var spin: int = signi(cross(from, to))
		if spin == 0:
			return
		var limit: Vector2i = to
		var unwrap: bool = false
		var straight: Vector2i = Vector2i.ZERO
		if kinds[last] == CORNER:
			straight = pivot - points[last - 1]
			if winds[last] * cross(straight, to) < 0:
				unwrap = true
				if spin * cross(from, straight) >= 0 and spin * cross(straight, to) > 0:
					limit = straight
		var restricted: bool = unwrap and limit == straight
		var found: Vector2i = _first_corner(pivot, from, limit, spin, m0, m1, restricted)
		if found != pivot:
			_push(found, CORNER, spin)
			from = found - pivot
		elif unwrap:
			_pop()
			from = straight
		else:
			return


## First tile corner the last rope segment hits while it turns from direction from to
## direction limit around the pivot. Returns the pivot itself when nothing is in the way.
func _first_corner(
	pivot: Vector2i,
	from: Vector2i,
	limit: Vector2i,
	spin: int,
	m0: Vector2i,
	m1: Vector2i,
	restricted: bool
) -> Vector2i:
	var best: Vector2i = pivot
	var edge: Vector2i = m1 - m0
	var pivot_side: int = signi(cross(edge, pivot - m0))
	if pivot_side == 0:
		return best
	var low_x: int = floori(float(mini(pivot.x, mini(m0.x, m1.x))) / float(UNIT))
	var high_x: int = ceili(float(maxi(pivot.x, maxi(m0.x, m1.x))) / float(UNIT))
	var low_y: int = floori(float(mini(pivot.y, mini(m0.y, m1.y))) / float(UNIT))
	var high_y: int = ceili(float(maxi(pivot.y, maxi(m0.y, m1.y))) / float(UNIT))
	for grid_y: int in range(low_y, high_y + 1):
		for grid_x: int in range(low_x, high_x + 1):
			var corner: Vector2i = Vector2i(grid_x, grid_y) * UNIT
			if corner == pivot:
				continue
			var offset: Vector2i = corner - pivot
			var after_from: int = spin * cross(from, offset)
			var before_limit: int = spin * cross(offset, limit)
			if after_from < 0 or before_limit < 0 or (restricted and before_limit == 0):
				continue
			var side: int = cross(edge, corner - m0) * pivot_side
			if side < 0:
				continue
			if side == 0 and dot(corner - m0, corner - m1) > 0:
				continue
			var inward: Vector2i = edge * pivot_side
			if not _blocks(corner, from, limit, spin, inward, after_from, before_limit, side):
				continue
			if best == pivot:
				best = corner
				continue
			var order: int = spin * cross(corner - pivot, best - pivot)
			var farther: bool = offset.length_squared() > (best - pivot).length_squared()
			if order > 0 or (order == 0 and farther):
				best = corner
	return best


## True when a solid tile has an outer corner here that reaches into the swept area.
## The three margins are signed distances to the from edge, the limit edge and the travel
## edge; a zero means the corner lies on that edge and its tile must point inward.
func _blocks(
	corner: Vector2i,
	from: Vector2i,
	limit: Vector2i,
	spin: int,
	inward: Vector2i,
	from_margin: int,
	limit_margin: int,
	travel_margin: int
) -> bool:
	for quadrant: Vector2i in QUADRANTS:
		if not _quadrant_solid(corner, quadrant):
			continue
		if _quadrant_solid(corner, Vector2i(-quadrant.x, quadrant.y)):
			continue
		if _quadrant_solid(corner, Vector2i(quadrant.x, -quadrant.y)):
			continue
		if from_margin == 0 and spin * cross(from, quadrant) <= 0:
			continue
		if limit_margin == 0 and spin * cross(quadrant, limit) <= 0:
			continue
		if travel_margin == 0 and cross(inward, quadrant) <= 0:
			continue
		return true
	return false


## True when the open segment a-b passes through the inside of the box.
static func _segment_enters(a: Vector2, b: Vector2, low: Vector2, high: Vector2) -> bool:
	var t_in: float = 0.0
	var t_out: float = 1.0
	var delta: Vector2 = b - a
	for axis: int in 2:
		if absf(delta[axis]) < 0.0001:
			if a[axis] <= low[axis] + 0.0001 or a[axis] >= high[axis] - 0.0001:
				return false
			continue
		var t0: float = (low[axis] - a[axis]) / delta[axis]
		var t1: float = (high[axis] - a[axis]) / delta[axis]
		t_in = maxf(t_in, minf(t0, t1))
		t_out = minf(t_out, maxf(t0, t1))
	return t_out - t_in > 0.0001
