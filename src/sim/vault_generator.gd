class_name VaultGenerator
extends RefCounted
## Digs layer 4, the Magnet Vault, under a mine that MineGenerator made: the Iron Hall, ribs
## of magnet rock, ore, rooms, hazards, the lock and the hall over the core. It draws from
## its own random numbers, so layers 1 to 3 do not depend on anything in here.

const WIDTH: int = MineWorld.WIDTH
const SHAFT_X: int = MineWorld.SHAFT_X
const SEED_SALT: int = 0x4A61D
const LAYER: int = 3
## First rows of the bands of magnet ribs, and how long a rib may get.
const RIB_ROWS: PackedInt32Array = [126, 138, 151]
const RIB_LENGTH: Vector2i = Vector2i(6, 10)
## Columns from one rib to the next: two free lanes between the cells a rib grips.
const RIB_STEP: int = 5

var world: MineWorld
var rng: SimRng

var _tools: MineGenerator


func _init(upper: MineWorld) -> void:
	world = upper
	rng = SimRng.new(upper.seed_value ^ SEED_SALT)
	# Borrows the room stamps and the soft rock rule.
	_tools = MineGenerator.new(upper.seed_value)
	_tools.world = world
	_tools.rng = rng
	_tools.last_soft_row = MineWorld.LOCK_ROW


func build() -> MineWorld:
	_fill()
	_carve_caves()
	_place_ribs()
	_place_rooms()
	_place_ores()
	_place_hazards()
	_place_relics()
	_finish()
	return world


func _fill() -> void:
	var rows: int = MineWorld.HEIGHT - MineWorld.LAYER4_ROW
	var hard: PackedFloat32Array = _noise(rows)
	var soft: PackedFloat32Array = _noise(rows)
	for row: int in rows:
		for x: int in WIDTH:
			var at: int = row * WIDTH + x
			world.set_tile(x, MineWorld.LAYER4_ROW + row, _stratum(row, hard[at], soft[at]))


func _stratum(row: int, hard: float, soft: float) -> int:
	var y: int = MineWorld.LAYER4_ROW + row
	if y < MineWorld.VAULT_ROW:
		return Tiles.EMPTY
	if y >= MineWorld.LAYER5_ROW:
		return Tiles.EMPTY if y < MineWorld.LAYER5_ROW + MineWorld.HALL_ROWS else Tiles.EMBER
	if y >= MineWorld.LOCK_ROW:
		return Tiles.LOCK
	if hard > 0.7 and y > MineWorld.VAULT_ROW + 3:
		return Tiles.STEELROCK
	return Tiles.RUST if soft > 0.66 else Tiles.FERRITE


## Value noise in 0..1 with a lattice of four tiles.
func _noise(rows: int) -> PackedFloat32Array:
	var step: int = MineGenerator.NOISE_CELL
	var cols: int = WIDTH / step + 2
	var lattice: PackedFloat32Array = PackedFloat32Array()
	lattice.resize(cols * (rows / step + 2))
	for at: int in lattice.size():
		lattice[at] = rng.next_float()
	var field: PackedFloat32Array = PackedFloat32Array()
	field.resize(WIDTH * rows)
	for y: int in rows:
		for x: int in WIDTH:
			var corner: int = (y / step) * cols + x / step
			var tx: float = smoothstep(0.0, 1.0, float(x % step) / float(step))
			var ty: float = smoothstep(0.0, 1.0, float(y % step) / float(step))
			var top: float = lerpf(lattice[corner], lattice[corner + 1], tx)
			var low: float = lerpf(lattice[corner + cols], lattice[corner + cols + 1], tx)
			field[y * WIDTH + x] = lerpf(top, low, ty)
	return field


func _carve_caves() -> void:
	for cave: int in 5:
		var x: int = rng.range_int(3, WIDTH - 4)
		var y: int = rng.range_int(MineWorld.VAULT_ROW + 5, MineWorld.LOCK_ROW - 4)
		for step: int in rng.range_int(8, 16):
			_tools.set_if_soft(x, y, Tiles.EMPTY)
			if rng.chance(0.6):
				x = clampi(x + rng.range_int(-1, 1), 2, WIDTH - 3)
			else:
				y = clampi(
					y + rng.range_int(-1, 1), MineWorld.VAULT_ROW + 4, MineWorld.LOCK_ROW - 3
				)


## Upright ribs of magnet rock. The shortest way down runs along one of them, the lanes
## between them are free.
func _place_ribs() -> void:
	for first_row: int in RIB_ROWS:
		var x: int = rng.range_int(2, 2 + RIB_STEP - 1)
		while x < WIDTH - 2:
			var column: int = x
			var row: int = first_row + rng.range_int(-2, 2)
			for step: int in rng.range_int(RIB_LENGTH.x, RIB_LENGTH.y):
				_tools.set_if_soft(column, row + step, Tiles.MAGNET)
				if rng.chance(0.18):
					column = clampi(column + (1 if rng.chance(0.5) else -1), 1, WIDTH - 2)
					_tools.set_if_soft(column, row + step, Tiles.MAGNET)
			x += RIB_STEP


func _place_rooms() -> void:
	var rows: Vector2i = Vector2i(MineWorld.VAULT_ROW + 4, MineWorld.LOCK_ROW - 2)
	var others: Array[int] = [RoomTable.LOST, RoomTable.WINCH, RoomTable.FLOODED]
	rng.shuffle(others)
	for kind: int in [RoomTable.VAULT, RoomTable.COILS, RoomTable.CAGE, RoomTable.DEPOT, others[0]]:
		_tools.try_room(kind, LAYER, rows)
	world.rooms.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return a.z < b.z)


func _place_ores() -> void:
	var top: int = MineWorld.VAULT_ROW
	var bottom: int = MineWorld.LOCK_ROW - 1
	_tools.veins(Tiles.OPAL, 12, top, top + 16, 3)
	_tools.veins(Tiles.SUNSTONE, 12, top + 2, top + 30, 2)
	_tools.veins(Tiles.STARIRON, 26, top + 5, bottom, 3)
	_tools.veins(Tiles.AURORITE, 12, top + 20, bottom, 2)


func _place_hazards() -> void:
	var bottom: int = MineWorld.LOCK_ROW - 3
	for boulder: int in 10:
		var x: int = rng.range_int(1, WIDTH - 2)
		_tools.set_if_soft(x, rng.range_int(MineWorld.VAULT_ROW + 4, bottom), Tiles.BOULDER)
	for vein: int in 15:
		var x: int = rng.range_int(2, WIDTH - 3)
		var y: int = rng.range_int(MineWorld.VAULT_ROW + 5, bottom)
		_tools.set_if_soft(x, y, Tiles.SPARK)
		_tools.set_if_soft(x + (1 if rng.chance(0.5) else -1), y, Tiles.SPARK)
	for stone: int in 9:
		var x: int = rng.range_int(2, WIDTH - 3)
		_tools.set_if_soft(x, rng.range_int(MineWorld.VAULT_ROW + 7, bottom), Tiles.PULSE)


func _place_relics() -> void:
	for chest: int in 2:
		for attempt: int in 20:
			var x: int = rng.range_int(2, WIDTH - 3)
			var y: int = rng.range_int(MineWorld.VAULT_ROW + 6, MineWorld.LOCK_ROW - 3)
			if world.tile(x, y) == Tiles.FERRITE and not _tools.in_room(x, y):
				world.set_tile(x, y, Tiles.RELIC)
				break


func _finish() -> void:
	for y: int in range(MineWorld.LAYER4_ROW, MineWorld.HEIGHT):
		world.set_tile(0, y, Tiles.BEDROCK)
		world.set_tile(WIDTH - 1, y, Tiles.BEDROCK)
	for x: int in WIDTH:
		world.set_tile(x, MineWorld.HEIGHT - 1, Tiles.BEDROCK)
		world.set_tile(x, MineWorld.HEIGHT - 2, Tiles.BEDROCK)
	# The winch stands on solid ground, and stumps of rock on the floor of the hall.
	for x: int in range(SHAFT_X - 2, SHAFT_X + 3):
		world.set_tile(x, MineWorld.VAULT_ROW, Tiles.FERRITE)
	for stump: int in 5:
		var x: int = rng.range_int(2, WIDTH - 3)
		if absi(x - SHAFT_X) >= 4:
			world.set_tile(x, MineWorld.VAULT_ROW - 1, Tiles.FERRITE)
