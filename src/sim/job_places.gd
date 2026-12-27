class_name JobPlaces
extends RefCounted
## How a slip becomes a place in the mine: prepared while it hangs on the board, built when the
## miner leaves the winch with it. Static functions on a MineSim, see JobRules for the rest.

## Share of the cable that hangs straight down for the plumb line, and how far beside the winch a
## straight way may start.
const PLUMB_REACH: float = 0.62
const PLUMB_SIDE: int = 5
## Hard stones that have to be near the forge.
const HARD_NEAR: int = 9
const HARD_REACH: Vector2i = Vector2i(9, 7)
## Ticks until the star is cold, and more for every row to it.
const STAR_TICKS: Vector2i = Vector2i(900, 50)
## Air of the man behind the rock: ticks, and more for every row to him.
const MAN_TICKS: Vector2i = Vector2i(1800, 90)
## How far away from the rattle the beast sleeps.
const DEN: Vector2i = Vector2i(8, 13)
const TRIES: int = 60
## Where a room may lie, one after the other until there is a place for it: tiles beside the way
## down from and to, and rows over the end of the cable.
const PLACES: Array[Vector3i] = [
	Vector3i(TripDealer.GAPS.x, TripDealer.GAPS.y, TripDealer.NEAR_END),
	Vector3i(6, 11, TripDealer.NEAR_END),
	Vector3i(TripDealer.GAPS.x, TripDealer.GAPS.y, 22),
	Vector3i(6, 11, 22),
]
## Rows from the lake down to the wheel, and tiles beside it.
const FALL_ROWS: Vector2i = Vector2i(2, 7)
const FALL_SIDE: int = 9
## The other lamp hangs this far on the other side.
const LAMP_SIDE: Vector2i = Vector2i(5, 9)
const STONE_SIDE: Vector2i = Vector2i(1, 4)
const STONE_ROWS: int = 7
const STONE_SPARE: int = 11


## A slip with places this mine has for it, null when it has none.
static func prepare(sim: MineSim, kind: int, layer: int, rng: SimRng) -> JobSlip:
	var slip: JobSlip = JobSlip.new()
	slip.kind = kind
	slip.layer = layer
	slip.need = JobTable.need(kind)
	if not _settle(sim, slip, JobTable.room_of(kind), rng):
		return null
	if slip.spot.x >= 0 and not LateRoom.is_in_reach(sim, slip.spot):
		return null
	var down: int = maxi(slip.spot.y - maxi(sim.anchor.y, 0), 0)
	slip.pay = JobTable.pay(kind, layer, down)
	match kind:
		JobTable.Kind.STAR:
			slip.left = STAR_TICKS.x + STAR_TICKS.y * down
		JobTable.Kind.KNOCK:
			slip.left = MAN_TICKS.x + MAN_TICKS.y * down
	slip.total = slip.left
	return slip


## Finds the room and the places in it. The first room may have no place for the rest.
static func _settle(sim: MineSim, slip: JobSlip, room: int, rng: SimRng) -> bool:
	var rows: Vector2i = TaleTable.ROWS[slip.layer - 1]
	if room < 0:
		return _find_places(sim, slip, rows, rng)
	if slip.kind == JobTable.Kind.DIGGER:
		rows.y = mini(rows.y, _end_of(sim)) - slip.need - 3
	if rows.y <= rows.x + RoomTable.size(room).y:
		return false
	for place: Vector3i in PLACES:
		var gaps: Vector2i = Vector2i(place.x, place.y)
		slip.corner = LateRoom.spot(sim, RoomTable.size(room), rng, rows, gaps, place.z)
		if slip.corner.x < 0:
			continue
		slip.spot = slip.corner + mark_in(room)
		if _find_places(sim, slip, rows, rng):
			return true
	return false


static func _end_of(sim: MineSim) -> int:
	return maxi(sim.anchor.y, 0) + int(MineCable.limit(sim))


## The place of the thing in a room.
static func mark_in(room: int) -> Vector2i:
	var size: Vector2i = RoomTable.size(room)
	for y: int in size.y:
		for x: int in size.x:
			if RoomTable.mark(room, x, y) == "x":
				return Vector2i(x, y)
	return size / 2


static func _find_places(sim: MineSim, slip: JobSlip, rows: Vector2i, rng: SimRng) -> bool:
	match slip.kind:
		JobTable.Kind.PLUMB:
			var first: int = maxi(sim.anchor.y, 0)
			var end: int = first + roundi(MineCable.limit(sim) * PLUMB_REACH)
			end = mini(end, MineWorld.range_below(sim.anchor).y - 5)
			if slip.layer == 1:
				# Slate Landing takes over his cable further down.
				end = mini(end, rows.y)
			return end >= first + STONE_ROWS and _find_straight_way(sim, slip, first, end)
		JobTable.Kind.DARK:
			slip.need = ceili(float(sim.gear.bag_size) * 0.5)
		JobTable.Kind.STONE:
			return _find_stone(sim, slip, rows, rng)
		JobTable.Kind.DIGGER:
			var last: Vector2i = slip.spot + Vector2i(0, slip.need)
			return _is_open_down(sim, last, slip.need - 1)
		JobTable.Kind.BIT:
			return _hard_near(sim, slip) >= HARD_NEAR
		JobTable.Kind.TRAP:
			slip.other = _find_den(sim, slip, rng)
			return slip.other.x >= 0
		JobTable.Kind.WHEEL:
			return _find_lake(sim, slip, rows, rng)
		JobTable.Kind.LUMP, JobTable.Kind.ROPE:
			return RigJobs.find(sim, slip, rows, rng)
		JobTable.Kind.LAMPS:
			var side: int = -signi(slip.spot.x - sim.anchor.x)
			for attempt: int in TRIES:
				var gap: int = rng.range_int(LAMP_SIDE.x, LAMP_SIDE.y)
				slip.other = Vector2i(sim.anchor.x + side * gap, slip.spot.y + rng.range_int(-4, 3))
				if _is_hidden(sim, slip.other, rows):
					return true
			return false
	return true


static func _is_hidden(sim: MineSim, cell: Vector2i, rows: Vector2i) -> bool:
	return LateRoom.splits(sim, cell, rows) and not sim.light.is_explored(cell.x, cell.y)


## Nothing his drill cannot bite in this many rows over a cell.
static func _is_open_down(sim: MineSim, end: Vector2i, rows: int) -> bool:
	for y: int in range(end.y - rows, end.y + 1):
		var kind: int = sim.world.tile(end.x, y)
		if kind == Tiles.EMPTY:
			continue
		if LateRoom.KEPT.has(kind) or Tiles.hit_damage(kind, sim.gear.drill_power) <= 0:
			return false
	return true


## A straight way down under the winch or a few tiles beside it.
static func _find_straight_way(sim: MineSim, slip: JobSlip, first: int, end: int) -> bool:
	for gap: int in PLUMB_SIDE + 1:
		for side: int in [-1, 1]:
			slip.spot = Vector2i(sim.anchor.x + side * gap, end)
			if _is_open_down(sim, slip.spot, end - first - (0 if gap == 0 else 3)):
				return true
	return false


static func _find_stone(sim: MineSim, slip: JobSlip, rows: Vector2i, rng: SimRng) -> bool:
	var end: int = mini(_end_of(sim) - slip.need - STONE_SPARE, rows.y - 4)
	var from: int = maxi(rows.x, maxi(sim.anchor.y, 0) + STONE_ROWS)
	if end < from:
		return false
	for attempt: int in TRIES:
		var side: int = 1 if rng.chance(0.5) else -1
		var x: int = sim.anchor.x + side * rng.range_int(STONE_SIDE.x, STONE_SIDE.y)
		var cell: Vector2i = Vector2i(x, rng.range_int(maxi(from, end - 14), end))
		# There has to be a way down beside it and one under it.
		var beside: Vector2i = cell + Vector2i(-side, 1)
		var open: bool = _is_open_down(sim, beside, 3)
		for step: int in 4:
			open = open and _is_open_down(sim, cell + Vector2i(side * step, 1), 0)
		if open and _is_hidden(sim, cell, rows):
			slip.spot = cell
			slip.corner = cell
			return true
	return false


static func _hard_near(sim: MineSim, slip: JobSlip) -> int:
	var found: int = 0
	var wanted: int = JobTable.HARD[slip.layer - 1]
	for y: int in range(slip.spot.y - HARD_REACH.y, slip.spot.y + HARD_REACH.y + 1):
		for x: int in range(slip.spot.x - HARD_REACH.x, slip.spot.x + HARD_REACH.x + 1):
			found += 1 if sim.world.tile(x, y) == wanted else 0
	return found


## Whole rock around the trap in which something may sleep, not under the trap: it has to get in.
static func _find_den(sim: MineSim, slip: JobSlip, rng: SimRng) -> Vector2i:
	var rows: Vector2i = TaleTable.ROWS[slip.layer - 1]
	for attempt: int in TRIES:
		var gap: Vector2i = Vector2i(rng.range_int(-DEN.y, DEN.y), rng.range_int(-6, 6))
		var cell: Vector2i = slip.spot + gap
		if absi(gap.x) + absi(gap.y) < DEN.x or cell.y < rows.x or cell.y > rows.y:
			continue
		if sim.world.is_solid(cell.x, cell.y) and MineHunter.passes(sim, cell):
			return cell
	return Vector2i(-1, -1)


static func _find_lake(sim: MineSim, slip: JobSlip, rows: Vector2i, rng: SimRng) -> bool:
	var size: Vector2i = RoomTable.size(RoomTable.LAKE)
	var corners: Array[Vector2i] = []
	for up: int in range(FALL_ROWS.x, FALL_ROWS.y + 1):
		for aside: int in range(-FALL_SIDE, FALL_SIDE + 1):
			var corner: Vector2i = slip.corner + Vector2i(aside, -up - size.y)
			if corner.y >= rows.x:
				corners.append(corner)
	rng.shuffle(corners)
	slip.other = LateRoom.first_free(sim, corners, size)
	return slip.other.x >= 0


## He leaves the winch with a slip: its place is there now. False when he has dug it up himself.
static func build(sim: MineSim, slip: JobSlip) -> bool:
	var room: int = JobTable.room_of(slip.kind)
	if room >= 0:
		if not LateRoom.is_free(sim, Rect2i(slip.corner, RoomTable.size(room)), false):
			return false
		LateRoom.build(sim, room, slip.corner, slip.layer)
	match slip.kind:
		JobTable.Kind.BELL:
			sim.items[MineWorld.index(slip.spot.x, slip.spot.y)] = RoomTable.Item.BELL
		JobTable.Kind.STONE:
			sim.world.set_tile(slip.spot.x, slip.spot.y, Tiles.BEDROCK)
			LateRoom.touch(sim, slip.spot)
		JobTable.Kind.WHEEL:
			LateRoom.build(sim, RoomTable.LAKE, slip.other, slip.layer)
		JobTable.Kind.LAMPS:
			sim.world.set_tile(slip.other.x, slip.other.y, Tiles.EMPTY)
			LateRoom.touch(sim, slip.other)
			sim.items[MineWorld.index(slip.other.x, slip.other.y)] = RoomTable.Item.LANTERN
		JobTable.Kind.TRAP:
			sim.tales.hunter.sleep_at(slip.other, trapped(slip.layer), slip.layer)
		JobTable.Kind.LUMP, JobTable.Kind.ROPE:
			if not RigJobs.build(sim, slip):
				return false
	sim.light_dirty = true
	return true


## What walks into a trap in this layer. An eel does not leave its water, its neighbor does.
static func trapped(layer: int) -> int:
	return HunterTable.Kind.MOLE if layer == HunterTable.Kind.EEL else layer
