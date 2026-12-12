class_name MineWorld
extends RefCounted
## The tile grid of one descent, generated from a seed. Row 0 is the first row of ground,
## row -1 is the surface the miner walks on. Outside the grid everything is bedrock,
## above it everything is open sky.

const WIDTH: int = 31
const HEIGHT: int = 68
const SHAFT_X: int = 15
const SURFACE_ROW: int = -1
const LAYER2_ROW: int = 28
const SEAL_ROW: int = 60
const LAYER3_ROW: int = 62
const HALL_ROWS: int = 3
const NOISE_CELL: int = 4

var tiles: PackedByteArray = PackedByteArray()
var seed_value: int = 0


func _init() -> void:
	tiles.resize(WIDTH * HEIGHT)


static func index(x: int, y: int) -> int:
	return y * WIDTH + x


static func in_grid(x: int, y: int) -> bool:
	return x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT


## Layer number 1..3 of a row.
static func layer_of(y: int) -> int:
	if y >= LAYER3_ROW:
		return 3
	return 2 if y >= LAYER2_ROW else 1


func tile(x: int, y: int) -> int:
	if y < 0:
		return Tiles.EMPTY if x >= 0 and x < WIDTH else Tiles.BEDROCK
	if x < 0 or x >= WIDTH or y >= HEIGHT:
		return Tiles.BEDROCK
	return tiles[y * WIDTH + x]


func is_solid(x: int, y: int) -> bool:
	return tile(x, y) != Tiles.EMPTY


func set_tile(x: int, y: int, kind: int) -> void:
	if in_grid(x, y):
		tiles[y * WIDTH + x] = kind


func count_of(kind: int) -> int:
	return tiles.count(kind)


func duplicate_world() -> MineWorld:
	var copy: MineWorld = MineWorld.new()
	copy.tiles = tiles.duplicate()
	copy.seed_value = seed_value
	return copy


static func generate(world_seed: int) -> MineWorld:
	var world: MineWorld = MineWorld.new()
	world.seed_value = world_seed
	var rng: SimRng = SimRng.new(world_seed)
	world._fill_strata(rng)
	world._carve_caves(rng)
	world._place_lumps(rng)
	world._place_ores(rng)
	world._place_hazards(rng)
	world._place_relics(rng)
	world._finish(rng)
	return world


func _fill_strata(rng: SimRng) -> void:
	var rock: PackedFloat32Array = _noise(rng)
	var vein: PackedFloat32Array = _noise(rng)
	var loose: PackedFloat32Array = _noise(rng)
	for y: int in HEIGHT:
		for x: int in WIDTH:
			var at: int = y * WIDTH + x
			var kind: int = Tiles.DIRT
			if y >= LAYER3_ROW:
				# The Ember Hall: an open cavern under the seal, with a glowing floor.
				kind = Tiles.EMBER if y >= LAYER3_ROW + HALL_ROWS else Tiles.EMPTY
			elif y >= SEAL_ROW:
				kind = Tiles.SEAL
			elif y >= LAYER2_ROW:
				kind = Tiles.SHALE
				if vein[at] > 0.66:
					kind = Tiles.HARDROCK
				elif loose[at] > 0.78 and y > LAYER2_ROW + 2:
					kind = Tiles.GRAVEL
			else:
				var stone_share: float = clampf(float(y - 3) / 22.0, 0.0, 0.8)
				if rock[at] < stone_share:
					kind = Tiles.STONE
			tiles[at] = kind


## Smooth random field in 0..1, one value per tile.
func _noise(rng: SimRng) -> PackedFloat32Array:
	var cols: int = WIDTH / NOISE_CELL + 2
	var rows: int = HEIGHT / NOISE_CELL + 2
	var lattice: PackedFloat32Array = PackedFloat32Array()
	lattice.resize(cols * rows)
	for at: int in lattice.size():
		lattice[at] = rng.next_float()
	var field: PackedFloat32Array = PackedFloat32Array()
	field.resize(WIDTH * HEIGHT)
	for y: int in HEIGHT:
		for x: int in WIDTH:
			var fx: float = float(x) / float(NOISE_CELL)
			var fy: float = float(y) / float(NOISE_CELL)
			var x0: int = int(fx)
			var y0: int = int(fy)
			var tx: float = smoothstep(0.0, 1.0, fx - float(x0))
			var ty: float = smoothstep(0.0, 1.0, fy - float(y0))
			var top: float = lerpf(lattice[y0 * cols + x0], lattice[y0 * cols + x0 + 1], tx)
			var low: float = lerpf(
				lattice[(y0 + 1) * cols + x0], lattice[(y0 + 1) * cols + x0 + 1], tx
			)
			field[y * WIDTH + x] = lerpf(top, low, ty)
	return field


func _carve_caves(rng: SimRng) -> void:
	for cave: int in 6:
		var first_row: int = 9 if cave < 2 else LAYER2_ROW + 3
		var last_row: int = LAYER2_ROW - 3 if cave < 2 else SEAL_ROW - 3
		var x: int = rng.range_int(3, WIDTH - 4)
		var y: int = rng.range_int(first_row, last_row)
		for step: int in rng.range_int(7, 15):
			if absi(x - SHAFT_X) > 1 or y > 6:
				_set_if_soft(x, y, Tiles.EMPTY)
			if rng.chance(0.7):
				x = clampi(x + rng.range_int(-1, 1), 2, WIDTH - 3)
			else:
				y = clampi(y + rng.range_int(-1, 1), first_row, last_row)


func _place_lumps(rng: SimRng) -> void:
	for lump: int in 11:
		var x: int = rng.range_int(2, WIDTH - 4)
		var y: int = rng.range_int(7, SEAL_ROW - 3)
		if absi(x - SHAFT_X) <= 2 and y < 12:
			continue
		for dy: int in 2:
			for dx: int in rng.range_int(1, 2):
				_set_if_soft(x + dx, y + dy, Tiles.BEDROCK)


func _place_ores(rng: SimRng) -> void:
	_veins(rng, Tiles.COPPER, 44, 1, LAYER2_ROW - 1, 5)
	_veins(rng, Tiles.SILVER, 22, 9, LAYER2_ROW + 8, 4)
	_veins(rng, Tiles.GOLD, 30, LAYER2_ROW, SEAL_ROW - 1, 4)
	_veins(rng, Tiles.AZURITE, 18, LAYER2_ROW + 8, SEAL_ROW - 1, 3)
	_veins(rng, Tiles.STARGLASS, 8, LAYER2_ROW + 18, SEAL_ROW - 1, 2)


func _veins(rng: SimRng, kind: int, count: int, first_row: int, last_row: int, size: int) -> void:
	for vein: int in count:
		var x: int = rng.range_int(1, WIDTH - 2)
		var y: int = rng.range_int(first_row, last_row)
		for step: int in rng.range_int(maxi(size - 2, 1), size):
			_set_if_soft(x, y, kind)
			if rng.chance(0.5):
				x = clampi(x + (1 if rng.chance(0.5) else -1), 1, WIDTH - 2)
			else:
				y = clampi(y + (1 if rng.chance(0.5) else -1), first_row, last_row)


func _place_hazards(rng: SimRng) -> void:
	for boulder: int in 30:
		var x: int = rng.range_int(1, WIDTH - 2)
		var y: int = rng.range_int(6, SEAL_ROW - 2)
		if absi(x - SHAFT_X) <= 1 and y < 14:
			continue
		_set_if_soft(x, y, Tiles.BOULDER)
	for pocket: int in 10:
		var x: int = rng.range_int(1, WIDTH - 2)
		var y: int = rng.range_int(LAYER2_ROW + 1, SEAL_ROW - 2)
		_set_if_soft(x, y, Tiles.GAS)


func _place_relics(rng: SimRng) -> void:
	for chest: int in 5:
		var first_row: int = 12 if chest < 2 else LAYER2_ROW + 5
		var last_row: int = LAYER2_ROW - 2 if chest < 2 else SEAL_ROW - 2
		for attempt: int in 20:
			var x: int = rng.range_int(2, WIDTH - 3)
			var y: int = rng.range_int(first_row, last_row)
			var kind: int = tile(x, y)
			if kind == Tiles.DIRT or kind == Tiles.STONE or kind == Tiles.SHALE:
				set_tile(x, y, Tiles.RELIC)
				break


## Borders, the start shaft and the guaranteed first ore next to it.
func _finish(rng: SimRng) -> void:
	for y: int in HEIGHT:
		tiles[y * WIDTH] = Tiles.BEDROCK
		tiles[y * WIDTH + WIDTH - 1] = Tiles.BEDROCK
	for x: int in WIDTH:
		tiles[(HEIGHT - 1) * WIDTH + x] = Tiles.BEDROCK
		tiles[(HEIGHT - 2) * WIDTH + x] = Tiles.BEDROCK
	for y: int in 6:
		for x: int in range(SHAFT_X - 1, SHAFT_X + 2):
			var kind: int = tile(x, y)
			if kind != Tiles.DIRT and kind != Tiles.STONE:
				set_tile(x, y, Tiles.DIRT)
	set_tile(SHAFT_X, 0, Tiles.EMPTY)
	set_tile(SHAFT_X, 1, Tiles.EMPTY)
	var side: int = 1 if rng.chance(0.5) else -1
	set_tile(SHAFT_X + side, 2, Tiles.COPPER)
	set_tile(SHAFT_X + side, 3, Tiles.COPPER)
	set_tile(SHAFT_X - side, 4, Tiles.COPPER)
	set_tile(SHAFT_X, 5, Tiles.COPPER)


## Replaces only plain ground, so features never overwrite each other or the seal.
func _set_if_soft(x: int, y: int, kind: int) -> void:
	if x < 1 or x >= WIDTH - 1 or y < 0 or y >= SEAL_ROW:
		return
	var current: int = tiles[y * WIDTH + x]
	var soft: bool = (
		current == Tiles.DIRT
		or current == Tiles.STONE
		or current == Tiles.SHALE
		or current == Tiles.HARDROCK
		or current == Tiles.GRAVEL
	)
	if soft:
		tiles[y * WIDTH + x] = kind
