class_name VaultTiles
extends RefCounted
## Paints the tiles of the Magnet Vault into a TileAtlas: tilted iron slabs, rust, magnet
## rock with its field lines, spark veins and pulse stones. Static.

const FIELD: Color = Color("8f78e6")
const FIELD_HOT: Color = Color("cfc2ff")
const ARC: Color = Color("7df9ff")


## Iron slabs that lean to the right. Steel rock has narrow ones with bright edges, magnet
## rock is nearly black.
static func slab_level(kind: int, x: int, y: int, variant: int, small: float) -> float:
	var thick: int = 7 if kind == Tiles.FERRITE else 14
	var along: int = posmod(x + y * 2, 28)
	var slab: int = along / thick
	var edge: int = along % thick
	var tone: float = float((slab * 29 + variant * 11) % 7) / 6.0
	if edge == 0:
		return 0.06
	if edge == 1:
		return 0.95 if kind == Tiles.STEELROCK else 0.62
	var cut: int = (slab * 13 + variant * 7 + 4) % 28
	if y == cut and kind != Tiles.MAGNET:
		return 0.12
	if kind == Tiles.STEELROCK:
		return 0.34 + tone * 0.34 + small * 0.2
	if kind == Tiles.MAGNET:
		return 0.12 + tone * 0.2 + small * 0.2
	return 0.2 + tone * 0.28 + small * 0.34


static func paint(atlas: TileAtlas, cell: int, kind: int, variant: int) -> void:
	match kind:
		Tiles.FERRITE, Tiles.STEELROCK, Tiles.RUST:
			atlas.paint_rock(cell, kind, variant)
			if kind == Tiles.RUST:
				_flakes(atlas, cell)
		Tiles.MAGNET:
			atlas.paint_rock(cell, kind, variant)
			_field(atlas, cell, variant)
		Tiles.SPARK:
			atlas.paint_rock(cell, Tiles.FERRITE, variant)
			for bolt: int in 3:
				_bolt(atlas, cell, Vector2i(4 + bolt * 9 + variant % 3, 1 + bolt * 2))
		Tiles.PULSE:
			atlas.paint_rock(cell, Tiles.FERRITE, variant)
			_coil(atlas, cell)
		Tiles.LOCK:
			atlas.paint_seal(cell, variant, Tiles.LOCK, Color("b9a6ff"))


static func _flakes(atlas: TileAtlas, cell: int) -> void:
	for flake: int in 9:
		var at: Vector2i = Vector2i(atlas.rng.randi_range(1, 23), atlas.rng.randi_range(1, 25))
		for dx: int in atlas.rng.randi_range(2, 4):
			atlas.px(cell, at.x + dx, at.y, atlas.ramp_color(Tiles.RUST, 0.95), 1.0)
			atlas.px(cell, at.x + dx, at.y + 1, atlas.ramp_color(Tiles.RUST, 0.05), 0.1)


## Glowing lines that bow from one pole of the tile to the other, and the two poles. Every
## variant shows another part of the field, so a wall of it does not look like wallpaper.
static func _field(atlas: TileAtlas, cell: int, variant: int) -> void:
	for line: int in 3:
		var bow: float = 4.0 + float(line) * 4.5
		for x: int in range(3, 25):
			var arc: float = sin(float(x - 3) / 21.0 * PI) * bow
			for side: int in [-1, 1]:
				if (
					(line * 5 + variant * 3 + side) % 4 == 0
					or (x + variant * 5 + line * 3) % 9 == 0
				):
					continue
				var y: int = 13 + roundi(arc) * side
				var color: Color = FIELD_HOT if line == variant % 3 else FIELD.darkened(0.2)
				atlas.px(cell, x, y, color.darkened(0.12 * float(line)), 0.9, 0.8 - 0.2 * line)
	if variant % 2 == 1:
		return
	for pole: int in 2:
		for dy: int in range(-3, 4):
			for dx: int in 3:
				var at: Vector2i = Vector2i(1 + dx + pole * 22, 13 + dy)
				var paint_color: Color = Color("ff5c74") if pole == 0 else Color("6fb8ff")
				var rim: bool = absi(dy) == 3
				atlas.px(cell, at.x, at.y, paint_color.darkened(0.5 if rim else 0.0), 1.0, 0.8)


static func _bolt(atlas: TileAtlas, cell: int, from: Vector2i) -> void:
	var at: Vector2i = from
	while at.y < 27:
		var lean: int = 1 if (at.y / 4) % 2 == 0 else -1
		atlas.px(cell, at.x, at.y, Color.WHITE, 0.9, 1.0)
		atlas.px(cell, at.x + 1, at.y, ARC, 0.8, 1.0)
		atlas.px(cell, at.x - 1, at.y, ARC.darkened(0.55), 0.5, 0.5)
		at += Vector2i(lean, 1)
		if at.y % 4 == 0:
			atlas.px(cell, at.x + lean, at.y, ARC, 0.8, 1.0)


## Copper windings around a bright core.
static func _coil(atlas: TileAtlas, cell: int) -> void:
	for y: int in TileAtlas.CELL:
		for x: int in TileAtlas.CELL:
			var reach: float = Vector2(float(x) - 13.5, float(y) - 13.5).length()
			if reach > 12.5:
				continue
			if reach < 3.6:
				atlas.px(cell, x, y, Color("ffe9b0") if reach < 2.2 else Color("ff9a4c"), 1.0, 1.0)
				continue
			var ring: int = int(reach)
			var groove: bool = ring % 3 == 0
			var level: float = 0.08 if groove else 0.55 + float(13 - y) * 0.022
			atlas.px(cell, x, y, atlas.ramp_color(Tiles.PULSE, level), 0.1 if groove else 0.9)
