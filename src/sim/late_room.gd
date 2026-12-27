class_name LateRoom
extends RefCounted
## Rooms that are laid into a mine that is already being dug, always while the miner stands at
## a winch and in ground nobody has seen: see TripDealer. The seed of the mine
## stays what it was. Static functions on a MineSim.

enum Ground { KEPT, HOLE, PLAIN }

const TRIES: int = 240
const SPARE: int = 3
## Rows under a winch that nearest leaves alone.
const SKY: int = 6
const HOIST_PIECES: int = 3
## Never built over, and never dug by what is laid out later.
const KEPT: PackedInt32Array = [
	Tiles.RELIC, Tiles.SEAL, Tiles.GATE, Tiles.LOCK, Tiles.PULSE, Tiles.VENT, Tiles.CAUL, Tiles.SKIN
]

static var _ground: PackedByteArray = _survey()


## A corner for a room of this size near the end of the cable, beside the way straight down
## from the winch, whole ground if there is any. rows: where it may lie, gaps: free tiles
## between that way and the room, near_end: how many rows over the lowest place.
## (-1, -1) when there is none.
static func spot(
	sim: MineSim, size: Vector2i, rng: SimRng, rows: Vector2i, gaps: Vector2i, near_end: int
) -> Vector2i:
	var reach: int = maxi(sim.anchor.y, 0) + int(MineCable.limit(sim))
	# Places that were no good, true when even with holes in them: the same are drawn again and again.
	var bad: Dictionary[Vector2i, bool] = {}
	var taken: Array[Rect2i] = _taken(sim)
	for attempt: int in TRIES:
		var gap: int = rng.range_int(gaps.x, gaps.y)
		var right: bool = rng.chance(0.5)
		var x: int = sim.anchor.x + gap + 1
		if not right:
			x = sim.anchor.x - gap - size.x
		var low: int = mini(reach - gap - size.x / 2 - SPARE, rows.y) - size.y
		low = maxi(low, rows.x)
		var y: int = rng.range_int(maxi(low - near_end, rows.x), low)
		# The second half of the tries takes ground with a cave or a boulder in it as well.
		var corner: Vector2i = Vector2i(x, y)
		var whole: bool = attempt * 2 < TRIES
		if bad.has(corner) and (whole or bad[corner]):
			continue
		if _fits(sim, Rect2i(corner, size), whole, taken):
			return corner
		bad[corner] = not whole
	return Vector2i(-1, -1)


## The first of these corners with whole ground for a room of this size, then the first with
## holes in it. (-1, -1) when there is none.
static func first_free(sim: MineSim, corners: Array[Vector2i], size: Vector2i) -> Vector2i:
	var taken: Array[Rect2i] = _taken(sim)
	for whole: bool in [true, false]:
		for corner: Vector2i in corners:
			if _fits(sim, Rect2i(corner, size), whole, taken):
				return corner
	return Vector2i(-1, -1)


## The cable reaches this cell from the winch he hangs on, down first and then aside.
static func is_in_reach(sim: MineSim, at: Vector2i) -> bool:
	var way: Vector2i = (at - sim.anchor).abs()
	return way.x + way.y + SPARE <= int(MineCable.limit(sim))


## Looks at every place, not at a few by chance like spot: a mine that was dug in for ten trips
## has few left. The one nearest to the way down is taken, about as deep as he goes.
static func nearest(sim: MineSim, size: Vector2i, gaps: Vector2i) -> Vector2i:
	var top: int = maxi(sim.anchor.y, 0)
	var reach: int = top + int(MineCable.limit(sim)) - SPARE
	var deep: int = maxi(sim.max_depth, (top + reach) / 2) - size.y
	var taken: Array[Rect2i] = _taken(sim)
	var best: Vector2i = Vector2i(-1, -1)
	var least: int = 1 << 20
	for gap: int in range(gaps.x, gaps.y + 1):
		for right: bool in [true, false]:
			var x: int = sim.anchor.x + gap + 1 if right else sim.anchor.x - gap - size.x
			var column: Rect2i = Rect2i(x, 0, size.x, MineWorld.HEIGHT)
			var near: Array[Rect2i] = taken.filter(column.intersects)
			for y: int in range(top + SKY, reach - gap - size.x - size.y + 1):
				var far: int = gap * 2 + absi(y - deep)
				if far < least and _fits(sim, Rect2i(Vector2i(x, y), size), false, near):
					least = far
					best = Vector2i(x, y)
	return best


static func is_free(sim: MineSim, area: Rect2i, whole: bool) -> bool:
	return _fits(sim, area, whole, _taken(sim))


## Unseen ground where something may be built, holes in it or not, and none of these rooms in it.
static func is_open(sim: MineSim, area: Rect2i, taken: Array[Rect2i]) -> bool:
	return _fits(sim, area, false, taken)


## Every room of the mine with a tile of rock round it.
static func _taken(sim: MineSim) -> Array[Rect2i]:
	var taken: Array[Rect2i] = []
	for room: Vector4i in sim.rooms:
		taken.append(Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x)).grow(1))
	return taken


static func _fits(sim: MineSim, area: Rect2i, whole: bool, taken: Array[Rect2i]) -> bool:
	if area.position.x < 1 or area.end.x > MineWorld.WIDTH - 1:
		return false
	if area.position.y < 0 or area.end.y > MineWorld.HEIGHT:
		return false
	for room: Rect2i in taken:
		if area.intersects(room):
			return false
	var tiles: PackedByteArray = sim.world.tiles
	var explored: PackedByteArray = sim.light.explored
	var need: int = Ground.PLAIN if whole else Ground.HOLE
	for y: int in range(area.position.y, area.end.y):
		var row: int = y * MineWorld.WIDTH
		for at: int in range(row + area.position.x, row + area.end.x):
			if explored[at] != 0 or _ground[tiles[at]] < need:
				return false
	return true


## What may be built over, for every kind of tile: asked for thousands of tiles in the frame
## the miner comes home in.
static func _survey() -> PackedByteArray:
	var ground: PackedByteArray = PackedByteArray()
	for kind: int in Tiles.COUNT:
		if KEPT.has(kind):
			ground.append(Ground.KEPT)
		else:
			ground.append(Ground.PLAIN if Tiles.hp(kind) > 0 else Ground.HOLE)
	return ground


## Stamps a room of RoomTable into the rock, with the ore of the layer.
static func build(sim: MineSim, kind: int, corner: Vector2i, layer: int = 1) -> void:
	var size: Vector2i = RoomTable.size(kind)
	for dy: int in size.y:
		for dx: int in size.x:
			var at: Vector2i = corner + Vector2i(dx, dy)
			var mark: String = RoomTable.mark(kind, dx, dy)
			if mark == "#":
				continue
			var tile: int = RoomTable.MARKS.get(mark, Tiles.EMPTY)
			if mark == "a":
				tile = RoomTable.GOOD_ORE[layer - 1]
			elif mark == "b":
				tile = RoomTable.BEST_ORE[layer - 1]
			sim.world.set_tile(at.x, at.y, tile)
			touch(sim, at)
			if mark == "E":
				sim.has_nests = true
			elif mark == "D":
				sim.world.has_skin = true
			elif mark == "w" and RoomTable.WET.has(kind):
				sim.water[MineWorld.index(at.x, at.y)] = 1
				sim.water_rest = Vector3i.ZERO
			elif mark == "L":
				# Beside the runner lies more than a bag holds: there it is tried out at once.
				var many: int = HOIST_PIECES if kind == RoomTable.HOIST else 1
				MineItems.add_drop(sim, at, Tiles.ore_index(RoomTable.GOOD_ORE[layer - 1]), many)
			elif mark == "x":
				_lay(sim, at, RoomTable.ITEMS[kind].x)
	sim.rooms.append(Vector4i(kind, corner.x, corner.y, 0))
	sim.light_dirty = true


static func _lay(sim: MineSim, at: Vector2i, item: int) -> void:
	if item >= 0:
		sim.items[MineWorld.index(at.x, at.y)] = item


## Plain rock that nothing hangs over: a boulder must not come down into a new hole.
static func splits(sim: MineSim, at: Vector2i, rows: Vector2i) -> bool:
	if at.x < 1 or at.x > MineWorld.WIDTH - 2 or at.y < maxi(rows.x, 1) or at.y > rows.y:
		return false
	var kind: int = sim.world.tile(at.x, at.y)
	var plain: bool = Tiles.hp(kind) > 0 and not KEPT.has(kind) and not Tiles.falls(kind)
	return plain and kind != Tiles.MAGMA and not Tiles.falls(sim.world.tile(at.x, at.y - 1))


static func touch(sim: MineSim, at: Vector2i) -> void:
	sim.damage.erase(MineWorld.index(at.x, at.y))
	sim.dirty_cells.append(at)


## Shows what lies around a cell through the rock: every tile of one of these kinds.
static func chart_around(sim: MineSim, at: Vector2i, reach: int, wanted: PackedInt32Array) -> int:
	var found: int = 0
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var cell: Vector2i = at + Vector2i(dx, dy)
			if not MineWorld.in_grid(cell.x, cell.y):
				continue
			if wanted.has(sim.world.tile(cell.x, cell.y)):
				if not sim.light.is_explored(cell.x, cell.y):
					found += 1
				sim.light.chart(cell.x, cell.y)
	return found
