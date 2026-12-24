class_name MineWater
extends Node2D
## The water of flooded rooms: one body with a skin that swells and runs down to an open side,
## light that plays on its ground, and threads where it falls. The sim knows only full cells;
## this shows them as a liquid. Shaded in painted pixels like everything else.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const REACH: Vector2i = Vector2i(16, 12)
## How far under the upper edge of its cell the skin lies, and how low it runs at an open side.
const LEVEL: float = 4.5
const LOW: float = 13.5
## Water that nothing holds back lies flat on the ground instead of standing there like a hill.
const PUDDLE: float = 11.0
## Strips a cell of the surface is cut into, each four painted pixels wide.
const STRIPS: int = 7
## Cells down to the color of the deep.
const DEEP: int = 5
## How far to both sides a cell looks for open water over its room, and how often while it flows.
const ASIDE: int = 8
const LOOK_AGAIN: float = 0.12
const AROUND: Array[Vector2i] = [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, Vector2i(-1, -1)]
const FOAM: Color = Color("d8f7ff")
const THREAD: Color = Color("8fdcf4")

const CODE: String = """
shader_type canvas_item;
uniform float clock = 0.0;
uniform float calm = 0.0;
const float PIXEL = 16.0 / 28.0;
varying vec2 spot;

void vertex() {
	spot = VERTEX;
}

// Threads of light that swim over the ground: where two waves meet they are bright.
float play(vec2 p) {
	float a = sin(p.x * 0.33 + sin(p.y * 0.21 + clock * 0.9) * 1.7 + clock * 0.5);
	float b = sin(p.y * 0.41 - p.x * 0.17 + sin(p.x * 0.16 - clock * 0.7) * 1.9);
	return 1.0 - abs(a + b) * 0.5;
}

void fragment() {
	// COLOR: how much light falls here, how deep it is, the third is not used.
	float light = COLOR.r;
	float deep = COLOR.g;
	vec2 p = floor(spot / PIXEL) * PIXEL;
	vec3 high = vec3(0.12, 0.42, 0.50);
	vec3 low = vec3(0.03, 0.12, 0.24);
	// In steps with a woven edge between them, as a painter with few colors would do it.
	vec2 cell = mod(floor(spot / PIXEL), 2.0);
	float weave = (cell.x + cell.y == 1.0) ? 0.5 : 0.0;
	float tone = floor(deep * 6.0 + weave) / 6.0;
	vec3 color = mix(high, low, clamp(tone, 0.0, 1.0));
	float net = step(0.955, play(p)) * max(1.0 - deep * 2.2, 0.0);
	color += vec3(0.10, 0.26, 0.25) * net * light * (1.0 - calm);
	color *= 0.30 + 0.85 * light;
	COLOR = vec4(color, mix(0.62, 0.86, deep));
}
"""

static var _shader: Shader

var sim: MineSim
var view: MineView
var clock: float = 0.0

var _material: ShaderMaterial
## Skin and threads, over the shaded body.
var _skin: Node2D = Node2D.new()
## Top of every strip of the surface: x, y, width, light.
var _strips: PackedVector4Array = PackedVector4Array()
## Rows of water over a cell, kept while nothing flows.
var _depths: Dictionary[int, float] = {}
## Cells of the surface, and whether their water has an open end, kept as long.
var _loose: Dictionary[int, bool] = {}
var _depths_of: Vector2i = Vector2i.ZERO
var _depths_until: float = 0.0
## The shaded body, four points and colors for every piece.
var _points: PackedVector2Array = PackedVector2Array()
var _shades: PackedColorArray = PackedColorArray()
## Light and depth of every corner of a cell, asked for by up to four cells in a frame.
var _corners: Dictionary[Vector2i, Color] = {}
var _falls: PackedVector3Array = PackedVector3Array()


func _init() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	_material = ShaderMaterial.new()
	_material.shader = _shader
	material = _material
	_skin.draw.connect(_draw_skin)
	add_child(_skin)


## The height of the skin at a border between two cells, from the upper edge of the row.
## own and other: LEVEL for a surface, 0 for a cell full to its roof, below 0 for rock and
## INF for open air.
static func meet(own: float, other: float) -> float:
	if other < 0.0:
		return own
	if is_inf(other):
		return LOW if own > 0.0 else own
	return (own + other) * 0.5 if other > 0.0 else 0.0


func show_at(time: float) -> void:
	clock = time
	if sim == null or (sim.water.is_empty() and _strips.is_empty() and _falls.is_empty()):
		return
	_material.set_shader_parameter("clock", clock)
	_material.set_shader_parameter("calm", 1.0 if Juice.simple_effects else 0.0)
	# Every second frame is enough for a slow swell.
	if Engine.get_process_frames() % 2 == 0:
		queue_redraw()
		_skin.queue_redraw()


func _draw() -> void:
	_strips.clear()
	_falls.clear()
	_points.clear()
	_shades.clear()
	_corners.clear()
	if sim == null or view == null or sim.water.is_empty():
		return
	_forget_depths()
	var middle: Vector2i = Vector2i((view.camera / CELL).floor())
	for key: int in sim.water:
		var column: int = key % MineWorld.WIDTH
		var row: int = key / MineWorld.WIDTH
		if absi(column - middle.x) <= REACH.x and absi(row - middle.y) <= REACH.y:
			_add_cell(Vector2i(column, row))
	if _points.is_empty():
		return
	# All of it in one call: four points make a piece of two triangles.
	var order: PackedInt32Array = PackedInt32Array()
	for first: int in range(0, _points.size(), 4):
		order.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), order, _points, _shades)


func _add_cell(cell: Vector2i) -> void:
	var at: Vector2 = Vector2(cell) * CELL
	if not sim.world.is_solid(cell.x, cell.y + 1) and not _is_water(cell + Vector2i.DOWN):
		_falls.append(Vector3(at.x, at.y, _light(cell)))
		return
	var shades: Array[Color] = [
		_corner(cell),
		_corner(cell + Vector2i(1, 0)),
		_corner(cell + Vector2i(1, 1)),
		_corner(cell + Vector2i(0, 1))
	]
	var own: float = _level(cell)
	if own <= 0.0:
		_add_piece(at, Vector2(CELL, 0.0), shades)
		return
	var left: float = meet(own, _level(cell + Vector2i.LEFT))
	var right: float = meet(own, _level(cell + Vector2i.RIGHT))
	var wide: float = CELL / float(STRIPS)
	var light: float = _light(cell)
	for strip: int in STRIPS:
		var share: float = (float(strip) + 0.5) / float(STRIPS)
		# From the left border over the middle to the right border, without a corner.
		var top: float = (
			lerpf(left, own, smoothstep(0.0, 0.5, share))
			if share < 0.5
			else lerpf(own, right, smoothstep(0.5, 1.0, share))
		)
		var x: float = at.x + float(strip) * wide
		top += sin(clock * 1.9 + x * 0.21) * 0.7 + sin(clock * 3.1 - x * 0.37) * 0.45
		top = roundf(clampf(top, 1.0, CELL - 1.0) / ART) * ART
		var from: float = float(strip) / float(STRIPS)
		var to: float = float(strip + 1) / float(STRIPS)
		var part: Array[Color] = [
			shades[0].lerp(shades[1], from),
			shades[0].lerp(shades[1], to),
			shades[3].lerp(shades[2], to),
			shades[3].lerp(shades[2], from)
		]
		_add_piece(Vector2(x, at.y), Vector2(wide, top), part)
		_strips.append(Vector4(x, at.y + top, wide, light))


## A piece of a cell, size.x wide, from size.y under the upper edge of the row to the lower.
func _add_piece(at: Vector2, size: Vector2, shades: Array[Color]) -> void:
	_points.append(at + Vector2(0.0, size.y))
	_points.append(at + Vector2(size.x, size.y))
	_points.append(at + Vector2(size.x, CELL))
	_points.append(at + Vector2(0.0, CELL))
	for shade: Color in shades:
		_shades.append(shade)


func _draw_skin() -> void:
	for strip: Vector4 in _strips:
		var lit: float = 0.35 + 0.65 * strip.w
		_skin.draw_rect(Rect2(strip.x, strip.y, strip.z, ART), FOAM * Color(lit, lit, lit))
		_skin.draw_rect(
			Rect2(strip.x, strip.y + ART, strip.z, ART), THREAD * Color(lit, lit, lit, 0.6)
		)
	for fall: Vector3 in _falls:
		_draw_fall(Vector2(fall.x, fall.y), 0.35 + 0.65 * fall.z)


## Water on its way down: threads with bright drops in them.
func _draw_fall(at: Vector2, lit: float) -> void:
	for thread: int in 6:
		var x: float = 1.5 + float(thread) * 2.4
		var tone: Color = THREAD if thread % 2 == 0 else Color("3f9cbd")
		_skin.draw_rect(
			Rect2(at + Vector2(x, 0.0), Vector2(ART * 3.0, CELL)), tone * Color(lit, lit, lit, 0.55)
		)
		var shift: float = clock * (62.0 + float(thread % 3) * 9.0) + float(thread) * 5.0
		var y: float = floorf(fposmod(shift, CELL - 4.0) / ART) * ART
		_skin.draw_rect(
			Rect2(at + Vector2(x, y), Vector2(ART * 2.0, 4.0)), FOAM * Color(lit, lit, lit)
		)


func _is_water(cell: Vector2i) -> bool:
	return MineWorld.in_grid(cell.x, cell.y) and sim.water.has(MineWorld.index(cell.x, cell.y))


## See meet().
func _level(cell: Vector2i) -> float:
	if sim.world.is_solid(cell.x, cell.y):
		return -1.0
	if not _is_water(cell):
		return INF
	var above: Vector2i = cell + Vector2i.UP
	if _is_water(above):
		return 0.0
	if _runs_out(cell):
		return PUDDLE
	return 0.0 if sim.world.is_solid(above.x, above.y) else LEVEL


## True when the water around this cell, the row of it on one ground, has an open end: no rock
## and no deeper water holds it there.
func _runs_out(cell: Vector2i) -> bool:
	var key: int = MineWorld.index(cell.x, cell.y)
	if not _loose.has(key):
		var ends: Array[Vector2i] = [cell, cell]
		var is_loose: bool = false
		for side: int in 2:
			var step: Vector2i = Vector2i(side * 2 - 1, 0)
			while _is_water(ends[side]) and not _is_water(ends[side] + Vector2i.UP):
				ends[side] += step
			var open: bool = not sim.world.is_solid(ends[side].x, ends[side].y)
			is_loose = is_loose or (open and not _is_water(ends[side]))
		for x: int in range(ends[0].x + 1, ends[1].x):
			_loose[MineWorld.index(x, cell.y)] = is_loose
	return _loose[key]


## The upper left corner of a cell as the shader wants it: the brightest light of the four cells
## around it in red, how deep it lies (the mean of the water around it) in green.
func _corner(corner: Vector2i) -> Color:
	if _corners.has(corner):
		return _corners[corner]
	var light: float = 0.0
	var sum: float = 0.0
	var count: int = 0
	for side: Vector2i in AROUND:
		var cell: Vector2i = corner + side
		light = maxf(light, _light(cell))
		if not _is_water(cell):
			continue
		var key: int = MineWorld.index(cell.x, cell.y)
		if not _depths.has(key):
			_depths[key] = _depth(cell)
		sum += _depths[key] + (1.0 if side.y < 0 else 0.0)
		count += 1
	var deep: float = clampf(sum / float(maxi(count, 1)) / float(DEEP), 0.0, 1.0)
	var shade: Color = Color(light, deep, 0.0)
	_corners[corner] = shade
	return shade


## Rows of water over a cell. Under a roof of rock its neighbors in the same row know better.
func _depth(cell: Vector2i) -> float:
	var rows: int = _rows_over(cell)
	for step: int in [-1, 1]:
		for away: int in range(1, ASIDE):
			var next: Vector2i = cell + Vector2i(step * away, 0)
			if rows >= DEEP or not _is_water(next):
				break
			rows = maxi(rows, _rows_over(next))
	return float(rows)


func _forget_depths() -> void:
	var now: Vector2i = Vector2i(sim.world.changes, sim.water.size())
	if now == _depths_of and (sim.water_rest.z >= 2 or clock < _depths_until):
		return
	_depths_of = now
	_depths_until = clock + LOOK_AGAIN
	_depths.clear()
	_loose.clear()


## Rows of water over this one, up to DEEP.
func _rows_over(cell: Vector2i) -> int:
	var rows: int = 0
	while rows < DEEP and _is_water(cell - Vector2i(0, rows + 1)):
		rows += 1
	return rows


func _light(cell: Vector2i) -> float:
	if not MineWorld.in_grid(cell.x, cell.y):
		return 0.0
	var key: int = MineWorld.index(cell.x, cell.y)
	var lit: float = float(sim.light.lit[key]) / 255.0
	return clampf(lit + (0.4 if sim.light.explored[key] == 1 else 0.0), 0.0, 1.0)
