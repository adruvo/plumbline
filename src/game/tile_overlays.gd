class_name TileOverlays
extends RefCounted
## The parts of the tile atlas that lie over the rock: rims toward a tunnel, the shadow inside
## it, cracks of a tile that was hit and a pile of ore. Static functions on a TileAtlas.


## Rims where rock meets a tunnel, soft shadows where a tunnel meets rock, cracks, ore pile.
static func paint(atlas: TileAtlas) -> void:
	for side: int in 4:
		for along: int in TileAtlas.CELL:
			_paint_rim(atlas, side, along)
			for depth: int in 10:
				var fade: float = 1.0 - float(depth) / 10.0
				var shade: Color = Color(0.0, 0.0, 0.0, 0.62 * fade * fade)
				atlas.put(TileAtlas.SHADE_FIRST + side, _side_pixel(side, along, depth), shade)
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


## The rim of a rock tile toward a tunnel: a rough dark outline, then a lit lip on floors
## and walls, and a shadow under ceilings.
static func _paint_rim(atlas: TileAtlas, side: int, along: int) -> void:
	var rough: int = (along * 7 + side * 3) % 5
	var cell: int = TileAtlas.EDGE_FIRST + side
	atlas.put(cell, _side_pixel(side, along, 0), Color(0.02, 0.015, 0.02, 0.92))
	atlas.put(
		cell, _side_pixel(side, along, 1), Color(0.02, 0.015, 0.02, 0.9 if rough < 3 else 0.5)
	)
	if side == 2:
		for depth: int in range(2, 8):
			var fade: float = 1.0 - float(depth - 2) / 6.0
			atlas.put(cell, _side_pixel(side, along, depth), Color(0.0, 0.0, 0.0, 0.42 * fade))
		return
	var lip: float = 0.5 if side == 0 else 0.24
	var start: int = 2 if rough < 3 else 3
	atlas.put(cell, _side_pixel(side, along, start), Color(1.0, 0.93, 0.8, lip))
	atlas.put(cell, _side_pixel(side, along, start + 1), Color(1.0, 0.93, 0.8, lip * 0.55))
	if rough == 1:
		atlas.put(cell, _side_pixel(side, along, start + 2), Color(1.0, 0.93, 0.8, lip * 0.3))


## Damage in three steps. Each step keeps the cracks of the one before and grows them.
static func _paint_crack_stage(atlas: TileAtlas, stage: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242
	var cell: int = TileAtlas.CRACK_FIRST + stage
	var dark: Color = Color(0.03, 0.015, 0.03, 0.95)
	var light: Color = Color(1.0, 0.95, 0.85, 0.4)
	for branch: int in 7:
		var angle: float = float(branch) * TAU / 7.0 + rng.randf_range(-0.3, 0.3)
		var reach: int = rng.randi_range(5, 7) + stage * 4
		var at: Vector2 = Vector2(13.5, 13.5) + Vector2.RIGHT.rotated(angle) * 1.5
		var active: bool = branch < 3 + stage * 2
		for step: int in reach:
			angle += rng.randf_range(-0.5, 0.5)
			at += Vector2.RIGHT.rotated(angle)
			if not active:
				continue
			var pixel: Vector2i = Vector2i(roundi(at.x), roundi(at.y))
			atlas.put(cell, pixel + Vector2i(1, 1), light)
			atlas.put(cell, pixel, dark)
			atlas.put(cell, pixel + Vector2i(1, 0), dark)
	if stage == 2:
		for chip: int in 6:
			var at: Vector2i = Vector2i(rng.randi_range(4, 22), rng.randi_range(4, 22))
			atlas.put(cell, at, dark)
			atlas.put(cell, at + Vector2i(1, 0), dark)
			atlas.put(cell, at + Vector2i(0, 1), dark)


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
