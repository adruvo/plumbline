class_name MineView
extends Node2D
## The mine on screen: tile chunks with the lamp lighting shader, the surface, the cable,
## the miner and effects. Reads a MineSim, never changes it. Used by the game and by the
## menu backdrop.

const CELL: float = 16.0
const MARGIN_TILES: int = 16
const LIGHT_SPEED: float = 7.0
const LIGHT_WINDOW: int = 18
const SHADER_CODE: String = """
shader_type canvas_item;
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform sampler2D normal_tex : filter_nearest, repeat_disable;
uniform vec2 grid_size = vec2(31.0, 68.0);
uniform vec2 lamp_pos = vec2(0.0);
uniform vec2 lamp_dir = vec2(0.0, 1.0);
uniform float clock = 0.0;
uniform float glow_boost = 1.0;
varying vec2 world_px;

void vertex() {
	world_px = VERTEX;
}

void fragment() {
	vec2 px = floor(world_px) + 0.5;
	vec2 tile = px / 16.0;
	vec3 light = texture(light_tex, (tile) / grid_size).rgb;
	vec4 albedo = COLOR;
	vec4 shape = texture(normal_tex, UV);
	vec3 normal = normalize(vec3(shape.rg * 2.0 - 1.0, 0.55));
	vec2 to_lamp = lamp_pos - px;
	vec3 lamp_ray = normalize(vec3(to_lamp / 16.0, 1.1));
	float facing = clamp(dot(normal, lamp_ray), 0.0, 1.0);
	float ahead = dot(normalize(-to_lamp + vec2(0.001)), lamp_dir);
	float cone = mix(0.55, 1.0, smoothstep(-0.35, 0.75, ahead));
	float near = smoothstep(40.0, 4.0, length(to_lamp));
	float lamp = light.r * max(cone, near);
	float sky = clamp(1.0 - tile.y / 2.6, 0.0, 1.0) * 0.55;
	float seen = max(light.g, sky);
	vec3 ambient = vec3(0.36, 0.36, 0.46) * seen + vec3(0.42, 0.33, 0.36) * sky;
	ambient += vec3(0.035, 0.03, 0.045);
	vec3 warm = vec3(1.0, 0.80, 0.52);
	vec3 color = albedo.rgb * (ambient + warm * lamp * (0.95 + 1.9 * facing));
	float seed = dot(floor(world_px), vec2(12.9898, 78.233)) + floor(clock * 4.0) * 3.7;
	float spark = fract(sin(seed) * 43758.5453);
	float twinkle = 0.55 + 0.45 * sin(clock * 3.0 + px.x * 0.7 + px.y * 1.3);
	twinkle += step(0.9, spark) * 1.5;
	float reveal = max(seen, light.b);
	color += albedo.rgb * shape.a * reveal * glow_boost * (0.22 + 0.5 * twinkle * (0.35 + lamp));
	COLOR = vec4(color, albedo.a);
}
"""

static var _atlas_texture: ImageTexture
static var _normal_texture: ImageTexture

var sim: MineSim
var zoom: float = 4.0
var camera: Vector2 = Vector2.ZERO
var shake_offset: Vector2 = Vector2.ZERO
## Shifts what the camera looks at, in tiles (the menu keeps the miner off center).
var focus_offset: Vector2 = Vector2(0.0, 1.5)
## How many tiles of sky the camera may show above the ground.
var sky_tiles: float = 9.0
## Fraction of the current tick that has passed, for drawing between ticks.
var alpha: float = 0.0
var actors: MineActors
var fx: MineFx

var _material: ShaderMaterial
var _chunks: Dictionary[Vector2i, MineChunk] = {}
var _chunk_root: Node2D
var _surface: SurfaceView
var _light_image: Image
var _light_texture: ImageTexture
var _light_bytes: PackedByteArray = PackedByteArray()
var _shown_lit: PackedFloat32Array = PackedFloat32Array()
var _shown_seen: PackedFloat32Array = PackedFloat32Array()
var _clock: float = 0.0
var _camera_ready: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_atlas()
	var shader: Shader = Shader.new()
	shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter("normal_tex", _normal_texture)
	var size: int = MineWorld.WIDTH * MineWorld.HEIGHT
	_light_bytes.resize(size * 3)
	_shown_lit.resize(size)
	_shown_seen.resize(size)
	_light_image = Image.create_from_data(
		MineWorld.WIDTH, MineWorld.HEIGHT, false, Image.FORMAT_RGB8, _light_bytes
	)
	_light_texture = ImageTexture.create_from_image(_light_image)
	_material.set_shader_parameter("light_tex", _light_texture)
	_material.set_shader_parameter("grid_size", Vector2(MineWorld.WIDTH, MineWorld.HEIGHT))
	_surface = SurfaceView.new()
	add_child(_surface)
	_chunk_root = Node2D.new()
	_chunk_root.material = _material
	add_child(_chunk_root)
	actors = MineActors.new()
	add_child(actors)
	fx = MineFx.new()
	add_child(fx)


static func atlas_texture() -> ImageTexture:
	_ensure_atlas()
	return _atlas_texture


static func _ensure_atlas() -> void:
	if _atlas_texture != null:
		return
	var atlas: TileAtlas = TileAtlas.new()
	_atlas_texture = ImageTexture.create_from_image(atlas.color_image)
	_normal_texture = ImageTexture.create_from_image(atlas.normal_image)


## Shows a (new) sim. Rebuilds every chunk.
func bind(mine: MineSim) -> void:
	sim = mine
	for chunk: MineChunk in _chunks.values():
		chunk.queue_free()
	_chunks.clear()
	var first: int = -MARGIN_TILES / MineChunk.SIZE
	var last_x: int = (MineWorld.WIDTH + MARGIN_TILES) / MineChunk.SIZE
	var last_y: int = (MineWorld.HEIGHT + 8) / MineChunk.SIZE
	for chunk_y: int in range(0, last_y + 1):
		for chunk_x: int in range(first, last_x + 1):
			var chunk: MineChunk = MineChunk.new()
			chunk.sim = sim
			chunk.atlas = _atlas_texture
			chunk.origin = Vector2i(chunk_x, chunk_y) * MineChunk.SIZE
			chunk.use_parent_material = true
			_chunk_root.add_child(chunk)
			_chunks[Vector2i(chunk_x, chunk_y)] = chunk
	actors.sim = sim
	actors.view = self
	_surface.sim = sim
	sim.dirty_cells.clear()
	_shown_lit.fill(0.0)
	_shown_seen.fill(0.0)
	for at: int in _shown_seen.size():
		_shown_seen[at] = float(sim.light.explored[at])
	_camera_ready = false
	_update_light(1.0, true)


## Where the miner is drawn, in tile units (cell centers are n + 0.5).
func miner_position() -> Vector2:
	if sim == null:
		return Vector2.ZERO
	var progress: float = sim.move_progress()
	if sim.move_left > 0:
		progress = minf(progress + alpha / float(maxi(sim.move_total, 1)), 1.0)
	return Vector2(sim.prev_cell).lerp(Vector2(sim.cell), progress) + Vector2(0.5, 0.5)


## Position on screen (in the parent's space) of a point given in tile units.
func to_screen(tile_point: Vector2) -> Vector2:
	return position + tile_point * CELL * zoom


## Call every frame: follows the miner, updates light and redraws changed chunks.
func update_view(delta: float, screen_size: Vector2) -> void:
	if sim == null:
		return
	_clock += delta
	for cell: Vector2i in sim.dirty_cells:
		_redraw_around(cell)
	sim.dirty_cells.clear()
	_update_light(delta, false)
	var miner: Vector2 = miner_position()
	_follow(miner, delta, screen_size)
	var lamp: Vector2 = (miner + Vector2(sim.facing) * 0.2) * CELL
	_material.set_shader_parameter("lamp_pos", lamp)
	_material.set_shader_parameter("lamp_dir", Vector2(sim.facing))
	_material.set_shader_parameter("clock", _clock)
	_surface.clock = _clock
	actors.clock = _clock
	actors.queue_redraw()
	_surface.queue_redraw()


func _follow(miner: Vector2, delta: float, screen_size: Vector2) -> void:
	var visible_size: Vector2 = screen_size / zoom
	var target: Vector2 = (miner + focus_offset) * CELL
	var world_width: float = float(MineWorld.WIDTH) * CELL
	if visible_size.x >= world_width:
		target.x = world_width * 0.5
	else:
		target.x = clampf(target.x, visible_size.x * 0.5, world_width - visible_size.x * 0.5)
	var top: float = -sky_tiles * CELL + visible_size.y * 0.5
	var bottom: float = float(MineWorld.HEIGHT - 1) * CELL - visible_size.y * 0.5
	target.y = clampf(target.y, top, maxf(bottom, top))
	if not _camera_ready:
		_camera_ready = true
		camera = target
	else:
		camera = camera.lerp(target, clampf(delta * 6.0, 0.0, 1.0))
	scale = Vector2(zoom, zoom)
	position = (screen_size * 0.5 - camera * zoom + shake_offset).round()


func _redraw_around(cell: Vector2i) -> void:
	for offset: Vector2i in [
		Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT
	]:
		var at: Vector2i = cell + offset
		var key: Vector2i = Vector2i(
			floori(float(at.x) / float(MineChunk.SIZE)), floori(float(at.y) / float(MineChunk.SIZE))
		)
		if _chunks.has(key):
			_chunks[key].queue_redraw()


## Eases the shown light toward the sim's light so it glides instead of jumping per tile.
func _update_light(delta: float, everything: bool) -> void:
	var light: LightField = sim.light
	var step: float = clampf(delta * LIGHT_SPEED, 0.0, 1.0)
	var low: Vector2i = Vector2i.ZERO
	var high: Vector2i = Vector2i(MineWorld.WIDTH - 1, MineWorld.HEIGHT - 1)
	if not everything:
		low = Vector2i(maxi(sim.cell.x - LIGHT_WINDOW, 0), maxi(sim.cell.y - LIGHT_WINDOW, 0))
		high = Vector2i(
			mini(sim.cell.x + LIGHT_WINDOW, MineWorld.WIDTH - 1),
			mini(sim.cell.y + LIGHT_WINDOW, MineWorld.HEIGHT - 1)
		)
	var scan: float = maxf(sim.gear.scanner_radius, sim.gear.lamp_radius + 1.0)
	var scan_squared: float = scan * scan
	for y: int in range(low.y, high.y + 1):
		var dy: float = float(y - sim.cell.y)
		for x: int in range(low.x, high.x + 1):
			var at: int = y * MineWorld.WIDTH + x
			var lit: float = lerpf(_shown_lit[at], float(light.lit[at]) / 255.0, step)
			var seen: float = lerpf(_shown_seen[at], float(light.explored[at]), step)
			_shown_lit[at] = lit
			_shown_seen[at] = seen
			var dx: float = float(x - sim.cell.x)
			_light_bytes[at * 3] = int(lit * 255.0)
			_light_bytes[at * 3 + 1] = int(seen * 255.0)
			_light_bytes[at * 3 + 2] = 255 if dx * dx + dy * dy <= scan_squared else 0
	_light_image.set_data(MineWorld.WIDTH, MineWorld.HEIGHT, false, Image.FORMAT_RGB8, _light_bytes)
	_light_texture.update(_light_image)
