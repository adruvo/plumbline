class_name MineView
extends Node2D
## The mine on screen: tile chunks with the lamp lighting shader, the surface, the cable,
## the miner and effects. Reads a MineSim, never changes it. Used by the game and by the
## menu backdrop.

const CELL: float = 16.0
const MARGIN_TILES: int = 16
## Part of the screen height the miner stays in, from the top.
const BAND: Vector2 = Vector2(0.3, 0.7)
## Room around the miner's middle that nothing of the HUD may touch, in canvas units, and
## the room he gets while the camera rests: enough for the words that rise from him.
const CLEAR: float = 92.0
const COMFORT: float = 170.0
const LIGHT_SPEED: float = 7.0
const LIGHT_WINDOW: int = 18
## Rows the sky light is followed down.
const SKY_DEPTH: int = 40
## Rows above and below the miner that a new mine lights at once, and rows per frame after it.
const FIRST_ROWS: int = 20
const ROWS_PER_FRAME: int = 16
## Chunks painted for the first time in one frame, at most.
const CHUNKS_PER_FRAME: int = 10
## Tiles the glow of the heart reaches on its way up.
const RIDE_LIGHT: float = 9.0
## Keeps the cable over the heart in the picture.
const RIDE_FOCUS: Vector2 = Vector2(0.0, -1.2)
const NO_RIDE: Vector2 = Vector2(-1000.0, -1000.0)
const SHADER_CODE: String = """
shader_type canvas_item;
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform sampler2D normal_tex : filter_nearest, repeat_disable;
uniform vec2 grid_size = vec2(31.0, 68.0);
uniform vec2 lamp_pos = vec2(0.0);
uniform vec2 lamp_dir = vec2(0.0, 1.0);
uniform float clock = 0.0;
uniform float glow_boost = 1.0;
uniform float art = 1.75;
uniform float lamp_reach = 64.0;
uniform float unseen_boost = 1.0;
uniform float beat = 0.0;
varying vec2 world_px;

void vertex() {
	world_px = VERTEX;
}

void fragment() {
	vec2 px = (floor(world_px * art) + 0.5) / art;
	vec2 tile = px / 16.0;
	vec4 light = texture(light_tex, tile / grid_size);
	vec4 albedo = COLOR;
	vec4 shape = texture(normal_tex, UV);
	vec3 normal = normalize(vec3(shape.rg * 2.0 - 1.0, 0.55));
	vec2 to_lamp = lamp_pos - px;
	float reach = length(to_lamp);
	vec3 lamp_ray = normalize(vec3(to_lamp / 16.0, 1.1));
	float facing = clamp(dot(normal, lamp_ray), 0.0, 1.0);
	float ahead = dot(normalize(-to_lamp + vec2(0.001)), lamp_dir);
	float cone = mix(0.6, 1.0, smoothstep(-0.35, 0.75, ahead));
	float near = smoothstep(40.0, 4.0, reach);
	float lamp = light.r * max(cone, near);
	// Soft spill past what the lamp sees directly, so the pool of light has no hard edge.
	float spill = smoothstep(lamp_reach * 2.1, 0.0, reach);
	spill = spill * spill * 0.42;
	float open_sky = clamp(1.0 - tile.y / 2.6, 0.0, 1.0) * 0.55;
	float sky = max(open_sky, light.a);
	// Below the sky the same channel holds the glow of hot rock.
	float deep = step(41.0, tile.y);
	float living = smoothstep(166.0, 172.0, tile.y);
	float vault = smoothstep(114.0, 120.0, tile.y) * (1.0 - living);
	float kiln = smoothstep(58.0, 64.0, tile.y) * (1.0 - vault) * (1.0 - living);
	float seen = max(light.g, open_sky);
	// Rock nobody has seen yet: a cool, dim silhouette that still shows its texture.
	float luma = dot(albedo.rgb, vec3(0.3, 0.5, 0.2));
	vec3 unseen = mix(vec3(luma), albedo.rgb, 0.5);
	vec3 shade = mix(vec3(0.30, 0.33, 0.48), vec3(0.46, 0.33, 0.36), kiln);
	shade = mix(shade, vec3(0.30, 0.36, 0.56), vault);
	unseen *= mix(shade, vec3(0.40, 0.24, 0.32), living) * unseen_boost;
	vec3 air = mix(vec3(0.40, 0.40, 0.50), vec3(0.50, 0.39, 0.38), kiln);
	air = mix(air, vec3(0.36, 0.44, 0.58), vault);
	air = mix(air, vec3(0.52, 0.36, 0.42), living);
	// Every beat of the heart runs through the rock as a warm glow.
	air += vec3(0.34, 0.08, 0.12) * living * beat;
	vec3 heat = vec3(1.25, 0.50, 0.20) * (0.85 + 0.15 * sin(clock * 2.3 + px.x * 0.05));
	// In the Vault the same channel is the field around magnet rock.
	vec3 field = vec3(0.42, 0.34, 1.15) * (0.8 + 0.2 * sin(clock * 1.4 + px.y * 0.09));
	heat = mix(heat, field, vault);
	// And in the Living Rock the light of glands and buds.
	heat = mix(heat, vec3(0.62, 0.72, 0.24), living);
	vec3 ambient = air * seen + mix(vec3(0.52, 0.40, 0.56), heat, deep) * sky;
	vec3 warm = vec3(1.0, 0.80, 0.52);
	vec3 lit = warm * (lamp * (0.95 + 1.9 * facing) + spill * (0.5 + 1.0 * facing));
	vec3 color = unseen * (1.0 - 0.6 * seen) + albedo.rgb * (ambient + lit);
	float seed = dot(floor(world_px * art), vec2(12.9898, 78.233)) + floor(clock * 4.0) * 3.7;
	float spark = fract(sin(seed) * 43758.5453);
	float twinkle = 0.55 + 0.45 * sin(clock * 3.0 + px.x * 0.7 + px.y * 1.3);
	twinkle += step(0.9, spark) * 1.5;
	float reveal = max(seen, light.b);
	float shine = reveal * glow_boost * (0.22 + 0.5 * twinkle * (0.35 + lamp));
	// The lure: ore far outside the light still winks now and then.
	shine += (1.0 - reveal) * (0.10 + 0.55 * step(0.8, spark) + 0.12 * twinkle);
	color += albedo.rgb * shape.a * shine;
	COLOR = vec4(color, albedo.a);
}
"""

static var _atlas_texture: ImageTexture
static var _normal_texture: ImageTexture
static var _shader: Shader

var sim: MineSim
var zoom: float = 7.0
var camera: Vector2 = Vector2.ZERO
var shake_offset: Vector2 = Vector2.ZERO
## Shifts what the camera looks at, in tiles (the menu keeps the miner off center).
var focus_offset: Vector2 = Vector2(0.0, 0.8)
## How many tiles of sky the camera may show above the ground.
var sky_tiles: float = 9.0
## Fraction of the current tick that has passed, for drawing between ticks.
var alpha: float = 0.0
## Canvas units at the left (x) and right (y) edge that panels cover.
var side_margins: Vector2 = Vector2.ZERO
## The HUD panels in canvas units. What glows behind them is not drawn: it shows through.
var covered: Array[Rect2] = []
var actors: MineActors
var props: MineProps
## Where the heart is on its way to the surface, in tiles, or NO_RIDE. The camera and
## the light go with it.
var ride: Vector2 = NO_RIDE
var vault: VaultView
var living: LivingView
var hazards: HazardMarks
var strand: StrandView
var surface: SurfaceView
var fx: MineFx
var back: BackWall
var motes: MineMotes

var _material: ShaderMaterial
var _chunks: Dictionary[Vector2i, MineChunk] = {}
var _chunk_root: Node2D
var _front: SurfaceFront
var _light_image: Image
var _light_texture: ImageTexture
var _light_bytes: PackedByteArray = PackedByteArray()
var _shown_lit: PackedFloat32Array = PackedFloat32Array()
var _shown_seen: PackedFloat32Array = PackedFloat32Array()
var _sky: PackedFloat32Array = PackedFloat32Array()
var _clock: float = 0.0
var _camera_ready: bool = false
var _shown_rows: Vector2i = Vector2i(1, 0)
## Chunks that should be on screen and wait for their turn to be painted, nearest first.
var _to_show: Array[Vector2i] = []
## First row whose light a new mine still waits for: all of them at once would cost a frame.
var _row_to_light: int = MineWorld.HEIGHT


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_atlas()
	# The shader is parsed once per launch, not with every new mine.
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter("normal_tex", _normal_texture)
	var size: int = MineWorld.WIDTH * MineWorld.HEIGHT
	_light_bytes.resize(size * 4)
	_sky.resize(size)
	_shown_lit.resize(size)
	_shown_seen.resize(size)
	_light_image = Image.create_from_data(
		MineWorld.WIDTH, MineWorld.HEIGHT, false, Image.FORMAT_RGBA8, _light_bytes
	)
	_light_texture = ImageTexture.create_from_image(_light_image)
	_material.set_shader_parameter("light_tex", _light_texture)
	_material.set_shader_parameter("grid_size", Vector2(MineWorld.WIDTH, MineWorld.HEIGHT))
	surface = SurfaceView.new()
	add_child(surface)
	back = BackWall.new()
	back.atlas = _atlas_texture
	back.material = _material
	add_child(back)
	_chunk_root = Node2D.new()
	_chunk_root.material = _material
	add_child(_chunk_root)
	_front = SurfaceFront.new()
	add_child(_front)
	props = MineProps.new()
	add_child(props)
	motes = MineMotes.new()
	add_child(motes)
	actors = MineActors.new()
	add_child(actors)
	vault = VaultView.new()
	add_child(vault)
	living = LivingView.new()
	add_child(living)
	hazards = HazardMarks.new()
	add_child(hazards)
	strand = StrandView.new()
	add_child(strand)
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


## Shows a (new) sim. Every chunk is drawn anew.
func bind(mine: MineSim) -> void:
	sim = mine
	if _chunks.is_empty():
		_make_chunks()
	for chunk: MineChunk in _chunks.values():
		chunk.sim = sim
		# Drawn when the camera comes near, see _show_chunks.
		chunk.visible = false
		chunk.queue_redraw()
	actors.sim = sim
	actors.view = self
	props.sim = sim
	props.view = self
	vault.sim = sim
	vault.view = self
	living.sim = sim
	living.view = self
	hazards.sim = sim
	hazards.view = self
	strand.sim = sim
	strand.view = self
	motes.sim = sim
	surface.sim = sim
	_front.sim = sim
	sim.dirty_cells.clear()
	_shown_lit.fill(0.0)
	_shown_seen.fill(0.0)
	_camera_ready = false
	_shown_rows = Vector2i(1, 0)
	_update_sky()
	_light_rows(sim.cell.y - FIRST_ROWS, sim.cell.y + FIRST_ROWS)
	_row_to_light = 0
	_update_light(1.0)


## The same chunks serve every mine: all mines have the same size.
func _make_chunks() -> void:
	var first: int = -MARGIN_TILES / MineChunk.SIZE
	var last_x: int = (MineWorld.WIDTH + MARGIN_TILES) / MineChunk.SIZE
	var last_y: int = (MineWorld.HEIGHT + 8) / MineChunk.SIZE
	for chunk_y: int in range(0, last_y + 1):
		for chunk_x: int in range(first, last_x + 1):
			var chunk: MineChunk = MineChunk.new()
			chunk.atlas = _atlas_texture
			chunk.origin = Vector2i(chunk_x, chunk_y) * MineChunk.SIZE
			chunk.use_parent_material = true
			_chunk_root.add_child(chunk)
			_chunks[Vector2i(chunk_x, chunk_y)] = chunk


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


## Opens the lift shaft from the winch the cable hangs on up to the sky, or closes it.
func open_lift(open: bool) -> void:
	for chunk: MineChunk in _chunks.values():
		chunk.lift_row = sim.anchor.y if open else -1
		if (
			chunk.origin.x <= MineWorld.SHAFT_X
			and chunk.origin.x + MineChunk.SIZE >= MineWorld.SHAFT_X
		):
			chunk.queue_redraw()


## Call every frame: follows the miner, updates light and redraws changed chunks.
func update_view(delta: float, screen_size: Vector2) -> void:
	if sim == null:
		return
	_clock += delta
	for cell: Vector2i in sim.dirty_cells:
		_redraw_around(cell)
	if not sim.dirty_cells.is_empty():
		if sim.cell.y < SKY_DEPTH + 8:
			_update_sky()
		else:
			_update_glow(sim.cell.y - LIGHT_WINDOW, sim.cell.y + LIGHT_WINDOW)
	sim.dirty_cells.clear()
	if _row_to_light < MineWorld.HEIGHT:
		_light_rows(_row_to_light, _row_to_light + ROWS_PER_FRAME - 1)
		_row_to_light += ROWS_PER_FRAME
	_update_light(delta)
	var miner: Vector2 = miner_position()
	_follow(miner if ride == NO_RIDE else ride, delta, screen_size)
	var lamp: Vector2 = (miner + Vector2(sim.facing) * 0.2) * CELL
	var reach: float = sim.gear.lamp_radius
	if ride != NO_RIDE:
		lamp = ride * CELL
		reach = RIDE_LIGHT
	_material.set_shader_parameter("lamp_pos", lamp)
	_material.set_shader_parameter("lamp_dir", Vector2(sim.facing))
	_material.set_shader_parameter("clock", _clock)
	_material.set_shader_parameter("lamp_reach", reach * CELL)
	surface.clock = _clock
	actors.clock = _clock
	actors.queue_redraw()
	props.clock = _clock
	vault.clock = _clock
	vault.queue_redraw()
	living.clock = _clock
	living.queue_redraw()
	hazards.queue_redraw()
	strand.clock = _clock
	strand.queue_redraw()
	_material.set_shader_parameter("beat", living.beat)
	props.queue_redraw()
	fx.seek_target = (miner + Vector2(-0.25 * float(sim.facing.x), 0.05)) * CELL
	motes.advance(delta, camera, visible_world(screen_size), miner * CELL, reach * CELL)
	surface.look = camera
	surface.beat = 0.0 if ride == NO_RIDE else living.beat
	surface.queue_redraw()
	_front.clock = _clock
	_front.look = camera
	_front.miner = miner
	_front.heart_row = INF if ride == NO_RIDE else ride.y
	_front.queue_redraw()


## The part of the world on screen, in world units.
func visible_world(screen_size: Vector2) -> Vector2:
	return screen_size / zoom


## How far panels reach in from the left and the right at the height of the miner. notch:
## insets of the screen (SafeArea.insets), he may not stand behind a camera hole either.
static func margins_of(
	blockers: Array[Rect2], screen_size: Vector2, notch: Vector4 = Vector4.ZERO
) -> Vector2:
	var top: float = screen_size.y * BAND.x - CLEAR
	var bottom: float = screen_size.y * BAND.y + CLEAR
	var margins: Vector2 = Vector2(notch.x, notch.z)
	for rect: Rect2 in blockers:
		if rect.end.y < top or rect.position.y > bottom:
			continue
		if rect.get_center().x < screen_size.x * 0.5:
			margins.x = maxf(margins.x, rect.end.x)
		else:
			margins.y = maxf(margins.y, screen_size.x - rect.position.x)
	return margins


func _follow(miner: Vector2, delta: float, screen_size: Vector2) -> void:
	var visible_size: Vector2 = screen_size / zoom
	var target: Vector2 = (miner + (focus_offset if ride == NO_RIDE else RIDE_FOCUS)) * CELL
	var world_width: float = float(MineWorld.WIDTH) * CELL
	if visible_size.x >= world_width:
		target.x = world_width * 0.5
	else:
		target.x = clampf(target.x, visible_size.x * 0.5, world_width - visible_size.x * 0.5)
	var top: float = -sky_tiles * CELL + visible_size.y * 0.5
	var bottom: float = float(MineWorld.HEIGHT + 3) * CELL - visible_size.y * 0.5
	target.y = clampf(target.y, top, maxf(bottom, top))
	target.x = _clear_of_panels(target.x, miner.x * CELL, screen_size.x, COMFORT)
	if not _camera_ready:
		_camera_ready = true
		camera = target
	else:
		camera = camera.lerp(target, clampf(delta * 6.0, 0.0, 1.0))
		if ride != NO_RIDE:
			# The heart rises fast and stays in the middle of the picture all the same.
			camera.y = clampf(camera.y, target.y - 0.5 * CELL, target.y + 0.5 * CELL)
		# A fast winch may not carry him under a panel while the camera is still behind.
		camera.x = _clear_of_panels(camera.x, miner.x * CELL, screen_size.x, CLEAR)
		if side_margins != Vector2.ZERO:
			var low: float = miner.y * CELL + (0.5 - BAND.y) * visible_size.y
			camera.y = clampf(camera.y, low, low + (BAND.y - BAND.x) * visible_size.y)
	scale = Vector2(zoom, zoom)
	position = (screen_size * 0.5 - camera * zoom + shake_offset).round()
	back.follow(camera, visible_size)
	_show_chunks(visible_size.y)


## Only rows of chunks near the screen are shown, and so drawn: painting all of a deep mine
## at once would stop the game for a moment. One row ahead, so nothing pops up. A chunk is
## painted when it is first shown, so a new mine shows a few per frame, nearest first.
func _show_chunks(height: float) -> void:
	var span: float = CELL * float(MineChunk.SIZE)
	var rows: Vector2i = Vector2i(
		floori((camera.y - height * 0.5) / span) - 1, floori((camera.y + height * 0.5) / span) + 1
	)
	if rows != _shown_rows:
		_shown_rows = rows
		_to_show.clear()
		for key: Vector2i in _chunks:
			var wanted: bool = key.y >= rows.x and key.y <= rows.y
			if not wanted:
				_chunks[key].visible = false
			elif not _chunks[key].visible:
				_to_show.append(key)
		var middle: Vector2 = camera / span
		_to_show.sort_custom(
			func(a: Vector2i, b: Vector2i) -> bool:
				return (
					Vector2(a).distance_squared_to(middle) < Vector2(b).distance_squared_to(middle)
				)
		)
	var count: int = mini(CHUNKS_PER_FRAME, _to_show.size())
	for index: int in count:
		_chunks[_to_show[index]].visible = true
	if count > 0:
		_to_show = _to_show.slice(count)


## The camera nearest to x that keeps the miner out of the side margins.
func _clear_of_panels(x: float, miner_x: float, width: float, room: float) -> float:
	if side_margins == Vector2.ZERO:
		return x
	var left: float = side_margins.x + room
	var right: float = width - side_margins.y - room
	if left > right:
		left = (left + right) * 0.5
		right = left
	return clampf(x, miner_x + (width * 0.5 - right) / zoom, miner_x + (width * 0.5 - left) / zoom)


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


## What a mine that was just bound looks like in these rows: where the miner has been, and
## what glows.
func _light_rows(first: int, last: int) -> void:
	var low: int = maxi(first, 0)
	var high: int = mini(last, MineWorld.HEIGHT - 1)
	for at: int in range(low * MineWorld.WIDTH, (high + 1) * MineWorld.WIDTH):
		var seen: int = sim.light.explored[at]
		_shown_seen[at] = float(seen)
		_light_bytes[at * 4] = int(_shown_lit[at] * 255.0)
		_light_bytes[at * 4 + 1] = seen * 255
		_light_bytes[at * 4 + 2] = 0
	_update_glow(low, high)


## Eases the shown light toward the sim's light so it glides instead of jumping per tile.
func _update_light(delta: float) -> void:
	var light: LightField = sim.light
	var step: float = clampf(delta * LIGHT_SPEED, 0.0, 1.0)
	var low: Vector2i = Vector2i(
		maxi(sim.cell.x - LIGHT_WINDOW, 0), maxi(sim.cell.y - LIGHT_WINDOW, 0)
	)
	var high: Vector2i = Vector2i(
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
			_light_bytes[at * 4] = int(lit * 255.0)
			_light_bytes[at * 4 + 1] = int(seen * 255.0)
			_light_bytes[at * 4 + 2] = 255 if dx * dx + dy * dy <= scan_squared else 0
	_light_image.set_data(
		MineWorld.WIDTH, MineWorld.HEIGHT, false, Image.FORMAT_RGBA8, _light_bytes
	)
	_light_texture.update(_light_image)


## Light that hot rock throws on what is around it, kept in the sky channel of the deep
## rows.
func _update_glow(first_row: int, last_row: int) -> void:
	var width: int = MineWorld.WIDTH
	var low: int = maxi(first_row, MineWorld.LAYER3_ROW)
	var high: int = mini(last_row, MineWorld.HEIGHT - 1)
	for y: int in range(low, high + 1):
		for x: int in width:
			_light_bytes[(y * width + x) * 4 + 3] = 0
	for y: int in range(maxi(low - 2, 0), mini(high + 2, MineWorld.HEIGHT - 1) + 1):
		for x: int in width:
			var strength: float = VaultView.glow_of(sim.world.tiles[y * width + x])
			if strength <= 0.0:
				continue
			for row: int in range(maxi(y - 2, low), mini(y + 2, high) + 1):
				for column: int in range(maxi(x - 2, 0), mini(x + 2, width - 1) + 1):
					var distance: float = Vector2(column - x, row - y).length()
					var glow: int = int(clampf(1.0 - distance / 2.9, 0.0, 1.0) * strength)
					var at: int = (row * width + column) * 4 + 3
					if glow > _light_bytes[at]:
						_light_bytes[at] = glow


## Dusk light that falls down every shaft open to the sky and spills a little sideways.
func _update_sky() -> void:
	var world: MineWorld = sim.world
	var width: int = MineWorld.WIDTH
	_sky.fill(0.0)
	for x: int in width:
		for y: int in SKY_DEPTH:
			if world.tile(x, y) != Tiles.EMPTY:
				break
			_sky[y * width + x] = exp(-float(y) / 11.0)
	for spread: int in 2:
		for y: int in SKY_DEPTH:
			for x: int in range(1, width - 1):
				var at: int = y * width + x
				if world.tile(x, y) == Tiles.EMPTY:
					_sky[at] = maxf(_sky[at], maxf(_sky[at - 1], _sky[at + 1]) * 0.6)
	for y: int in SKY_DEPTH:
		for x: int in range(1, width - 1):
			var at: int = y * width + x
			if world.tile(x, y) != Tiles.EMPTY:
				# Rock beside or under an open, sky lit cell catches some of it.
				var beside: float = 0.0
				if world.tile(x - 1, y) == Tiles.EMPTY:
					beside = _sky[at - 1]
				if world.tile(x + 1, y) == Tiles.EMPTY:
					beside = maxf(beside, _sky[at + 1])
				if y > 0 and world.tile(x, y - 1) == Tiles.EMPTY:
					beside = maxf(beside, _sky[at - width])
				_sky[at] = beside * 0.75
			_light_bytes[at * 4 + 3] = int(clampf(_sky[at], 0.0, 1.0) * 255.0)
