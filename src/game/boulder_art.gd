class_name BoulderArt
extends RefCounted
## Loose rock painted into the tile atlas: broken blocks with flat faces, each face one tone
## of the ramp, the way the rest of the mine is drawn. Static functions on a TileAtlas.

## From where the light comes, up and a little left.
const LIGHT: Vector2 = Vector2(-0.45, -0.89)

const GAS: Array[Color] = [Color("16240f"), Color("465c22"), Color("b8d94a"), Color("f2ffc0")]
const SIZES: PackedFloat32Array = [4.4, 3.3, 2.7, 2.2, 1.7, 1.7]


## A block with a flat top face and a ring of side faces. corners: how many sides it has.
static func block(
	atlas: TileAtlas, cell: int, center: Vector2, radius: float, corners: int
) -> void:
	var rng: RandomNumberGenerator = atlas.rng
	var rim: PackedVector2Array = PackedVector2Array()
	var top: PackedVector2Array = PackedVector2Array()
	var turn: float = rng.randf() * TAU
	for corner: int in corners:
		var angle: float = turn + (float(corner) + rng.randf_range(-0.22, 0.22)) * TAU / corners
		var out: Vector2 = Vector2.from_angle(angle) * radius * rng.randf_range(0.88, 1.12)
		# It lies on its flattest side.
		out.y = minf(out.y, radius * 0.9)
		out = out.clampf(-radius, radius)
		rim.append(center + out)
		top.append(center + out * rng.randf_range(0.42, 0.6) + LIGHT * radius * 0.16)
	for y: int in TileAtlas.CELL:
		for x: int in TileAtlas.CELL:
			var at: Vector2 = Vector2(x, y)
			if not Geometry2D.is_point_in_polygon(at, rim):
				continue
			_pixel(atlas, cell, at, rim, top)


static func _pixel(
	atlas: TileAtlas, cell: int, at: Vector2, rim: PackedVector2Array, top: PackedVector2Array
) -> void:
	var ramp: Array = TilePalette.RAMPS[Tiles.BOULDER]
	var level: int = 3
	var height: float = 0.95
	var edge: float = 99.0
	if not Geometry2D.is_point_in_polygon(at, top):
		var face: int = _face(at, rim, top)
		var next: int = (face + 1) % rim.size()
		var normal: Vector2 = (rim[next] - rim[face]).orthogonal().normalized()
		if normal.dot((rim[face] + rim[next]) * 0.5 - (top[face] + top[next]) * 0.5) < 0.0:
			normal = -normal
		level = clampi(roundi(1.7 + normal.dot(LIGHT) * 1.9), 0, 4)
		var close: Vector2 = Geometry2D.get_closest_point_to_segment(at, rim[face], rim[next])
		edge = at.distance_to(close)
		height = 0.35 + minf(edge * 0.09, 0.5)
		var ridge: Vector2 = Geometry2D.get_closest_point_to_segment(at, rim[face], top[face])
		if at.distance_to(ridge) < 0.6:
			level = clampi(level + 1, 0, 4)
	elif atlas.rng.randf() < 0.1:
		level = 2
	var color: Color = Color(str(ramp[level]))
	if edge < 1.1:
		color = Color("16120f")
		height = 0.1
	atlas.px(cell, int(at.x), int(at.y), color, height)


## The side face a pixel lies on.
static func _face(at: Vector2, rim: PackedVector2Array, top: PackedVector2Array) -> int:
	for side: int in rim.size():
		var next: int = (side + 1) % rim.size()
		var quad: PackedVector2Array = [rim[side], rim[next], top[next], top[side]]
		if Geometry2D.is_point_in_polygon(at, quad):
			return side
	return 0


## A gem with cut faces in a socket of dark rock, so ore stands off its host.
static func gem(atlas: TileAtlas, cell: int, colors: Array, center: Vector2i, radius: int) -> void:
	var reach: int = radius + 2
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var far: float = float(absi(dx)) * 1.05 + float(absi(dy)) * 0.95
			var x: int = center.x + dx
			var y: int = center.y + dy
			if far > float(radius) + 1.9:
				continue
			if far > float(radius) + 0.4:
				atlas.px(cell, x, y, Color("120c10"), 0.12)
				continue
			var tone: int = 1
			if dx + dy < -1 and dx <= 0:
				tone = 2
			elif dx + dy > 1:
				tone = 0
			if dx == -1 and dy <= 0 and dy > -radius:
				tone = 3
			var glow: float = [0.22, 0.5, 0.75, 1.0][tone]
			atlas.px(cell, x, y, Color(str(colors[tone])), 0.95, glow)


## Gas that is shut in the rock, as round bubbles: what looked like threads was read as writing.
static func bubbles(atlas: TileAtlas, cell: int, variant: int) -> void:
	for bubble: int in 6:
		var turn: float = float(bubble) * 2.4 + float(variant) * 1.3
		var at: Vector2 = Vector2(13.5, 13.5) + Vector2.from_angle(turn) * (2.5 + bubble * 1.75)
		var wide: float = SIZES[bubble]
		for y: int in range(floori(at.y - wide) - 1, ceili(at.y + wide) + 2):
			for x: int in range(floori(at.x - wide) - 1, ceili(at.x + wide) + 2):
				var from: Vector2 = Vector2(x, y) - at
				var far: float = from.length() / wide
				if far > 1.25:
					continue
				var shine: float = -from.dot(Vector2(0.5, 0.86)) / wide
				# A thin bright skin round something dim: a bubble. Full and shining it was a gem.
				var level: int = 0
				if far <= 1.0:
					level = 2 if far > 0.68 else 1
				if shine > 0.32 and far > 0.3 and far < 0.66:
					level = 3
				atlas.px(cell, x, y, GAS[level], 0.2 + float(level) * 0.15, float(level) * 0.3)
