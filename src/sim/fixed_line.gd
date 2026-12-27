class_name FixedLine
extends RefCounted
## One stretch of cable that is tied off and stays in the mine, see MineRigging. The rope gives
## its length and its bends, the way the open cells a ring runs through, from the place it hangs
## from (the winch or a cell of its parent) to the hitch.

## The winch it belongs to, and the line it hangs from, null for the winch itself.
var root: Vector2i = Vector2i.ZERO
var parent: FixedLine = null
var rope: CableRope
var way: Array[Vector2i] = []
## Cells of the pitons in it, the hitch last.
var irons: Array[Vector2i] = []
## Hung by an earlier miner: its length is not off his drum.
var old: bool = false
## How many of its irons were in the rock before he came.
var lent: int = 0
## Ore that hangs on the hitch, empty for none.
var weight: PackedInt32Array = PackedInt32Array()
var heat: float = 0.0
## Hot cells it and the lines above it lie beside, as of the last look.
var load: float = 0.0
var wear: float = 0.0
var eaten: int = 0
var age: int = 0
## Ticks a crab still holds everything on it.
var clamped: int = 0
## Trips in a row on which nothing ran on it, -1 once something did on this one.
var idle: int = -1
## Cells beside magnet rock.
var held: int = 0
var length: float = 0.0
## Steps of the way at which it runs over a bend, and the points of the rope they belong to.
var bends: PackedInt32Array = PackedInt32Array()
var points: PackedInt32Array = PackedInt32Array()
## The ring sits in the middle of it while it wants to pull straight: it waits for him.
var kinked: bool = false


func _init(world: MineWorld, winch: Vector2i) -> void:
	root = winch
	rope = CableRope.new(world, winch)


func hitch() -> Vector2i:
	return way[-1]


func has_weight() -> bool:
	return not weight.is_empty()


## Lays the cable along its way again, held by its irons and in these cells, and finds the cells
## it runs through then.
func lay(pins: Array[Vector2i]) -> void:
	rope.reset(way[0])
	for at: int in range(1, way.size()):
		rope.move_end(way[at])
		if at < way.size() - 1 and (irons.has(way[at]) or pins.has(way[at])):
			rope.place_piton()
	measure()


## Pulls it straight where the rock let go of it. True when that changed anything.
func relax() -> bool:
	var before: int = rope.points.size()
	var old_points: Array[Vector2i] = rope.points.duplicate()
	rope.relax()
	if rope.points.size() == before and rope.points == old_points:
		return false
	measure()
	return true


func measure() -> void:
	var cells: Array[Vector2i] = route(rope)
	if not cells.is_empty():
		way = cells
	length = rope.length()
	bends.clear()
	points.clear()
	var step: int = 0
	for at: int in range(1, rope.points.size()):
		if rope.kinds[at] != CableRope.CORNER:
			continue
		step = _nearest_step(rope.points[at], step)
		bends.append(step)
		points.append(at)


func _nearest_step(point: Vector2i, from: int) -> int:
	var best: int = from
	var nearest: int = 1 << 30
	for at: int in range(from, way.size()):
		var gap: int = (CableRope.center(way[at]) - point).length_squared()
		if gap < nearest:
			nearest = gap
			best = at
	return best


## The open cells along a rope, each beside the one before it. Empty when they do not hang
## together.
static func route(along: CableRope) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for cell: Vector2i in along.cells():
		if found.is_empty():
			found.append(cell)
			continue
		var last: Vector2i = found[-1]
		var gap: Vector2i = cell - last
		if gap == Vector2i.ZERO:
			continue
		if absi(gap.x) + absi(gap.y) == 1:
			found.append(cell)
			continue
		if absi(gap.x) > 1 or absi(gap.y) > 1:
			return []
		var side: Vector2i = last + Vector2i(gap.x, 0)
		if along.world.is_solid(side.x, side.y):
			side = last + Vector2i(0, gap.y)
		if along.world.is_solid(side.x, side.y):
			return []
		found.append(side)
		found.append(cell)
	return found


## Something runs on it, and so on all it hangs from.
func use() -> void:
	var line: FixedLine = self
	while line != null and line.idle >= 0:
		line.idle = -1
		line = line.parent


## True when it hangs from this line, over any number of others.
func hangs_from(line: FixedLine) -> bool:
	var above: FixedLine = parent
	while above != null:
		if above == line:
			return true
		above = above.parent
	return false


func save(number_of_parent: int) -> Dictionary:
	return {
		"root": [root.x, root.y],
		"parent": number_of_parent,
		"way": _flat(way),
		"irons": _flat(irons),
		"old": old,
		"lent": lent,
		"weight": Array(weight),
		"heat": heat,
		"wear": wear,
		"eaten": eaten,
		"age": age,
		"clamped": clamped,
		"idle": idle,
	}


## False when the data makes no line in this mine.
func restore(data: Dictionary) -> bool:
	var corner: Array[Vector2i] = _cells(data.get("root", []))
	way = _cells(data.get("way", []))
	irons = _cells(data.get("irons", []))
	if corner.is_empty() or way.size() < 2 or irons.is_empty():
		return false
	for at: int in way.size():
		if rope.world.is_solid(way[at].x, way[at].y):
			return false
		var gap: Vector2i = (way[at] - way[maxi(at - 1, 0)]).abs()
		if gap.x + gap.y > 1:
			return false
	root = corner[0]
	old = data.get("old", false) == true
	lent = clampi(Loose.whole(data.get("lent", 0)), 0, irons.size())
	var ores: Variant = data.get("weight", [])
	if ores is Array:
		var list: Array = ores
		if list.size() == Tiles.ORE_COUNT:
			for ore: Variant in list:
				weight.append(maxi(Loose.whole(ore), 0))
	heat = clampf(Loose.number(data.get("heat", 0.0)), 0.0, 0.99)
	wear = clampf(Loose.number(data.get("wear", 0.0)), 0.0, 0.99)
	eaten = clampi(Loose.whole(data.get("eaten", 0)), 0, RigTable.EATEN_FULL - 1)
	age = maxi(Loose.whole(data.get("age", 0)), 0)
	clamped = clampi(Loose.whole(data.get("clamped", 0)), 0, RigTable.CLAMP_TICKS)
	idle = clampi(Loose.whole(data.get("idle", 0)), -1, RigTable.IDLE_TRIPS)
	return true


static func _flat(cells: Array[Vector2i]) -> Array:
	var numbers: Array = []
	for cell: Vector2i in cells:
		numbers.append(cell.x)
		numbers.append(cell.y)
	return numbers


static func _cells(raw: Variant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if raw is Array:
		var numbers: Array = raw
		for at: int in range(0, numbers.size() - 1, 2):
			cells.append(Vector2i(Loose.whole(numbers[at]), Loose.whole(numbers[at + 1])))
	return cells


## It lies in the heat: nobody slides on it, and no hoist runs.
func is_hot() -> bool:
	return load > RigTable.HEAT_FREE
