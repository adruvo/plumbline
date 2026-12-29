class_name CareerGenerator
extends RefCounted
## The last hand on a mine of a career: Slate Landing at the top of the shale, and in a common mine
## two pieces borrowed from the natures, so that its shale already asks for a way around something.
## Contracts, digs of the day and the endless mine never come here.

const SEED_SALT: int = 0x5A7E
## Rows of the first and the second borrowed piece.
const FIRST_ROWS: Vector2i = Vector2i(36, 38)
const SECOND_ROWS: Vector2i = Vector2i(46, 50)
const GAP: int = 5
## Hot tiles a seam has at least: where the row is full of rooms and ore it takes the next one too.
const SEAM: int = 12
const RIB: Vector2i = Vector2i(3, 7)
const LAKE: Vector2i = Vector2i(9, 3)

var world: MineWorld
var rng: SimRng
var _tools: MineGenerator


func _init(mine: MineWorld) -> void:
	world = mine
	rng = SimRng.new(mine.seed_value ^ SEED_SALT)
	_tools = MineGenerator.new(mine.seed_value)
	_tools.world = world
	_tools.rng = rng


func build() -> MineWorld:
	if world.nature == NatureTable.PLAIN:
		if rng.chance(0.5):
			_lay_seam(rng.range_int(FIRST_ROWS.x, FIRST_ROWS.y))
		else:
			_raise_rib(rng.range_int(FIRST_ROWS.x, FIRST_ROWS.y))
		if rng.chance(0.5):
			_dig_lake(rng.range_int(SECOND_ROWS.x, SECOND_ROWS.y))
		else:
			_lay_plate(rng.range_int(SECOND_ROWS.x, SECOND_ROWS.y))
	_open_the_landing()
	return world


## Hot rock across the mine with a cool gap on either side of the shaft.
func _lay_seam(row: int) -> void:
	var left: int = rng.range_int(4, 8)
	var right: int = rng.range_int(18, 22)
	var many: int = 0
	for y: int in range(row, row + 3):
		for x: int in range(1, MineWorld.WIDTH - 1):
			var open: bool = (x >= left and x < left + GAP) or (x >= right and x < right + GAP)
			if not open:
				_tools.set_if_soft(x, y, Tiles.HOTROCK)
				many += 1 if world.tile(x, y) == Tiles.HOTROCK else 0
		if many >= SEAM:
			break
	_reward(left + GAP / 2, row + 3)
	_reward(right + GAP / 2, row + 3)


## Magnet rock straight under the winch, with a lane on both sides that its pull does not reach.
func _raise_rib(row: int) -> void:
	world.has_rib = true
	for y: int in range(row, row + RIB.y):
		for dx: int in RIB.x:
			_tools.set_if_soft(MineWorld.SHAFT_X - RIB.x / 2 + dx, y, Tiles.MAGNET)
	_reward(MineWorld.SHAFT_X - RIB.x - 1, row + RIB.y - 1)
	_reward(MineWorld.SHAFT_X + RIB.x + 1, row + RIB.y - 1)


func _dig_lake(row: int) -> void:
	var left: int = MineWorld.SHAFT_X - rng.range_int(2, LAKE.x - 3)
	for dy: int in LAKE.y:
		for dx: int in LAKE.x:
			var at: Vector2i = Vector2i(left + dx, row + dy)
			_tools.set_if_soft(at.x, at.y, Tiles.EMPTY)
			var key: int = MineWorld.index(at.x, at.y)
			if not world.is_solid(at.x, at.y) and not world.water.has(key):
				world.water.append(key)
	_reward(left + 1, row + LAKE.y)
	_reward(left + LAKE.x - 2, row + LAKE.y)


## Rock no drill bites, with one gap in it, away from the shaft.
func _lay_plate(row: int) -> void:
	var gap: int = MineWorld.SHAFT_X + (3 if rng.chance(0.5) else -7)
	if not PlateGap.leads_on(world, gap, GAP, row):
		gap = MineWorld.SHAFT_X * 2 - gap - GAP + 1
		if not PlateGap.leads_on(world, gap, GAP, row):
			return
	for x: int in range(1, MineWorld.WIDTH - 1):
		if x < gap or x >= gap + GAP:
			_tools.set_if_soft(x, row, Tiles.BEDROCK)
	_reward(gap + 1, row + 2)
	_reward(gap + 3, row + 2)


func _reward(x: int, y: int) -> void:
	_tools.set_if_soft(x, y, RoomTable.GOOD_ORE[1])


func _open_the_landing() -> void:
	world.has_landing = true
	var area: Rect2i = MineRows.LANDING_AREA
	var frame: Rect2i = area.grow(1)
	var kept: Array[Vector4i] = []
	for room: Vector4i in world.rooms:
		var place: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
		if frame.intersects(place):
			_forget(place)
		else:
			kept.append(room)
	world.rooms = kept
	_forget(frame)
	for y: int in range(frame.position.y, frame.end.y):
		for x: int in range(frame.position.x, frame.end.x):
			var kind: int = world.tile(x, y)
			if kind == Tiles.RELIC:
				# A chest is not lost: it lies under the floor.
				world.set_tile(x, frame.end.y + 1, Tiles.RELIC)
			if area.has_point(Vector2i(x, y)):
				world.set_tile(x, y, Tiles.EMPTY)
			elif kind == Tiles.EMPTY or kind == Tiles.RELIC or Tiles.falls(kind):
				world.set_tile(x, y, Tiles.SHALE)
			elif Tiles.hp(kind) <= 0:
				world.set_tile(x, y, Tiles.SHALE)


## Nothing lies about in this part of the mine any more.
func _forget(area: Rect2i) -> void:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var key: int = MineWorld.index(x, y)
			world.items.erase(key)
			world.loot.erase(key)
			var wet: int = world.water.find(key)
			if wet >= 0:
				world.water.remove_at(wet)
