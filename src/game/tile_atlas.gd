class_name TileAtlas
extends RefCounted
## Paints every tile of the mine in code: a color atlas and a matching atlas with
## normals (RG) and glow (A) for the lighting shader. 16 px cells, chunky on purpose.

const CELL: int = 16
const COLUMNS: int = 16
const ROWS: int = 8
const VARIANTS: int = 4
## Cell index of the first variant of each group.
const BACK_FIRST: int = Tiles.COUNT * VARIANTS
const EDGE_FIRST: int = BACK_FIRST + 12
const SHADE_FIRST: int = EDGE_FIRST + 4
const CRACK_FIRST: int = SHADE_FIRST + 4
const DROP_CELL: int = CRACK_FIRST + 3

const RAMPS: Dictionary[int, Array] = {
	Tiles.DIRT: ["3a281f", "4c3427", "5f4231", "76543d", "8c6a4e"],
	Tiles.STONE: ["33353f", "444753", "565a69", "6c7183", "868ca0"],
	Tiles.SHALE: ["1c2b31", "263b42", "314d55", "3f646c", "528088"],
	Tiles.HARDROCK: ["241c2d", "33283f", "443553", "5a476d", "755f8b"],
	Tiles.BEDROCK: ["0f1016", "161821", "1e212d", "282c3c", "353a4e"],
	Tiles.BOULDER: ["3d3b3a", "55524e", "726d66", "918a80", "b0a899"],
	Tiles.EMBER: ["140b0c", "1f1012", "2e1614", "431c16", "5c2417"],
	Tiles.SEAL: ["14201f", "1c302e", "274541", "345c56", "44776f"],
}
const ORE_COLORS: Array[Array] = [
	["7d3a1c", "c8672f", "f0a25a", "ffd9a8"],
	["6a7686", "a9b6c6", "dfe7f0", "ffffff"],
	["8f6410", "d9a31f", "f7d14a", "fff6b8"],
	["1b3a8f", "2f66d9", "6aa4ff", "c9e2ff"],
	["5b2896", "a04fe0", "d99aff", "f7e6ff"],
]
const ORE_HOSTS: PackedInt32Array = [
	Tiles.DIRT, Tiles.STONE, Tiles.SHALE, Tiles.SHALE, Tiles.HARDROCK
]

var color_image: Image
var normal_image: Image

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _height: PackedFloat32Array = PackedFloat32Array()
var _glow: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	_rng.seed = 20261212
	color_image = Image.create_empty(COLUMNS * CELL, ROWS * CELL, false, Image.FORMAT_RGBA8)
	normal_image = Image.create_empty(COLUMNS * CELL, ROWS * CELL, false, Image.FORMAT_RGBA8)
	normal_image.fill(Color(0.5, 0.5, 1.0, 0.0))
	_height.resize(CELL * CELL)
	_glow.resize(CELL * CELL)
	for kind: int in range(1, Tiles.COUNT):
		for variant: int in VARIANTS:
			_begin()
			_paint_kind(kind, variant)
			_finish(kind * VARIANTS + variant)
	for back: int in 12:
		_begin()
		_paint_back(BACK_FIRST + back, back / VARIANTS)
		_finish(BACK_FIRST + back)
	_paint_overlays()


## Region of a cell in the atlas, in pixels.
static func region(cell: int) -> Rect2:
	return Rect2(float(cell % COLUMNS) * CELL, float(cell / COLUMNS) * CELL, CELL, CELL)


## Stable variant 0..3 for a tile position.
static func variant_at(x: int, y: int) -> int:
	return absi((x * 73856093) ^ (y * 19349663)) % VARIANTS


## A color that stands for a tile kind in particles and the HUD.
static func dust_color(kind: int) -> Color:
	var ore: int = Tiles.ore_index(kind)
	if ore >= 0:
		return Color(str(ORE_COLORS[ore][2]))
	if kind == Tiles.GAS:
		return Color("b8d94a")
	if kind == Tiles.RELIC:
		return Color("5fd6b5")
	if kind == Tiles.GRAVEL:
		return Color(str(RAMPS[Tiles.BOULDER][2]))
	var ramp: Array = RAMPS.get(kind, RAMPS[Tiles.DIRT])
	return Color(str(ramp[3]))


static func ore_color(ore: int) -> Color:
	return Color(str(ORE_COLORS[clampi(ore, 0, Tiles.ORE_COUNT - 1)][2]))


func _begin() -> void:
	_height.fill(0.5)
	_glow.fill(0.0)


func _dot(cell: int, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= CELL or y >= CELL:
		return
	color_image.set_pixel((cell % COLUMNS) * CELL + x, (cell / COLUMNS) * CELL + y, color)


func _ramp_color(kind: int, level: float) -> Color:
	var ramp: Array = RAMPS[kind]
	return Color(str(ramp[clampi(int(level * float(ramp.size())), 0, ramp.size() - 1)]))


## Lumpy rock: value noise picks a step of the material's color ramp.
func _paint_rock(cell: int, kind: int, banded: bool) -> void:
	var lattice: PackedFloat32Array = PackedFloat32Array()
	for at: int in 36:
		lattice.append(_rng.randf())
	for y: int in CELL:
		for x: int in CELL:
			var fx: float = float(x) / 4.0
			var fy: float = float(y) / (2.0 if banded else 4.0) * (0.5 if banded else 1.0)
			var x0: int = int(fx)
			var y0: int = int(fy) % 5
			var tx: float = fx - float(x0)
			var ty: float = fy - floorf(fy)
			var top: float = lerpf(lattice[y0 * 6 + x0], lattice[y0 * 6 + x0 + 1], tx)
			var low: float = lerpf(lattice[(y0 + 1) * 6 + x0], lattice[(y0 + 1) * 6 + x0 + 1], tx)
			var level: float = lerpf(top, low, ty) * 0.75 + _rng.randf() * 0.25
			if banded and y % 5 == 4:
				level *= 0.45
			_height[y * CELL + x] = level
			_dot(cell, x, y, _ramp_color(kind, level * 0.82))


func _paint_kind(kind: int, variant: int) -> void:
	var cell: int = kind * VARIANTS + variant
	var ore: int = Tiles.ore_index(kind)
	if ore >= 0:
		_paint_rock(cell, ORE_HOSTS[ore], ORE_HOSTS[ore] == Tiles.SHALE)
		for nugget: int in 3 + variant % 2:
			_paint_nugget(cell, ORE_COLORS[ore], _rng.randi_range(2, 12), _rng.randi_range(2, 12))
		return
	match kind:
		Tiles.DIRT, Tiles.STONE, Tiles.HARDROCK:
			_paint_rock(cell, kind, false)
			_paint_pebbles(cell, kind, 2 if kind == Tiles.DIRT else 4)
		Tiles.SHALE:
			_paint_rock(cell, kind, true)
		Tiles.BEDROCK:
			_paint_rock(cell, kind, false)
			for at: int in CELL * 2:
				var x: int = at % CELL
				var y: int = (at + variant * 3 + (at / CELL) * 7) % CELL
				if (x + y) % 6 == 0:
					_dot(cell, x, y, _ramp_color(kind, 0.0))
					_height[y * CELL + x] = 0.1
		Tiles.BOULDER:
			_paint_round(cell, RAMPS[Tiles.BOULDER], Vector2(7.5, 7.5), 7.4, 1.0)
		Tiles.GRAVEL:
			for stone: int in 9:
				var at: Vector2 = Vector2(
					2.5 + float(stone % 3) * 5.0, 2.5 + float(stone / 3) * 5.0
				)
				at += Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
				_paint_round(cell, RAMPS[Tiles.BOULDER], at, _rng.randf_range(2.2, 3.1), 0.8)
		Tiles.GAS:
			_paint_rock(cell, Tiles.SHALE, true)
			_paint_cracks(cell, Color("b8d94a"), 3, 0.9)
		Tiles.RELIC:
			_paint_rock(cell, Tiles.STONE, false)
			_paint_chest(cell)
		Tiles.EMBER:
			_paint_rock(cell, kind, false)
			_paint_cracks(cell, Color("ff7a2a"), 4, 1.0)
		Tiles.SEAL:
			_paint_seal(cell, variant)


func _paint_pebbles(cell: int, kind: int, count: int) -> void:
	for pebble: int in count:
		var x: int = _rng.randi_range(1, 13)
		var y: int = _rng.randi_range(1, 13)
		_dot(cell, x, y, _ramp_color(kind, 0.95))
		_dot(cell, x + 1, y, _ramp_color(kind, 0.8))
		_dot(cell, x, y + 1, _ramp_color(kind, 0.05))
		_dot(cell, x + 1, y + 1, _ramp_color(kind, 0.05))
		_height[y * CELL + x] = 1.0
		_height[(y + 1) * CELL + x] = 0.0


func _paint_nugget(cell: int, colors: Array, cx: int, cy: int) -> void:
	for dy: int in range(-1, 3):
		for dx: int in range(-1, 3):
			var x: int = cx + dx
			var y: int = cy + dy
			if x < 0 or y < 0 or x >= CELL or y >= CELL:
				continue
			var rim: bool = dx == -1 or dy == -1 or dx == 2 or dy == 2
			if rim and (absi(dx) + absi(dy) > 2 or _rng.randf() < 0.45):
				continue
			var shade: int = 0 if rim else (2 if dx + dy < 2 else 1)
			_dot(cell, x, y, Color(str(colors[shade])))
			_height[y * CELL + x] = 0.35 if rim else 0.95
			_glow[y * CELL + x] = 0.0 if rim else 0.35
	_dot(cell, cx, cy, Color(str(colors[3])))
	_glow[clampi(cy, 0, CELL - 1) * CELL + clampi(cx, 0, CELL - 1)] = 1.0


func _paint_round(cell: int, ramp: Array, center: Vector2, radius: float, lift: float) -> void:
	for y: int in CELL:
		for x: int in CELL:
			var offset: Vector2 = Vector2(x, y) - center
			var distance: float = offset.length()
			if distance > radius:
				continue
			var facing: float = clampf(
				0.55 - (offset.x + offset.y * 1.4) / (radius * 2.6), 0.0, 1.0
			)
			var level: float = facing * 0.8 + _rng.randf() * 0.2
			if distance > radius - 1.0:
				level = 0.0
			_dot(cell, x, y, Color(str(ramp[clampi(int(level * 5.0), 0, 4)])))
			_height[y * CELL + x] = lift * (1.0 - distance / radius) + 0.3


func _paint_cracks(cell: int, color: Color, count: int, glow: float) -> void:
	for crack: int in count:
		var x: int = _rng.randi_range(1, 14)
		var y: int = _rng.randi_range(0, 4)
		for step: int in _rng.randi_range(6, 12):
			if x < 0 or x >= CELL or y < 0 or y >= CELL:
				break
			_dot(cell, x, y, color)
			_height[y * CELL + x] = 0.0
			_glow[y * CELL + x] = glow
			y += 1
			x += _rng.randi_range(-1, 1)


func _paint_chest(cell: int) -> void:
	var wood: Color = Color("4a2c1a")
	var trim: Color = Color("e0b43c")
	var gem: Color = Color("7ff5d6")
	for y: int in range(5, 13):
		for x: int in range(3, 13):
			var rim: bool = x == 3 or x == 12 or y == 5 or y == 12 or y == 8
			_dot(cell, x, y, trim if rim else wood)
			_height[y * CELL + x] = 1.0 if rim else 0.8
			_glow[y * CELL + x] = 0.25 if rim else 0.0
	for y: int in range(8, 10):
		for x: int in range(7, 9):
			_dot(cell, x, y, gem)
			_glow[y * CELL + x] = 1.0


func _paint_seal(cell: int, variant: int) -> void:
	for y: int in CELL:
		for x: int in CELL:
			var row: int = y / 8
			var joint: bool = y % 8 == 7 or (x + row * 8 + variant * 4) % 16 == 15
			var level: float = 0.08 if joint else 0.5 + _rng.randf() * 0.3 - float(y % 8) * 0.03
			_dot(cell, x, y, _ramp_color(Tiles.SEAL, level))
			_height[y * CELL + x] = 0.0 if joint else 0.8
	for rivet: Vector2i in [Vector2i(2, 2), Vector2i(12, 2), Vector2i(6, 10)]:
		_dot(cell, rivet.x, rivet.y, Color("8ae8cd"))
		_glow[rivet.y * CELL + rivet.x] = 0.8


func _paint_back(cell: int, layer: int) -> void:
	var kind: int = [Tiles.DIRT, Tiles.SHALE, Tiles.EMBER][layer]
	_paint_rock(cell, kind, layer == 1)


## Writes the height and glow of the cell that was just painted into the normal atlas,
## and for back walls the darkened color.
func _finish(cell: int) -> void:
	var origin: Vector2i = Vector2i((cell % COLUMNS) * CELL, (cell / COLUMNS) * CELL)
	var is_back: bool = cell >= BACK_FIRST
	if is_back:
		var kind: int = [Tiles.DIRT, Tiles.SHALE, Tiles.EMBER][(cell - BACK_FIRST) / VARIANTS]
		for y: int in CELL:
			for x: int in CELL:
				var level: float = _height[y * CELL + x]
				var color: Color = _ramp_color(kind, level * 0.6).darkened(0.38)
				color_image.set_pixel(origin.x + x, origin.y + y, color)
	for y: int in CELL:
		for x: int in CELL:
			var left: float = _height[y * CELL + maxi(x - 1, 0)]
			var right: float = _height[y * CELL + mini(x + 1, CELL - 1)]
			var up: float = _height[maxi(y - 1, 0) * CELL + x]
			var down: float = _height[mini(y + 1, CELL - 1) * CELL + x]
			var strength: float = 0.5 if is_back else 1.0
			var normal: Color = Color(
				clampf(0.5 + (left - right) * strength, 0.0, 1.0),
				clampf(0.5 + (up - down) * strength, 0.0, 1.0),
				1.0,
				_glow[y * CELL + x]
			)
			normal_image.set_pixel(origin.x + x, origin.y + y, normal)


## Rims where rock meets a tunnel, soft shadows where a tunnel meets rock, cracks, ore pile.
func _paint_overlays() -> void:
	for side: int in 4:
		for along: int in CELL:
			for depth: int in 3:
				var at: Vector2i = _side_pixel(side, along, depth)
				var alpha: float = [0.85, 0.5, 0.0][depth]
				var edge: Color = Color(0.02, 0.015, 0.02, alpha)
				if depth == 2:
					edge = Color(1.0, 0.92, 0.8, 0.16 if (along * 7 + side) % 5 != 0 else 0.0)
				if depth == 1 and (along * 5 + side * 3) % 7 == 0:
					edge.a = 0.85
				_put(EDGE_FIRST + side, at, edge)
			for depth: int in 5:
				var at: Vector2i = _side_pixel(side, along, depth)
				_put(SHADE_FIRST + side, at, Color(0.0, 0.0, 0.0, 0.5 - float(depth) * 0.1))
	for stage: int in 3:
		for crack: int in 2 + stage * 2:
			var x: int = _rng.randi_range(2, 13)
			var y: int = _rng.randi_range(1, 6)
			for step: int in _rng.randi_range(4, 6 + stage * 3):
				_put(CRACK_FIRST + stage, Vector2i(x, y), Color(0.02, 0.01, 0.02, 0.9))
				_put(CRACK_FIRST + stage, Vector2i(x + 1, y), Color(1.0, 0.95, 0.85, 0.22))
				y += 1
				x += _rng.randi_range(-1, 1)
	for lump: int in 5:
		var at: Vector2i = Vector2i(3 + lump * 2, 12 - (lump % 2) * 2 - (1 if lump == 2 else 0))
		for dy: int in 3:
			for dx: int in 3:
				var corner: bool = (dx == 0 or dx == 2) and dy == 0
				if not corner:
					var shade: float = 1.0 if dx + dy < 2 else 0.7
					_put(DROP_CELL, at + Vector2i(dx, dy), Color(shade, shade, shade, 1.0))


## Pixel that is depth steps inside the cell from one side: 0 top, 1 right, 2 bottom, 3 left.
func _side_pixel(side: int, along: int, depth: int) -> Vector2i:
	match side:
		0:
			return Vector2i(along, depth)
		1:
			return Vector2i(CELL - 1 - depth, along)
		2:
			return Vector2i(along, CELL - 1 - depth)
	return Vector2i(depth, along)


func _put(cell: int, at: Vector2i, color: Color) -> void:
	if at.x < 0 or at.y < 0 or at.x >= CELL or at.y >= CELL:
		return
	color_image.set_pixel((cell % COLUMNS) * CELL + at.x, (cell / COLUMNS) * CELL + at.y, color)
	var glow: float = 0.0
	normal_image.set_pixel(
		(cell % COLUMNS) * CELL + at.x, (cell / COLUMNS) * CELL + at.y, Color(0.5, 0.5, 1.0, glow)
	)
