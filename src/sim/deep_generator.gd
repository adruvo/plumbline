class_name DeepGenerator
extends RefCounted
## Digs layer 5, the Living Rock, under the Magnet Vault: the Living Hall, bone and sinew,
## open vessels with valves across them, glands, ore, rooms and the chamber of the heart at
## the bottom. It also puts the two newest rooms into the Kiln and the Vault. It draws from
## its own random numbers, so layers 1 and 2 do not depend on anything in here.

const WIDTH: int = MineWorld.WIDTH
const SHAFT_X: int = MineWorld.SHAFT_X
const SEED_SALT: int = 0x7EA27
const LAYER: int = 4
const VESSELS: int = 4
const VESSEL_STEPS: Vector2i = Vector2i(20, 30)
const VALVES_PER_VESSEL: int = 2
## Half the width of the chamber of the heart, and its height.
const CHAMBER_HALF: int = 4
const CHAMBER_ROWS: int = 6

var world: MineWorld
var rng: SimRng

var _tools: MineGenerator


func _init(upper: MineWorld) -> void:
	world = upper
	rng = SimRng.new(upper.seed_value ^ SEED_SALT)
	_tools = MineGenerator.new(upper.seed_value)
	_tools.world = world
	_tools.rng = rng
	_tools.last_soft_row = MineWorld.HEART_ROW - 2


## An endless mine has no heart: its chamber has no floor either, the way down goes on.
func build(endless: bool = false) -> MineWorld:
	_fill()
	_carve_vessels()
	_place_rooms()
	_place_ores()
	_place_hazards()
	_place_relics()
	_place_heart(endless)
	_finish()
	return world


func _fill() -> void:
	var rows: int = MineWorld.HEIGHT - MineWorld.LAYER5_ROW
	var hard: PackedFloat32Array = MineGenerator.noise_field(rng, rows)
	var soft: PackedFloat32Array = MineGenerator.noise_field(rng, rows)
	for row: int in rows:
		for x: int in WIDTH:
			var at: int = row * WIDTH + x
			var kind: int = Tiles.BONE
			if row < MineWorld.HALL_ROWS:
				kind = Tiles.EMPTY
			elif hard[at] > 0.7 and row > MineWorld.HALL_ROWS + 3:
				kind = Tiles.SINEW
			elif soft[at] > 0.62:
				kind = Tiles.MARROW
			world.set_tile(x, MineWorld.LAYER5_ROW + row, kind)


## Open tubes that wind down through the rock: a free way, but valves beat across it.
func _carve_vessels() -> void:
	for vessel: int in VESSELS:
		var x: int = rng.range_int(3, WIDTH - 4)
		var y: int = MineWorld.LIVING_ROW + rng.range_int(3, 24)
		var straight: Array[Vector2i] = []
		for step: int in rng.range_int(VESSEL_STEPS.x, VESSEL_STEPS.y):
			if y >= MineWorld.HEART_ROW - 4:
				break
			world.set_tile(x, y, Tiles.EMPTY)
			var sideways: bool = rng.chance(0.3)
			if sideways:
				x = clampi(x + (1 if rng.chance(0.5) else -1), 2, WIDTH - 3)
			else:
				straight.append(Vector2i(x, y))
				y += 1
		rng.shuffle(straight)
		var placed: int = 0
		for cell: Vector2i in straight:
			if placed < VALVES_PER_VESSEL and _is_a_neck(cell):
				world.valves.append(cell)
				placed += 1


## A valve sits where the tube is one cell wide and no other valve is near.
func _is_a_neck(cell: Vector2i) -> bool:
	for other: Vector2i in world.valves:
		if absi(other.x - cell.x) + absi(other.y - cell.y) < 6:
			return false
	return (
		world.is_solid(cell.x - 1, cell.y)
		and world.is_solid(cell.x + 1, cell.y)
		and not world.is_solid(cell.x, cell.y - 1)
		and not world.is_solid(cell.x, cell.y + 1)
	)


func _place_rooms() -> void:
	_tools.last_soft_row = MineWorld.GATE_ROW
	var kiln: Vector2i = Vector2i(MineWorld.KILN_ROW + 4, MineWorld.GATE_ROW - 2)
	_tools.try_room(RoomTable.BELLOWS, 2, kiln)
	_tools.last_soft_row = MineWorld.LOCK_ROW
	var vault: Vector2i = Vector2i(MineWorld.VAULT_ROW + 4, MineWorld.LOCK_ROW - 2)
	_tools.try_room(RoomTable.COMPASS, 3, vault)
	_tools.last_soft_row = MineWorld.HEART_ROW - 2
	var rows: Vector2i = Vector2i(MineWorld.LIVING_ROW + 5, MineWorld.HEART_ROW - 3)
	var others: Array[int] = [RoomTable.LOST, RoomTable.WINCH, RoomTable.FLOODED]
	rng.shuffle(others)
	for kind: int in [RoomTable.RIBCAGE, RoomTable.VALVES, RoomTable.DEPOT, others[0]]:
		_tools.try_room(kind, LAYER, rows)
	world.rooms.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return a.z < b.z)
	var open: Array[Vector2i] = []
	for valve: Vector2i in world.valves:
		if not world.is_solid(valve.x, valve.y):
			open.append(valve)
	world.valves = open


func _place_ores() -> void:
	var top: int = MineWorld.LIVING_ROW
	var bottom: int = MineWorld.HEART_ROW - 3
	_tools.veins(Tiles.STARIRON, 10, top, top + 14, 3)
	_tools.veins(Tiles.AURORITE, 12, top + 2, top + 30, 2)
	_tools.veins(Tiles.PEARL, 26, top + 5, bottom, 3)
	_tools.veins(Tiles.ICHOR, 12, top + 20, bottom, 2)


func _place_hazards() -> void:
	var bottom: int = MineWorld.HEART_ROW - 4
	for gland: int in 20:
		var x: int = rng.range_int(2, WIDTH - 3)
		_tools.set_if_soft(x, rng.range_int(MineWorld.LIVING_ROW + 5, bottom), Tiles.GLAND)
	for boulder: int in 8:
		var x: int = rng.range_int(1, WIDTH - 2)
		_tools.set_if_soft(x, rng.range_int(MineWorld.LIVING_ROW + 4, bottom), Tiles.BOULDER)


func _place_relics() -> void:
	for chest: int in 2:
		for attempt: int in 20:
			var x: int = rng.range_int(2, WIDTH - 3)
			var y: int = rng.range_int(MineWorld.LIVING_ROW + 6, MineWorld.HEART_ROW - 4)
			if world.tile(x, y) == Tiles.BONE and not _tools.in_room(x, y):
				world.set_tile(x, y, Tiles.RELIC)
				break


## The chamber lies off to one side, so nobody gets to the heart on a plumb cable by luck.
func _place_heart(endless: bool) -> void:
	var side: int = 1 if rng.chance(0.5) else -1
	var middle: int = SHAFT_X + side * rng.range_int(3, 8)
	var top: int = MineWorld.HEART_ROW
	for y: int in range(top - 1, top + CHAMBER_ROWS + 1):
		for x: int in range(middle - CHAMBER_HALF - 1, middle + CHAMBER_HALF + 2):
			var dx: int = absi(x - middle)
			var corner: bool = dx >= CHAMBER_HALF and (y <= top or y >= top + CHAMBER_ROWS - 1)
			var wall: bool = y < top or y >= top + CHAMBER_ROWS or dx > CHAMBER_HALF or corner
			world.set_tile(x, y, Tiles.CAUL if wall else Tiles.EMPTY)
	world.heart = Vector2i(middle, top + CHAMBER_ROWS - 1)
	if endless:
		for y: int in range(top + CHAMBER_ROWS - 1, MineWorld.HEIGHT):
			for x: int in range(middle - 2, middle + 3):
				world.set_tile(x, y, Tiles.EMPTY)
		return
	world.items[MineWorld.index(world.heart.x, world.heart.y)] = RoomTable.Item.HEART


func _finish() -> void:
	for y: int in range(MineWorld.LAYER5_ROW, MineWorld.HEIGHT):
		world.set_tile(0, y, Tiles.BEDROCK)
		world.set_tile(WIDTH - 1, y, Tiles.BEDROCK)
	for x: int in WIDTH:
		for y: int in [MineWorld.HEIGHT - 2, MineWorld.HEIGHT - 1]:
			if world.is_solid(x, y):
				world.set_tile(x, y, Tiles.BEDROCK)
	for x: int in range(SHAFT_X - 2, SHAFT_X + 3):
		world.set_tile(x, MineWorld.LIVING_ROW, Tiles.BONE)
	for stump: int in 5:
		var x: int = rng.range_int(2, WIDTH - 3)
		if absi(x - SHAFT_X) >= 4:
			world.set_tile(x, MineWorld.LIVING_ROW - 1, Tiles.BONE)
