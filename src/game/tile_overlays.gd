class_name TileOverlays
extends RefCounted
## The parts of the tile atlas that lie over the rock: rims toward a tunnel, the shadow inside
## it, cracks of a tile that was hit and a pile of ore. Static functions on a TileAtlas.

## Steps of each crack that show at each of the three steps of damage.
const CRACK_MAIN: Array[int] = [11, 20, 30]
const CRACK_FORK: Array[int] = [0, 5, 8]
const CRACK_DOWN: Array[int] = [0, 4, 8]
const CRACK_SECOND: Array[int] = [0, 0, 13]


## Rims where rock meets a tunnel, soft shadows where a tunnel meets rock, cracks, ore pile.
static func paint(atlas: TileAtlas) -> void:
	for side: int in 4:
		for shape: int in TileAtlas.VARIANTS:
			_paint_rim(atlas, side, shape)
		for along: int in TileAtlas.CELL:
			for depth: int in 10:
				var fade: float = 1.0 - float(depth) / 10.0
				var shade: Color = Color(0.0, 0.0, 0.0, 0.62 * fade * fade)
				atlas.put(TileAtlas.SHADE_FIRST + side, _side_pixel(side, along, depth), shade)
	for corner: int in 4:
		_paint_corner(atlas, corner)
	for side: int in 4:
		for along: int in TileAtlas.CELL:
			_paint_seam(atlas, side, along)
	for stage: int in 3:
		_paint_crack_stage(atlas, stage)
	for lump: int in 6:
		var at: Vector2i = Vector2i(4 + lump * 3, 22 - (lump % 2) * 3 - (2 if lump == 3 else 0))
		for dy: int in 5:
			for dx: int in 5:
				var corner: bool = (dx == 0 or dx == 4) and (dy == 0 or dy == 4)
				if corner:
					continue
				var shade: float = 1.0 if dx + dy < 4 else 0.65
				if dx == 1 and dy == 1:
					shade = 1.0
				atlas.put(
					TileAtlas.DROP_CELL, at + Vector2i(dx, dy), Color(shade, shade, shade, 1.0)
				)


## The rim of a rock tile toward a tunnel: the rock ends in a broken line, no two alike, with
## a dark outline, then a lit lip on floors and walls, and a shadow under ceilings.
static func _paint_rim(atlas: TileAtlas, side: int, shape: int) -> void:
	var cell: int = TileAtlas.EDGE_FIRST + side * TileAtlas.VARIANTS + shape
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 311 + side * 17 + shape * 5
	var depth_now: int = 2
	var hold: int = 3
	for along: int in TileAtlas.CELL:
		# Steps of one or two pixels that last a while; both ends are the same on every shape.
		hold -= 1
		if hold <= 0:
			depth_now = rng.randi_range(1, 4)
			hold = rng.randi_range(2, 6)
		if along > TileAtlas.CELL - 4:
			depth_now = 2
		for depth: int in depth_now:
			atlas.put(cell, _side_pixel(side, along, depth), Color(0.025, 0.02, 0.035, 0.96))
		if side == 2:
			for depth: int in range(depth_now, depth_now + 7):
				var fade: float = 1.0 - float(depth - depth_now) / 7.0
				atlas.put(cell, _side_pixel(side, along, depth), Color(0.0, 0.0, 0.0, 0.5 * fade))
			continue
		var lip: float = 0.62 if side == 0 else 0.34
		var tone: Color = Color(1.0, 0.93, 0.8)
		atlas.put(cell, _side_pixel(side, along, depth_now), Color(tone, lip))
		atlas.put(cell, _side_pixel(side, along, depth_now + 1), Color(tone, lip * 0.5))
		if side == 0:
			# The lip hangs over the face of the rock.
			for depth: int in range(depth_now + 3, depth_now + 6):
				atlas.put(cell, _side_pixel(side, along, depth), Color(0.0, 0.0, 0.0, 0.16))


## An outer corner of rock with open cells on both sides is worn round: a dark wedge, then a
## lit pixel on the top corners. corner: 0 top left, 1 top right, 2 bottom right, 3 bottom left.
static func _paint_corner(atlas: TileAtlas, corner: int) -> void:
	var cell: int = TileAtlas.CORNER_FIRST + corner
	var last: int = TileAtlas.CELL - 1
	for y: int in 6:
		for x: int in 6:
			var reach: int = x + y
			if reach > 5:
				continue
			var at: Vector2i = Vector2i(x if corner == 0 or corner == 3 else last - x, y)
			if corner >= 2:
				at.y = last - y
			if reach <= 3:
				atlas.put(cell, at, Color(0.02, 0.015, 0.02, 0.95 if reach <= 2 else 0.85))
			elif corner < 2:
				atlas.put(cell, at, Color(1.0, 0.93, 0.8, 0.35 if reach == 4 else 0.15))


## Where two kinds of rock meet: a thin rough joint, so a vein reads as a shape and not as a
## grid of squares.
static func _paint_seam(atlas: TileAtlas, side: int, along: int) -> void:
	var cell: int = TileAtlas.SEAM_FIRST + side
	var rough: int = (along * 5 + side * 7) % 6
	atlas.put(cell, _side_pixel(side, along, 0), Color(0.03, 0.02, 0.03, 0.62))
	if rough < 2:
		atlas.put(cell, _side_pixel(side, along, 1), Color(0.03, 0.02, 0.03, 0.4))
	elif rough == 4 and side != 2:
		atlas.put(cell, _side_pixel(side, along, 1), Color(1.0, 0.95, 0.85, 0.16))


## Damage in three steps. Each step keeps the cracks of the one before and grows them. A crack
## runs in from an edge of the tile and forks, so it reads as broken rock (a star of legs from
## the middle read as a spider).
static func _paint_crack_stage(atlas: TileAtlas, stage: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242
	var cell: int = TileAtlas.CRACK_FIRST + stage
	var dark: Color = Color(0.03, 0.015, 0.03, 0.85)
	var light: Color = Color(1.0, 0.95, 0.85, 0.3)
	# From the left edge across the face, longer with every step.
	var main: Array[Vector2] = _crack_path(rng, Vector2(0.5, 7.5), 0.5, 30)
	_draw_crack(atlas, cell, main, CRACK_MAIN[stage], dark, light)
	var forks: Array[Vector2] = _crack_path(rng, main[9], -0.5, 8)
	_draw_crack(atlas, cell, forks, CRACK_FORK[stage], dark, light)
	var down: Array[Vector2] = _crack_path(rng, main[17], 1.5, 8)
	_draw_crack(atlas, cell, down, CRACK_DOWN[stage], dark, light)
	var second: Array[Vector2] = _crack_path(rng, Vector2(26.5, 3.5), 2.3, 13)
	_draw_crack(atlas, cell, second, CRACK_SECOND[stage], dark, light)
	if stage == 2:
		for chip: int in 6:
			var at: Vector2i = Vector2i(rng.randi_range(4, 22), rng.randi_range(4, 22))
			atlas.put(cell, at, dark)
			atlas.put(cell, at + Vector2i(1, 0), dark)
			atlas.put(cell, at + Vector2i(0, 1), dark)


## The pixels of one crack: a walk of steps that bends a little at every step.
static func _crack_path(
	rng: RandomNumberGenerator, from: Vector2, angle: float, steps: int
) -> Array[Vector2]:
	var path: Array[Vector2] = [from]
	var at: Vector2 = from
	var heading: float = angle
	for step: int in steps:
		heading = clampf(heading + rng.randf_range(-0.45, 0.45), angle - 0.7, angle + 0.7)
		at += Vector2.RIGHT.rotated(heading)
		at = at.clamp(Vector2(1.0, 1.0), Vector2(TileAtlas.CELL - 2, TileAtlas.CELL - 2))
		path.append(at)
	return path


## The first count steps of a crack: one dark pixel with a light lip under it.
static func _draw_crack(
	atlas: TileAtlas, cell: int, path: Array[Vector2], count: int, dark: Color, light: Color
) -> void:
	for index: int in mini(count, path.size()):
		var pixel: Vector2i = Vector2i(roundi(path[index].x), roundi(path[index].y))
		atlas.put(cell, pixel + Vector2i(0, 1), light)
	for index: int in mini(count, path.size()):
		atlas.put(cell, Vector2i(roundi(path[index].x), roundi(path[index].y)), dark)


## Pixel that is depth steps inside the cell from one side: 0 top, 1 right, 2 bottom, 3 left.
static func _side_pixel(side: int, along: int, depth: int) -> Vector2i:
	match side:
		0:
			return Vector2i(along, depth)
		1:
			return Vector2i(TileAtlas.CELL - 1 - depth, along)
		2:
			return Vector2i(along, TileAtlas.CELL - 1 - depth)
	return Vector2i(depth, along)
