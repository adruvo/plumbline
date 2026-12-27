class_name TileAtlas
extends RefCounted
## Paints every tile of the mine in code: a color atlas and a matching atlas with
## normals (RG) and glow (A) for the lighting shader. 28 art pixels per tile, so one art
## pixel is exactly 4 screen pixels at the game's zoom of 7.

const CELL: int = 28
const COLUMNS: int = 16
const ROWS: int = 25
const VARIANTS: int = 4
## Cell index of the first variant of each group.
## Rock behind the tunnels: dirt, shale, the Ember Hall, the Kiln, the Vault, living rock.
const BACKS: PackedInt32Array = [
	Tiles.DIRT, Tiles.SHALE, Tiles.EMBER, Tiles.BASALT, Tiles.FERRITE, Tiles.SINEW
]
const BACK_LAYERS: int = 6
const BACK_FIRST: int = Tiles.COUNT * VARIANTS
const EDGE_FIRST: int = BACK_FIRST + BACK_LAYERS * VARIANTS
## Rims come in VARIANTS shapes for each of the four sides.
const SHADE_FIRST: int = EDGE_FIRST + 4 * VARIANTS
const CRACK_FIRST: int = SHADE_FIRST + 4
const DROP_CELL: int = CRACK_FIRST + 3
## Things on the rock behind the tunnels, BackDecor.KINDS per layer.
const DECOR_FIRST: int = DROP_CELL + 1
## Rounded outer corners of rock toward a tunnel, then the joint between two kinds of rock.
const CORNER_FIRST: int = DECOR_FIRST + BackDecor.SETS * BackDecor.KINDS
const SEAM_FIRST: int = CORNER_FIRST + 4
## A load of gravel on its way down, loose stones without the dirt between them.
const SCREE_CELL: int = SEAM_FIRST + 4
## Ore without the rock around it, for the beds: there the ground of the bed is painted first.
## These ores in VARIANTS shapes, then the chest of a relic and the sac of a gland.
const GEMS: PackedInt32Array = [0, 1, 2, 9, 10, 7, 8]
const GEM_FIRST: int = SCREE_CELL + 1
const CHEST_CELL: int = GEM_FIRST + 7 * VARIANTS
const SAC_CELL: int = CHEST_CELL + 1
## Stones of a heap of gravel that lie across the border of its tile, the same on every
## variant, so a heap has no grid. The rest of the stones lie inside.
const SCREE_RIM: Array[Vector3] = [
	Vector3(0.0, 5.0, 4.6),
	Vector3(0.0, 15.0, 3.6),
	Vector3(0.0, 23.0, 4.8),
	Vector3(6.0, 0.0, 3.8),
	Vector3(15.0, 0.0, 4.8),
	Vector3(23.0, 0.0, 3.4)
]

var color_image: Image
var normal_image: Image

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _height: PackedFloat32Array = PackedFloat32Array()
var _glow: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	rng.seed = 20261212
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
	for back: int in BACKS.size() * VARIANTS:
		_begin()
		_paint_back(BACK_FIRST + back, back / VARIANTS)
		_finish(BACK_FIRST + back)
	_begin()
	for stone: int in 9:
		var at: Vector2 = Vector2(4.5 + float(stone % 3) * 9.0, 4.5 + float(stone / 3) * 9.0)
		at += Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
		BoulderArt.block(self, SCREE_CELL, at, rng.randf_range(4.2, 5.4), 5)
	_finish(SCREE_CELL)
	for gem: int in GEMS.size() * VARIANTS:
		_begin()
		_paint_gems(GEM_FIRST + gem, GEMS[gem / VARIANTS], gem % VARIANTS)
		_finish(GEM_FIRST + gem)
	_begin()
	_paint_chest(CHEST_CELL)
	_finish(CHEST_CELL)
	_begin()
	LivingTiles.sac(self, SAC_CELL)
	_finish(SAC_CELL)
	TileOverlays.paint(self)
	BackDecor.paint(self)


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
		return Color(str(TilePalette.ORE_COLORS[ore][2]))
	if kind == Tiles.GAS:
		return Color("b8d94a")
	if kind == Tiles.RELIC:
		return Color("5fd6b5")
	if kind == Tiles.GRAVEL:
		return Color(str(TilePalette.RAMPS[Tiles.BOULDER][2]))
	var ramp: Array = TilePalette.RAMPS.get(kind, TilePalette.RAMPS[Tiles.DIRT])
	return Color(str(ramp[3]))


static func ore_color(ore: int) -> Color:
	return Color(str(TilePalette.ORE_COLORS[clampi(ore, 0, Tiles.ORE_COUNT - 1)][2]))


func _begin() -> void:
	_height.fill(0.5)
	_glow.fill(0.0)


func _dot(cell: int, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= CELL or y >= CELL:
		return
	color_image.set_pixel((cell % COLUMNS) * CELL + x, (cell / COLUMNS) * CELL + y, color)


## One painted pixel with its height (for the normals) and glow.
func px(cell: int, x: int, y: int, color: Color, height: float, glow: float = 0.0) -> void:
	if x < 0 or y < 0 or x >= CELL or y >= CELL:
		return
	_dot(cell, x, y, color)
	_height[y * CELL + x] = height
	_glow[y * CELL + x] = glow


func ramp_color(kind: int, level: float) -> Color:
	var ramp: Array = TilePalette.RAMPS[kind]
	return Color(str(ramp[clampi(int(level * float(ramp.size())), 0, ramp.size() - 1)]))


## Random values on a grid of n by n steps. The outer ring is the same for every variant
## of a kind and wraps, so any two tiles of one kind join without a seam.
func lattice(kind: int, steps: int) -> PackedFloat32Array:
	var shared: RandomNumberGenerator = RandomNumberGenerator.new()
	shared.seed = kind * 7919 + steps * 31
	var side: int = steps + 1
	var corner: float = shared.randf()
	var across: PackedFloat32Array = PackedFloat32Array()
	var down: PackedFloat32Array = PackedFloat32Array()
	for at: int in side:
		across.append(shared.randf())
		down.append(shared.randf())
	var values: PackedFloat32Array = PackedFloat32Array()
	values.resize(side * side)
	for y: int in side:
		for x: int in side:
			var edge_x: bool = x == 0 or x == steps
			var edge_y: bool = y == 0 or y == steps
			var value: float = rng.randf()
			if edge_x and edge_y:
				value = corner
			elif edge_y:
				value = across[x]
			elif edge_x:
				value = down[y]
			values[y * side + x] = value
	return values


func sample(values: PackedFloat32Array, steps: int, x: int, y: int) -> float:
	var side: int = steps + 1
	var fx: float = (float(x) + 0.5) / float(CELL) * float(steps)
	var fy: float = (float(y) + 0.5) / float(CELL) * float(steps)
	var x0: int = mini(int(fx), steps - 1)
	var y0: int = mini(int(fy), steps - 1)
	var tx: float = smoothstep(0.0, 1.0, fx - float(x0))
	var ty: float = smoothstep(0.0, 1.0, fy - float(y0))
	var top: float = lerpf(values[y0 * side + x0], values[y0 * side + x0 + 1], tx)
	var low: float = lerpf(values[(y0 + 1) * side + x0], values[(y0 + 1) * side + x0 + 1], tx)
	return lerpf(top, low, ty)


## The body of a rock tile. Each material has its own structure: lumpy soil, fissured
## stone, flat shale beds, crystal facets of hard rock.
func paint_rock(cell: int, kind: int, variant: int) -> void:
	var coarse: PackedFloat32Array = lattice(kind, 3)
	var fine: PackedFloat32Array = lattice(kind, 7)
	for y: int in CELL:
		for x: int in CELL:
			var big: float = sample(coarse, 3, x, y)
			var small: float = sample(fine, 7, x, y)
			var level: float = big * 0.55 + small * 0.33 + rng.randf() * 0.12
			match kind:
				Tiles.STONE, Tiles.BEDROCK:
					# Contour lines of the noise read as fissures between blocks.
					if absf(big - 0.5) < 0.035 or absf(small - 0.42) < 0.02:
						level *= 0.3
					else:
						level = level * 0.7 + 0.2
				Tiles.SHALE:
					level = _shale_level(x, y, variant, small)
				Tiles.FERRITE, Tiles.STEELROCK, Tiles.MAGNET:
					level = VaultTiles.slab_level(kind, x, y, variant, small)
				Tiles.BONE, Tiles.SINEW, Tiles.MARROW, Tiles.CAUL:
					level = LivingTiles.level(kind, x, y, variant, big, small)
				Tiles.FLESH, Tiles.GILL, Tiles.NERVE, Tiles.COMB, Tiles.WOUND:
					level = LivingTiles.level(kind, x, y, variant, big, small)
				Tiles.CLAY, Tiles.CHALK, Tiles.SAND, Tiles.COAL, Tiles.HUMUS, Tiles.MOSS, Tiles.SKIN:
					level = SoilTiles.level(kind, x, y, variant, big, small)
				Tiles.HARDROCK, Tiles.OBSIDIAN:
					level = _facet_level(x, y, variant, small)
				Tiles.BASALT:
					level = _column_level(x, y, variant, small)
				Tiles.EMBER:
					level *= 0.8
			_height[y * CELL + x] = level
			_dot(cell, x, y, ramp_color(kind, level * 0.9))


## Flat beds four pixels thick with dark joints and a few vertical breaks.
func _shale_level(x: int, y: int, variant: int, small: float) -> float:
	var bed: int = y / 4
	var tone: float = float((bed * 37 + 11) % 7) / 6.0
	var level: float = 0.3 + tone * 0.42 + small * 0.22
	if y % 4 == 3:
		return level * 0.35
	if y % 4 == 0:
		level += 0.1
	if (x + bed * 9 + variant * 5) % 14 == 0:
		return level * 0.4
	return level


## Basalt columns: upright, seven pixels wide, each broken at its own height.
func _column_level(x: int, y: int, variant: int, small: float) -> float:
	var column: int = x / 7
	var across: int = x % 7
	var tone: float = float((column * 31 + variant * 13) % 5) / 4.0
	var cut: int = (column * 11 + variant * 9 + 5) % CELL
	if across == 6:
		return 0.1
	if y == cut:
		return 0.14
	var level: float = 0.28 + tone * 0.2 + small * 0.34
	if across == 0 or y == cut + 1:
		level += 0.26
	return level


## Crystal facets on two diagonals. The lines repeat every 7 pixels, so they tile.
func _facet_level(x: int, y: int, variant: int, small: float) -> float:
	var rising: int = (x + y) / 7
	var falling: int = (x - y + CELL) / 7
	var tone: float = float(absi(rising * 53 + falling * 29 + variant * 17) % 9) / 8.0
	if (x + y) % 7 == 0 or (x - y + CELL) % 7 == 0:
		return 0.12
	if (x + y) % 7 == 1:
		return 0.95
	return 0.25 + tone * 0.5 + small * 0.2


func _paint_kind(kind: int, variant: int) -> void:
	var cell: int = kind * VARIANTS + variant
	var ore: int = Tiles.ore_index(kind)
	if ore >= 0:
		paint_rock(cell, TilePalette.ORE_HOSTS[ore], variant)
		_paint_gems(cell, ore, variant)
		return
	match kind:
		Tiles.DIRT, Tiles.STONE, Tiles.HARDROCK, Tiles.SHALE, Tiles.BASALT, Tiles.OBSIDIAN:
			paint_rock(cell, kind, variant)
			if kind == Tiles.DIRT or kind == Tiles.STONE:
				_paint_pebbles(cell, kind, 4 if kind == Tiles.DIRT else 2)
		Tiles.BEDROCK:
			paint_rock(cell, kind, variant)
			for at: int in CELL * CELL:
				var x: int = at % CELL
				var y: int = at / CELL
				if (x + y * 2 + variant * 3) % 9 == 0:
					px(cell, x, y, ramp_color(kind, 0.0), 0.1)
		Tiles.BOULDER:
			BoulderArt.block(self, cell, Vector2(13.5, 13.8), 13.0, 7 + variant % 2)
		Tiles.GRAVEL:
			_paint_scree(cell, variant)
		Tiles.GAS:
			paint_rock(cell, Tiles.SHALE, variant)
			_paint_cracks(cell, Color("b8d94a"), 4, 0.9)
		Tiles.RELIC:
			paint_rock(cell, Tiles.STONE, variant)
			_paint_chest(cell)
		Tiles.EMBER:
			paint_rock(cell, kind, variant)
			_paint_cracks(cell, Color("ff7a2a"), 5, 1.0)
		Tiles.SEAL:
			paint_seal(cell, variant, Tiles.SEAL, Color("8ae8cd"))
		Tiles.GATE:
			paint_seal(cell, variant, Tiles.GATE, Color("ff9a3d"))
		Tiles.HOTROCK:
			paint_rock(cell, Tiles.BASALT, variant)
			_paint_embers(cell)
		Tiles.SLAG:
			paint_rock(cell, kind, variant)
			for bubble: int in 4:
				var spot: Vector2 = Vector2(rng.randi_range(4, 23), rng.randi_range(4, 23))
				paint_round(cell, TilePalette.RAMPS[kind], spot, rng.randf_range(2.0, 3.6), 0.7)
		Tiles.VENT:
			paint_rock(cell, Tiles.BASALT, variant)
			_paint_vent(cell)
		Tiles.TIMBER:
			_paint_planks(cell, variant)
		Tiles.CRYSTAL:
			paint_rock(cell, Tiles.HARDROCK, variant)
			for shard: int in 5:
				_paint_shard(cell, shard, variant)
		Tiles.MAGMA:
			paint_rock(cell, Tiles.BASALT, variant)
			_paint_magma(cell)
		_:
			if kind >= Tiles.CLAY and kind < Tiles.FLESH:
				SoilTiles.paint(self, cell, kind, variant)
			elif kind >= Tiles.BONE:
				LivingTiles.paint(self, cell, kind, variant)
			else:
				VaultTiles.paint(self, cell, kind, variant)


## A few big gems in dark sockets read from far away, many small ones were only noise.
func _paint_gems(cell: int, ore: int, variant: int) -> void:
	var turn: float = float(variant) * 1.7 + float(ore)
	for nugget: int in 3:
		var way: Vector2 = Vector2.from_angle(turn + float(nugget) * TAU / 3.0)
		var at: Vector2i = Vector2i((Vector2(13.5, 13.5) + way * 7.4).round())
		var colors: Array = TilePalette.ORE_COLORS[ore]
		BoulderArt.gem(self, cell, colors, at, 4 if nugget == variant % 3 else 3)


## A heap of rubble: dirt with stones of all sizes in it, some of them across the border.
func _paint_scree(cell: int, variant: int) -> void:
	paint_rock(cell, Tiles.BEDROCK, variant)
	for at: int in CELL * CELL:
		var shade: float = 0.55 + 0.45 * _height[at]
		_dot(cell, at % CELL, at / CELL, Color(0.27 * shade, 0.25 * shade, 0.26 * shade))
		_height[at] *= 0.3
	var side: float = float(CELL)
	for stone: Vector3 in SCREE_RIM:
		var at: Vector2 = Vector2(stone.x, stone.y)
		var far: Vector2 = at + (Vector2(side, 0.0) if stone.x == 0.0 else Vector2(0.0, side))
		for place: Vector2 in [at, far]:
			# The same roll on both sides of the border, or the two halves do not fit.
			var before: int = rng.state
			rng.seed = int(stone.x * 7.0 + stone.y * 131.0)
			BoulderArt.block(self, cell, place, stone.z, 5)
			rng.state = before
	for stone: int in 4:
		var turn: Vector2 = Vector2.from_angle(float(stone) * TAU / 4.0 + float(variant) * 0.7)
		var at: Vector2 = Vector2(14.0, 14.0) + turn * rng.randf_range(4.6, 6.6)
		BoulderArt.block(self, cell, at, rng.randf_range(3.0, 5.6), 5)


func _paint_pebbles(cell: int, kind: int, count: int) -> void:
	for pebble: int in count:
		var x: int = rng.randi_range(2, 22)
		var y: int = rng.randi_range(2, 23)
		var wide: int = rng.randi_range(2, 4)
		for dx: int in wide:
			px(cell, x + dx, y, ramp_color(kind, 0.98), 1.0)
			px(cell, x + dx, y + 1, ramp_color(kind, 0.7), 0.8)
			px(cell, x + dx, y + 2, ramp_color(kind, 0.02), 0.0)


func paint_round(cell: int, ramp: Array, center: Vector2, radius: float, lift: float) -> void:
	for y: int in CELL:
		for x: int in CELL:
			var offset: Vector2 = Vector2(x, y) - center
			var distance: float = offset.length()
			if distance > radius:
				continue
			var facing: float = clampf(
				0.55 - (offset.x + offset.y * 1.4) / (radius * 2.6), 0.0, 1.0
			)
			var level: float = facing * 0.8 + rng.randf() * 0.2
			if distance > radius - 1.4:
				level = 0.0
			_dot(cell, x, y, Color(str(ramp[clampi(int(level * 5.0), 0, 4)])))
			_height[y * CELL + x] = lift * (1.0 - distance / radius) + 0.3


func _paint_cracks(cell: int, color: Color, count: int, glow: float) -> void:
	for crack: int in count:
		var x: int = rng.randi_range(2, 25)
		var y: int = rng.randi_range(0, 8)
		for step: int in rng.randi_range(10, 20):
			px(cell, x, y, color, 0.0, glow)
			px(cell, x + 1, y, color.darkened(0.35), 0.0, glow * 0.6)
			y += 1
			x += rng.randi_range(-1, 1)


func _paint_chest(cell: int) -> void:
	var wood: Color = Color("5a3420")
	var wood_dark: Color = Color("3a2014")
	var trim: Color = Color("e0b43c")
	var gem: Color = Color("7ff5d6")
	for y: int in range(9, 23):
		for x: int in range(5, 23):
			var rim: bool = x <= 6 or x >= 21 or y <= 10 or y >= 21 or y == 14 or y == 15
			var plank: Color = wood_dark if x % 4 == 0 else wood
			px(cell, x, y, trim if rim else plank, 1.0 if rim else 0.8, 0.25 if rim else 0.0)
	for y: int in range(13, 17):
		for x: int in range(12, 16):
			px(cell, x, y, gem, 1.0, 1.0)
	px(cell, 12, 13, Color.WHITE, 1.0, 1.0)


## Seams of glowing rock between dark plates, hottest along the noise contours.
func _paint_embers(cell: int) -> void:
	var field: PackedFloat32Array = lattice(Tiles.HOTROCK, 4)
	for y: int in CELL:
		for x: int in CELL:
			var gap: float = absf(sample(field, 4, x, y) - 0.5)
			if gap < 0.13:
				var level: float = 1.0 - gap / 0.13
				px(cell, x, y, ramp_color(Tiles.HOTROCK, 0.2 + level * 0.8), 0.15, level)


## A mineral crust around a dark throat.
func _paint_vent(cell: int) -> void:
	for y: int in CELL:
		for x: int in CELL:
			var reach: float = Vector2(float(x) - 13.5, float(y) - 13.5).length()
			reach += rng.randf_range(-0.6, 0.6)
			if reach > 11.0:
				continue
			if reach < 4.5:
				px(cell, x, y, Color("0c0808"), 0.0)
				continue
			var level: float = 1.0 - absf(reach - 7.5) / 4.0
			px(cell, x, y, ramp_color(Tiles.VENT, 0.35 + level * 0.6), level, 0.15)


func _paint_planks(cell: int, variant: int) -> void:
	for y: int in CELL:
		for x: int in CELL:
			var board: int = y / 7
			var row: int = y % 7
			var seam: bool = row == 6 or (x + board * 11 + variant * 5) % 28 == 0
			var grain: float = sin(float(x) * 0.55 + float(board * 3) + sin(float(y)) * 1.4)
			var level: float = 0.5 + grain * 0.13 + rng.randf() * 0.12
			if row == 0:
				level += 0.22
			if seam:
				level = 0.04
			px(cell, x, y, ramp_color(Tiles.TIMBER, level), 0.1 if seam else 0.7)
	for nail: Vector2i in [Vector2i(3, 3), Vector2i(24, 10), Vector2i(3, 17), Vector2i(24, 24)]:
		px(cell, nail.x, nail.y, Color("c3ccd6"), 1.0, 0.1)


## A leaning crystal with a bright and a dark face.
func _paint_shard(cell: int, shard: int, variant: int) -> void:
	var foot: Vector2 = Vector2(3.0 + float(shard) * 5.4, 27.0)
	var height: float = 13.0 + float((shard * 7 + variant * 5) % 13)
	var lean: float = float((shard * 3 + variant) % 5 - 2) * 0.16
	for step: int in int(height):
		var t: float = float(step) / height
		var half: float = 3.2 * minf((1.0 - t) * 2.6, 1.0)
		var middle: float = foot.x + lean * float(step)
		for dx: int in range(-int(half), int(half) + 1):
			var level: float = 0.78 if dx < 0 else 0.42
			if dx == 0 or t > 0.93:
				level = 0.97
			var color: Color = ramp_color(Tiles.CRYSTAL, level)
			px(cell, roundi(middle) + dx, int(foot.y) - step, color, 0.9, 0.35 + 0.4 * level)


## A crust that holds a core of liquid rock.
func _paint_magma(cell: int) -> void:
	for y: int in CELL:
		for x: int in CELL:
			var reach: float = Vector2(float(x) - 13.5, float(y) - 13.5).length()
			reach += rng.randf_range(-0.9, 0.9)
			if reach > 9.5:
				continue
			var level: float = clampf(1.05 - reach / 10.0, 0.1, 0.99)
			px(cell, x, y, ramp_color(Tiles.MAGMA, level), level, clampf(level + 0.3, 0.0, 1.0))
	_paint_cracks(cell, Color("ff9a3d"), 3, 1.0)


func paint_seal(cell: int, variant: int, kind: int, rivets: Color) -> void:
	for y: int in CELL:
		for x: int in CELL:
			var row: int = y / 14
			var joint: bool = y % 14 >= 12 or (x + row * 14 + variant * 7) % 28 >= 26
			var level: float = 0.08 if joint else 0.5 + rng.randf() * 0.3 - float(y % 14) * 0.02
			px(cell, x, y, ramp_color(kind, level), 0.0 if joint else 0.8)
	for rivet: Vector2i in [Vector2i(4, 4), Vector2i(21, 4), Vector2i(11, 18)]:
		for at: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			px(cell, rivet.x + at.x, rivet.y + at.y, rivets, 1.0, 0.8)


func _paint_back(cell: int, layer: int) -> void:
	paint_rock(cell, BACKS[layer], cell % VARIANTS)


## Writes the height and glow of the cell that was just painted into the normal atlas,
## and for back walls the darkened color with a few drill gouges.
func _finish(cell: int) -> void:
	var origin: Vector2i = Vector2i((cell % COLUMNS) * CELL, (cell / COLUMNS) * CELL)
	var is_back: bool = cell >= BACK_FIRST and cell < EDGE_FIRST
	if is_back:
		for y: int in CELL:
			for x: int in CELL:
				var level: float = _height[y * CELL + x]
				if (x * 3 + y * 5 + cell * 7) % 61 < 2 or (x * 3 + y * 5 + cell * 7) % 61 == 9:
					level *= 0.3
					_height[y * CELL + x] = level
				# Dark, and of the hue the rock in front does not have: a tunnel never reads as solid.
				var hue: Color = TilePalette.BACK_HUES[(cell - BACK_FIRST) / VARIANTS]
				var color: Color = hue * (0.62 + 0.62 * floorf(level * 5.0) / 5.0)
				color.a = 1.0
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


## One pixel of an overlay: flat, without a height of its own.
func put(cell: int, at: Vector2i, color: Color) -> void:
	if at.x < 0 or at.y < 0 or at.x >= CELL or at.y >= CELL:
		return
	color_image.set_pixel((cell % COLUMNS) * CELL + at.x, (cell / COLUMNS) * CELL + at.y, color)
	normal_image.set_pixel(
		(cell % COLUMNS) * CELL + at.x, (cell / COLUMNS) * CELL + at.y, Color(0.5, 0.5, 1.0, 0.0)
	)


## One pixel of a picture on the back wall: flat, with a glow of its own.
func put_glow(cell: int, at: Vector2i, color: Color, glow: float) -> void:
	if at.x < 0 or at.y < 0 or at.x >= CELL or at.y >= CELL:
		return
	color_image.set_pixel((cell % COLUMNS) * CELL + at.x, (cell / COLUMNS) * CELL + at.y, color)
	normal_image.set_pixel(
		(cell % COLUMNS) * CELL + at.x, (cell / COLUMNS) * CELL + at.y, Color(0.5, 0.5, 1.0, glow)
	)
