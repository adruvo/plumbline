class_name BoulderArt
extends RefCounted
## Loose rock painted into the tile atlas: broken blocks with flat faces, each face one tone
## of the ramp, the way the rest of the mine is drawn. Static functions on a TileAtlas.

## From where the light comes, up and a little left.
const LIGHT: Vector2 = Vector2(-0.45, -0.89)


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
