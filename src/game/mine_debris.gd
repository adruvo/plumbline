class_name MineDebris
extends Node2D
## What a hit leaves in the air and on the floor: broken pieces of the very tile that broke,
## which tumble, bounce off the rock and lie there for a moment, sparks that draw a line, and
## clouds of dust. Fixed buffers, nothing allocated while it runs.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const MAX_SHARDS: int = 56
const MAX_SPARKS: int = 40
const MAX_CLOUDS: int = 28
const GRAVITY: float = 260.0
## Seconds a piece lies on the floor before it fades.
const REST: float = 1.4
const CLOUD_SHAPES: int = 3
const CLOUD_SIDE: int = 21
const SPARK_STEPS: int = 5
const SHARD_CORNERS: int = 5
## Entries of the triangles of one piece.
## In the last part of its life a piece fades, in seconds.
const FADES_AT: float = 0.25
const CORNER_STEP: int = (SHARD_CORNERS - 2) * 3
const ATLAS_SIZE: Vector2 = Vector2(TileAtlas.COLUMNS, TileAtlas.ROWS) * TileAtlas.CELL

static var _clouds: ImageTexture

var sim: MineSim
var _shard_at: PackedVector2Array = PackedVector2Array()
var _shard_speed: PackedVector2Array = PackedVector2Array()
var _shard_side: PackedFloat32Array = PackedFloat32Array()
var _shard_turn: PackedFloat32Array = PackedFloat32Array()
var _shard_spin: PackedFloat32Array = PackedFloat32Array()
var _shard_life: PackedFloat32Array = PackedFloat32Array()
var _shard_tint: PackedColorArray = PackedColorArray()
var _spark_at: PackedVector2Array = PackedVector2Array()
var _spark_speed: PackedVector2Array = PackedVector2Array()
var _spark_color: PackedColorArray = PackedColorArray()
var _spark_life: PackedFloat32Array = PackedFloat32Array()
var _cloud_at: PackedVector2Array = PackedVector2Array()
var _cloud_speed: PackedVector2Array = PackedVector2Array()
var _cloud_color: PackedColorArray = PackedColorArray()
var _cloud_life: PackedFloat32Array = PackedFloat32Array()
var _cloud_span: PackedFloat32Array = PackedFloat32Array()
var _corners: PackedInt32Array = PackedInt32Array()
var _five: PackedColorArray = PackedColorArray()
## The shape of every piece, cut when it breaks off: five corners each.
var _shapes: Array[PackedVector2Array] = []
var _outlines: Array[PackedVector2Array] = []
var _pictures: Array[PackedVector2Array] = []
## Where the corners of a piece that lies still are: worked out once, not in every frame.
var _lying_faces: Array[PackedVector2Array] = []
var _lying_edges: Array[PackedVector2Array] = []
## The rock and the light as they were when the pieces on the floor were looked at last.
var _changes: int = -1
var _light_version: int = -1
## All that is left lies on the floor and was drawn like that.
var _lies: bool = false
var _next_shard: int = 0
var _next_spark: int = 0
var _next_cloud: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 577
	for piece: int in MAX_SHARDS:
		for corner: int in range(1, SHARD_CORNERS - 1):
			var first: int = piece * SHARD_CORNERS
			_corners.append_array([first, first + corner, first + corner + 1])
	for table: Array[PackedVector2Array] in [
		_shapes, _outlines, _pictures, _lying_faces, _lying_edges
	]:
		table.resize(MAX_SHARDS)
	_five.resize(SHARD_CORNERS)
	_shard_at.resize(MAX_SHARDS)
	_shard_speed.resize(MAX_SHARDS)
	_shard_side.resize(MAX_SHARDS)
	_shard_turn.resize(MAX_SHARDS)
	_shard_spin.resize(MAX_SHARDS)
	_shard_tint.resize(MAX_SHARDS)
	_shard_life.resize(MAX_SHARDS)
	_spark_at.resize(MAX_SPARKS)
	_spark_speed.resize(MAX_SPARKS)
	_spark_color.resize(MAX_SPARKS)
	_spark_life.resize(MAX_SPARKS)
	_cloud_at.resize(MAX_CLOUDS)
	_cloud_speed.resize(MAX_CLOUDS)
	_cloud_color.resize(MAX_CLOUDS)
	_cloud_life.resize(MAX_CLOUDS)
	_cloud_span.resize(MAX_CLOUDS)


## Pieces of a tile of this kind that fly from a point. way: where the blow went, they come
## back from it. spread: half the size of the place they start in.
func shatter(at: Vector2, kind: int, count: int, way: Vector2, spread: float, speed: float) -> void:
	if Juice.simple_effects:
		return
	if kind <= Tiles.EMPTY or kind >= Tiles.COUNT:
		return
	var amount: int = ceili(count * 0.4) if Juice.reduced_motion else count
	var cell: int = kind * TileAtlas.VARIANTS + _rng.randi() % TileAtlas.VARIANTS
	var source: Vector2 = TileAtlas.region(cell).position
	var tint: Color = _tint_of(kind, at)
	for piece: int in amount:
		var slot: int = _next_shard
		_shard_tint[slot] = tint
		_next_shard = (_next_shard + 1) % MAX_SHARDS
		var side: float = float(_rng.randi_range(3, 7)) if spread > 4.0 else 3.0
		var off: Vector2 = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
		_shard_at[slot] = at + off * spread
		var out: Vector2 = off * 0.8 - way * 0.7 + Vector2(0.0, -0.7)
		_shard_speed[slot] = out * speed * _rng.randf_range(0.6, 1.2)
		_cut_shard(slot, source + Vector2(_rng.randi_range(2, 19), _rng.randi_range(2, 19)), side)
		_shard_side[slot] = side
		_shard_turn[slot] = _rng.randf() * TAU
		_shard_spin[slot] = _rng.randf_range(-14.0, 14.0)
		_shard_life[slot] = REST * _rng.randf_range(0.8, 1.4)


## The earth and the shale are dyed by their bed, and so is what breaks off them.
func _tint_of(kind: int, at: Vector2) -> Color:
	var plain: Color = TileAtlas.dust_color(kind)
	var dyed: Color = color_at(sim, kind, at)
	if plain == dyed:
		return Color.WHITE
	return Color(dyed.r / plain.r, dyed.g / plain.g, dyed.b / plain.b)


## The color of the dust of a tile where it lies.
static func color_at(mine: MineSim, kind: int, at: Vector2) -> Color:
	var plain: Color = TileAtlas.dust_color(kind)
	if mine == null or mine.depth_offset > 0 or not BedTable.takes_dye(kind):
		return plain
	var cell: Vector2i = Vector2i((at / CELL).floor())
	return BedTable.dyed(plain, mine.world.beds().at(cell.x, cell.y), mine.world.seed_value)


## Sparks off hard rock or iron, away from the blow.
func sparks(at: Vector2, count: int, way: Vector2, color: Color) -> void:
	for spark: int in count:
		var slot: int = _next_spark
		_next_spark = (_next_spark + 1) % MAX_SPARKS
		var out: Vector2 = (-way).rotated(_rng.randf_range(-1.15, 1.15))
		if way == Vector2.ZERO:
			out = Vector2.from_angle(_rng.randf() * TAU)
		_spark_at[slot] = at
		_spark_speed[slot] = out * _rng.randf_range(70.0, 190.0)
		_spark_color[slot] = color
		_spark_life[slot] = _rng.randf_range(0.12, 0.32)


## Clouds of dust that swell and thin out. drift: where they go.
func dust(at: Vector2, count: int, color: Color, drift: Vector2, spread: float) -> void:
	if Juice.simple_effects:
		return
	for cloud: int in count:
		var slot: int = _next_cloud
		_next_cloud = (_next_cloud + 1) % MAX_CLOUDS
		var off: float = _rng.randf_range(-1.0, 1.0)
		_cloud_at[slot] = at + Vector2(off * spread, _rng.randf_range(-1.5, 1.5))
		_cloud_speed[slot] = drift * _rng.randf_range(0.5, 1.2) + Vector2(off * 16.0, 0.0)
		_cloud_color[slot] = color
		_cloud_span[slot] = _rng.randf_range(0.45, 0.85)
		_cloud_life[slot] = _cloud_span[slot]


## Everything still in the air or on the floor, for tests.
func alive_count() -> int:
	var count: int = 0
	for life: PackedFloat32Array in [_shard_life, _spark_life, _cloud_life]:
		for left: float in life:
			count += 1 if left > 0.0 else 0
	return count


func _process(delta: float) -> void:
	var busy: bool = false
	var moves: bool = false
	var dug: bool = sim != null and sim.world.changes != _changes
	if dug:
		_changes = sim.world.changes
	for slot: int in MAX_SHARDS:
		if _shard_life[slot] > 0.0:
			busy = true
			if not dug and not _lying_faces[slot].is_empty():
				_shard_life[slot] -= delta
				moves = moves or _shard_life[slot] < FADES_AT
				continue
			moves = true
			_move_shard(slot, delta)
	for slot: int in MAX_SPARKS:
		if _spark_life[slot] > 0.0:
			busy = true
			moves = true
			_spark_life[slot] -= delta
			_spark_speed[slot] += Vector2(0.0, GRAVITY * 0.8 * delta)
			_spark_at[slot] += _spark_speed[slot] * delta
	for slot: int in MAX_CLOUDS:
		if _cloud_life[slot] > 0.0:
			busy = true
			moves = true
			_cloud_life[slot] -= delta
			_cloud_speed[slot] *= maxf(1.0 - 3.0 * delta, 0.0)
			_cloud_at[slot] += _cloud_speed[slot] * delta
	if sim != null and sim.light.version != _light_version:
		_light_version = sim.light.version
		moves = true
	if (moves or not busy or not _lies) and (busy or visible):
		visible = busy
		_lies = not moves
		queue_redraw()


func _move_shard(slot: int, delta: float) -> void:
	_shard_life[slot] -= delta
	var speed: Vector2 = _shard_speed[slot]
	if speed == Vector2.ZERO:
		# It lies still until the floor under it goes.
		if _is_rock(_shard_at[slot] + Vector2(0.0, 2.5)):
			if _lying_faces[slot].is_empty():
				var still: Transform2D = _placed(slot)
				_lying_faces[slot] = still * _shapes[slot]
				_lying_edges[slot] = still * _outlines[slot]
			return
		_lying_faces[slot] = PackedVector2Array()
	speed.y += GRAVITY * delta
	var next: Vector2 = _shard_at[slot] + speed * delta
	var half: float = _shard_side[slot] * ART * 0.5
	if _is_rock(Vector2(next.x + signf(speed.x) * half, _shard_at[slot].y)):
		speed.x *= -0.4
		next.x = _shard_at[slot].x
	if _is_rock(Vector2(next.x, next.y + signf(speed.y) * half)):
		if speed.y > 0.0:
			next.y = floorf((next.y + half) / CELL) * CELL - half
			_shard_spin[slot] *= 0.4
			if speed.y < 34.0:
				speed = Vector2.ZERO
				_shard_spin[slot] = 0.0
		speed = Vector2(speed.x * 0.55, speed.y * -0.34)
	_shard_speed[slot] = speed
	_shard_at[slot] = next
	_shard_turn[slot] += _shard_spin[slot] * delta


func _placed(slot: int) -> Transform2D:
	return Transform2D(_shard_turn[slot], Vector2(ART, ART), 0.0, _shard_at[slot])


func _is_rock(at: Vector2) -> bool:
	if sim == null or at.y < 0.0:
		return false
	var x: int = floori(at.x / CELL)
	var y: int = floori(at.y / CELL)
	if x < 0 or x >= MineWorld.WIDTH or y >= MineWorld.HEIGHT:
		return true
	return sim.world.tiles[y * MineWorld.WIDTH + x] != Tiles.EMPTY


func _light(at: Vector2) -> float:
	if sim == null or at.y < CELL:
		return 1.0
	return 0.35 + float(sim.light.light_at(floori(at.x / CELL), floori(at.y / CELL))) / 255.0 * 0.75


## Few draw calls: all clouds share one picture, all pieces go out as two sets of triangles.
func _draw() -> void:
	var picture: ImageTexture = shapes()
	for slot: int in MAX_CLOUDS:
		var life: float = _cloud_life[slot]
		if life <= 0.0:
			continue
		var gone: float = 1.0 - life / _cloud_span[slot]
		var source: Rect2 = Rect2(slot % CLOUD_SHAPES * CLOUD_SIDE, 0, CLOUD_SIDE, CLOUD_SIDE)
		var size: Vector2 = source.size * ART * (0.45 + 0.75 * sqrt(gone))
		var corner: Vector2 = ((_cloud_at[slot] - size * 0.5) / ART).round() * ART
		var color: Color = _cloud_color[slot] * _light(_cloud_at[slot])
		color.a = _cloud_color[slot].a * (1.0 - gone) * minf(gone * 8.0, 1.0)
		draw_texture_rect_region(picture, Rect2(corner, size), source, color)
	_draw_shards()
	for slot: int in MAX_SPARKS:
		if _spark_life[slot] <= 0.0:
			continue
		for step: int in SPARK_STEPS:
			var spot: Vector2 = _spark_at[slot] - _spark_speed[slot] * 0.008 * float(step)
			var hot: Color = Color.WHITE if step == 0 else _spark_color[slot]
			draw_rect(Rect2(spot, Vector2(ART, ART) * (1.5 if step == 0 else 1.0)), hot)


## Every piece has broken corners, no two alike: a dark one a little larger, then the rock.
func _draw_shards() -> void:
	var edges: PackedVector2Array = PackedVector2Array()
	var faces: PackedVector2Array = PackedVector2Array()
	var places: PackedVector2Array = PackedVector2Array()
	var rims: PackedColorArray = PackedColorArray()
	var tones: PackedColorArray = PackedColorArray()
	# Pieces lie together: whoever is in the cell of the one before has the same light.
	var lit: Vector2i = Vector2i.MIN
	var light: float = 1.0
	for slot: int in MAX_SHARDS:
		var life: float = _shard_life[slot]
		if life <= 0.0:
			continue
		var cell: Vector2i = Vector2i((_shard_at[slot] / CELL).floor())
		if cell != lit:
			lit = cell
			light = _light(_shard_at[slot])
		var fade: float = minf(life / FADES_AT, 1.0)
		var rock: Color = Color(light, light * 0.94, light * 0.84, fade) * _shard_tint[slot]
		var rim: Color = Color(0.05, 0.035, 0.05, fade)
		if _lying_faces[slot].is_empty():
			var turned: Transform2D = _placed(slot)
			faces.append_array(turned * _shapes[slot])
			edges.append_array(turned * _outlines[slot])
		else:
			faces.append_array(_lying_faces[slot])
			edges.append_array(_lying_edges[slot])
		places.append_array(_pictures[slot])
		_five.fill(rock)
		tones.append_array(_five)
		_five.fill(rim)
		rims.append_array(_five)
	if faces.is_empty():
		return
	var canvas: RID = get_canvas_item()
	var used: PackedInt32Array = _corners.slice(0, faces.size() / SHARD_CORNERS * CORNER_STEP)
	RenderingServer.canvas_item_add_triangle_array(canvas, used, edges, rims)
	RenderingServer.canvas_item_add_triangle_array(
		canvas,
		used,
		faces,
		tones,
		places,
		PackedInt32Array(),
		PackedFloat32Array(),
		MineView.atlas_texture().get_rid()
	)


## Breaks the corners of a piece: its outline, the dark rim round it and what the atlas shows.
func _cut_shard(slot: int, from: Vector2, side: float) -> void:
	var shape: PackedVector2Array = PackedVector2Array()
	var outline: PackedVector2Array = PackedVector2Array()
	var picture: PackedVector2Array = PackedVector2Array()
	var middle: Vector2 = from + Vector2(side, side) * 0.5
	for corner: int in SHARD_CORNERS:
		var way: Vector2 = Vector2.from_angle(float(corner) * TAU / float(SHARD_CORNERS))
		var far: float = side * (0.42 + 0.22 * float((slot * 7 + corner * 5) % 4) / 3.0)
		shape.append(way * far)
		outline.append(way * (far + 0.9))
		picture.append((middle + way * far) / ATLAS_SIZE)
	_shapes[slot] = shape
	_lying_faces[slot] = PackedVector2Array()
	_outlines[slot] = outline
	_pictures[slot] = picture


## Lumpy clouds on the pixel grid side by side, white, thin at the rim.
static func shapes() -> ImageTexture:
	if _clouds != null:
		return _clouds
	var canvas: PixelCanvas = PixelCanvas.new(CLOUD_SIDE * CLOUD_SHAPES, CLOUD_SIDE)
	for shape: int in CLOUD_SHAPES:
		for y: int in CLOUD_SIDE:
			for x: int in CLOUD_SIDE:
				var off: Vector2 = Vector2(x, y) - Vector2(CLOUD_SIDE, CLOUD_SIDE) * 0.5
				var lump: float = 0.07 * sin(off.angle() * 3.0 + float(shape) * 2.0)
				var thick: float = 1.0 - off.length() / (float(CLOUD_SIDE) * (0.4 + lump))
				if thick * 2.0 < PixelCanvas.threshold(x, y):
					continue
				var tone: float = 0.82 + 0.18 * signf(-off.y - off.x * 0.4)
				canvas.dot(shape * CLOUD_SIDE + x, y, Color(tone, tone, tone, 0.55))
	_clouds = canvas.texture()
	return _clouds
