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
static var _atlas_texture: ImageTexture
static var _normal_texture: ImageTexture
static var _role_texture: ImageTexture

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
## How strong the headlamp burns: 1, less while the air runs out.
var lamp_power: float = 1.0
var actors: MineActors
var props: MineProps
var water: MineWater
var sale: SaleShow
## Where the heart is on its way to the surface, in tiles, or NO_RIDE. The camera and
## the light go with it.
var ride: Vector2 = NO_RIDE
var vault: VaultView
var living: LivingView
var hazards: HazardMarks
var strand: StrandView
var surface: SurfaceView
var fx: MineFx
var moments: MineMoments
var debris: MineDebris
var back: BackWall
var motes: MineMotes
## Whose yard it is. Read again whenever he comes up, see YardPlan.
var profile: Profile

var _material: ShaderMaterial
var _chunks: Dictionary[Vector2i, MineChunk] = {}
var _chunk_root: Node2D
var _front: SurfaceFront
var _light_image: Image
var _light_texture: ImageTexture
## Which cells are open, for the edge of the rock in the shader.
var _open_image: Image
var _open_texture: ImageTexture
var _light_bytes: PackedByteArray = PackedByteArray()
var _shown_lit: PackedFloat32Array = PackedFloat32Array()
var _shown_seen: PackedFloat32Array = PackedFloat32Array()
var _sky: PackedFloat32Array = PackedFloat32Array()
var _clock: float = 0.0
var _was_up: bool = true
var _camera_ready: bool = false
## A short push of the picture after a landing or a blow, on a spring.
var _shown_rows: Vector2i = Vector2i(1, 0)
## Chunks that should be on screen and wait for their turn to be painted, nearest first.
var _to_show: Array[Vector2i] = []
## First row whose light a new mine still waits for: all of them at once would cost a frame.
var _row_to_light: int = MineWorld.HEIGHT


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ensure_atlas()
	_material = ShaderMaterial.new()
	_material.shader = RockShader.shader()
	_material.set_shader_parameter("role_tex", _role_texture)
	_material.set_shader_parameter("cave_tex", RockShader.caves())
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
	_open_image = Image.create_empty(MineWorld.WIDTH, MineWorld.HEIGHT, false, Image.FORMAT_L8)
	_open_texture = ImageTexture.create_from_image(_open_image)
	_material.set_shader_parameter("open_tex", _open_texture)
	_material.set_shader_parameter("grid_size", Vector2(MineWorld.WIDTH, MineWorld.HEIGHT))
	YardArt.prepare()
	var clouds: int = WorkerThreadPool.add_task(_paint_clouds)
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
	add_child(surface.weather)
	props = MineProps.new()
	add_child(props)
	water = MineWater.new()
	add_child(water)
	motes = MineMotes.new()
	add_child(motes)
	debris = MineDebris.new()
	add_child(debris)
	actors = MineActors.new()
	add_child(actors)
	sale = SaleShow.new()
	sale.view = self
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
	moments = MineMoments.new()
	moments.view = self
	add_child(moments)
	add_child(sale)
	WorkerThreadPool.wait_for_task_completion(clouds)


## Smoke, gas and lava: painted when they were first seen, the first blast of a game was a
## visible stop.
static func _paint_clouds() -> void:
	MineDebris.shapes()
	MineActors.puffs()
	LavaArt.frame(0.0, 0)
	FindArt.shared()


static func atlas_texture() -> ImageTexture:
	_ensure_atlas()
	return _atlas_texture


static func _ensure_atlas() -> void:
	if _atlas_texture != null:
		return
	var atlas: TileAtlas = TileAtlas.new()
	_atlas_texture = ImageTexture.create_from_image(atlas.color_image)
	_normal_texture = ImageTexture.create_from_image(atlas.normal_image)
	_role_texture = RockShader.roles(atlas.color_image)


## Shows a (new) sim. Every chunk is drawn anew. whose: the player who owns the yard.
func bind(mine: MineSim, whose: Profile = null) -> void:
	sim = mine
	if whose != null:
		profile = whose
	_was_up = sim.cell.y < 0
	show_yard(false)
	if _chunks.is_empty():
		_make_chunks()
	for chunk: MineChunk in _chunks.values():
		chunk.sim = sim
		# Drawn when the camera comes near, see _show_chunks.
		chunk.visible = false
		chunk.queue_redraw()
	actors.sim = sim
	moments.sim = sim
	actors.view = self
	props.sim = sim
	props.view = self
	water.sim = sim
	water.view = self
	vault.sim = sim
	vault.view = self
	living.sim = sim
	living.view = self
	hazards.sim = sim
	hazards.view = self
	strand.sim = sim
	strand.view = self
	motes.sim = sim
	debris.sim = sim
	surface.sim = sim
	_front.sim = sim
	sim.dirty_cells.clear()
	_read_open()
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
		_mark_open(cell.x, cell.y)
	if not sim.dirty_cells.is_empty():
		_open_texture.update(_open_image)
		if sim.cell.y < SKY_DEPTH + 8:
			_update_sky()
		else:
			_update_glow(sim.cell.y - LIGHT_WINDOW, sim.cell.y + LIGHT_WINDOW)
	sim.dirty_cells.clear()
	if _row_to_light < MineWorld.HEIGHT:
		_light_rows(_row_to_light, _row_to_light + ROWS_PER_FRAME - 1)
		_row_to_light += ROWS_PER_FRAME
	_update_light(delta)
	moments.advance(delta)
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
	_material.set_shader_parameter("look", camera)
	_material.set_shader_parameter("lamp_power", lamp_power)
	_material.set_shader_parameter("simple", Juice.simple_effects)
	_material.set_shader_parameter("lamp_reach", reach * CELL)
	surface.clock = _clock
	_turn_the_day(miner)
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
	water.show_at(_clock)
	sale.advance(delta)
	fx.seek_target = (miner + Vector2(-0.25 * float(sim.facing.x), 0.05)) * CELL
	motes.look = Vector2(sim.facing)
	motes.advance(delta, camera, visible_world(screen_size), miner * CELL, reach * CELL)
	surface.look = camera
	surface.beat = 0.0 if ride == NO_RIDE else living.beat
	surface.advance(delta, miner * CELL)
	_material.set_shader_parameter("sky_tint", surface.light.ground)
	_front.light = surface.light
	_front.snow = surface.weather.snow()
	_front.clock = _clock
	_front.look = camera
	_front.miner = miner
	_front.heart_row = INF if ride == NO_RIDE else ride.y
	_front.queue_redraw()


## Reads the player again. grows: what is new pushes up out of the ground, else it stands.
func show_yard(grows: bool = true) -> void:
	var plan: YardPlan = YardPlan.new() if profile == null else YardPlan.of(profile)
	surface.show_plan(plan, sim.dives, grows)
	_front.meadow = 0.0 if plan.hearts == 0 else minf(0.2 + 0.07 * float(plan.hearts), 0.6)


## The day goes on while he is below, and what he found is in the yard when he is back.
func _turn_the_day(miner: Vector2) -> void:
	var up: bool = miner.y < 0.0
	if up and not _was_up:
		show_yard()
	elif not up and miner.y > 2.0:
		surface.pass_time(sim.dives + 1)
	_was_up = up


## How far the yard has come into flower, 0 to 1.
func show_bloom(share: float) -> void:
	_front.bloom = share


## Light that runs through the rock, see MineMoments.
func show_wave(at: Vector2, radius: float, color: Color, power: float) -> void:
	_material.set_shader_parameter("wave_power", power)
	if power > 0.0:
		_material.set_shader_parameter("wave_at", at)
		_material.set_shader_parameter("wave_radius", radius)
		_material.set_shader_parameter("wave_color", Vector3(color.r, color.g, color.b))


func clock() -> float:
	return _clock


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
	# A row that is still below the screen has time: two of it a frame.
	var most: int = CHUNKS_PER_FRAME if _to_show.size() > CHUNKS_PER_FRAME else 2
	for key: Vector2i in _to_show.slice(0, most):
		_chunks[key].visible = true
	_to_show = _to_show.slice(most)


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


func _read_open() -> void:
	for y: int in MineWorld.HEIGHT:
		for x: int in MineWorld.WIDTH:
			_mark_open(x, y)
	_open_texture.update(_open_image)


func _mark_open(x: int, y: int) -> void:
	if not MineWorld.in_grid(x, y):
		return
	var kind: int = sim.world.tile(x, y)
	var open: bool = MineChunk.is_gap(kind)
	_open_image.set_pixel(x, y, Color.WHITE if open else Color.BLACK)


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
