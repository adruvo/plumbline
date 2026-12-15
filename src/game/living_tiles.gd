class_name LivingTiles
extends RefCounted
## Paints the tiles of the Living Rock into a TileAtlas: spongy bone, red sinew, marrow,
## the buds that close a hole, glands full of acid and the skin around the heart. Static.

const ACID: Color = Color("d8ff5a")
const FLESH: Color = Color("e2768a")
const GRUB: Color = Color("f3e3b8")


static func level(kind: int, x: int, y: int, variant: int, big: float, small: float) -> float:
	match kind:
		Tiles.BONE:
			# Pores with a bright rim, like the inside of a bone.
			if small < 0.27:
				return 0.04
			if small < 0.35:
				return 0.88
			return 0.34 + big * 0.36 + small * 0.1
		Tiles.SINEW:
			return _fibre(x, y, variant, small)
		Tiles.CAUL:
			var ring: int = posmod(x + y + roundi(sin(float(x - y) / 28.0 * TAU) * 3.0), 7)
			return 0.12 if ring == 0 else 0.3 + small * 0.4 + (0.2 if ring == 1 else 0.0)
	return 0.25 + big * 0.35 + small * 0.25


## Long fibres that run downwards and wave once per tile. The grooves and the shine are kept
## soft: hard stripes on every tile made the deep rock louder than the miner and the tunnels.
static func _fibre(x: int, y: int, variant: int, small: float) -> float:
	var along: int = posmod(x + roundi(sin(float(y) / 28.0 * TAU) * 2.0), 28)
	var strand: int = along / 4
	var edge: int = along % 4
	if edge == 3:
		return 0.2
	var tone: float = float((strand * 19 + variant * 5) % 7) / 6.0
	var shine: float = 0.14 if edge == 1 else 0.0
	return 0.26 + tone * 0.22 + shine + small * 0.12


static func paint(atlas: TileAtlas, cell: int, kind: int, variant: int) -> void:
	match kind:
		Tiles.BONE, Tiles.SINEW:
			atlas.paint_rock(cell, kind, variant)
		Tiles.MARROW:
			atlas.paint_rock(cell, kind, variant)
			for bead: int in 7:
				var at: Vector2 = Vector2(
					atlas.rng.randi_range(3, 24), atlas.rng.randi_range(3, 24)
				)
				var ramp: Array = TilePalette.RAMPS[kind]
				atlas.paint_round(cell, ramp, at, atlas.rng.randf_range(2.2, 4.4), 0.8)
		Tiles.BUD:
			_bud(atlas, cell, variant)
		Tiles.GLAND:
			atlas.paint_rock(cell, Tiles.BONE, variant)
			_sac(atlas, cell)
		Tiles.NEST:
			_nest(atlas, cell)
		Tiles.CAUL:
			atlas.paint_rock(cell, kind, variant)
			for vein: int in 2:
				_vein(atlas, cell, Vector2i(6 + vein * 14, 0))


## Earth riddled with burrows, and the pale grubs that dug them.
static func _nest(atlas: TileAtlas, cell: int) -> void:
	for y: int in TileAtlas.CELL:
		for x: int in TileAtlas.CELL:
			var crumb: float = 0.3 + atlas.rng.randf() * 0.4
			atlas.px(cell, x, y, atlas.ramp_color(Tiles.NEST, crumb), crumb * 0.5)
	for hole: int in 6:
		var at: Vector2i = Vector2i(5 + (hole % 3) * 9, 8 + (hole / 3) * 12)
		at += Vector2i(atlas.rng.randi_range(-2, 2), atlas.rng.randi_range(-2, 2))
		var reach: float = atlas.rng.randf_range(2.6, 4.0)
		for dy: int in range(-5, 6):
			for dx: int in range(-5, 6):
				var far: float = Vector2(dx, dy).length()
				if far <= reach:
					atlas.px(cell, at.x + dx, at.y + dy, atlas.ramp_color(Tiles.NEST, 0.0), 0.0)
				elif far <= reach + 1.1:
					atlas.px(cell, at.x + dx, at.y + dy, atlas.ramp_color(Tiles.NEST, 0.95), 0.9)
		if hole % 2 == 0:
			_grub(atlas, cell, at)


static func _grub(atlas: TileAtlas, cell: int, at: Vector2i) -> void:
	for part: int in 5:
		var bend: int = roundi(sin(float(part) * 0.9) * 2.0)
		for thick: int in 3:
			var tone: Color = GRUB if thick < 2 else GRUB.darkened(0.35)
			atlas.px(cell, at.x - 2 + part, at.y + bend - 1 + thick, tone, 0.9, 0.35)
	atlas.px(cell, at.x + 2, at.y + roundi(sin(3.6) * 2.0) - 1, Color("5a1c10"), 0.9)


## Folds that close over each other from all sides, with a glow in the seam.
static func _bud(atlas: TileAtlas, cell: int, variant: int) -> void:
	for y: int in TileAtlas.CELL:
		for x: int in TileAtlas.CELL:
			var offset: Vector2 = Vector2(float(x) - 13.5, float(y) - 13.5)
			var turn: float = offset.angle() * 3.0 + offset.length() * 0.42 + float(variant) * 1.4
			var fold: float = 0.5 + 0.5 * sin(turn)
			if fold < 0.1:
				atlas.px(cell, x, y, atlas.ramp_color(Tiles.BUD, 0.95), 0.1, 0.7)
				continue
			var shade: float = 0.12 + fold * 0.62 + atlas.rng.randf() * 0.08
			atlas.px(cell, x, y, atlas.ramp_color(Tiles.BUD, shade), fold, 0.12)


## A round sac in a collar of bone, with darker cells floating in the acid.
static func _sac(atlas: TileAtlas, cell: int) -> void:
	for y: int in TileAtlas.CELL:
		for x: int in TileAtlas.CELL:
			var offset: Vector2 = Vector2(float(x) - 13.5, float(y) - 13.5)
			var reach: float = offset.length()
			if reach > 12.0:
				continue
			if reach > 10.4:
				atlas.px(cell, x, y, atlas.ramp_color(Tiles.GLAND, 0.05), 0.2)
				continue
			var light: float = clampf(0.6 - (offset.x + offset.y * 1.4) / 30.0, 0.0, 1.0)
			atlas.px(cell, x, y, atlas.ramp_color(Tiles.GLAND, light), 1.0 - reach / 14.0, 0.6)
	for drop: int in 6:
		var at: Vector2i = Vector2i(atlas.rng.randi_range(8, 18), atlas.rng.randi_range(8, 19))
		for part: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			atlas.px(cell, at.x + part.x, at.y + part.y, Color("3c5a12"), 0.6, 0.1)
	for glint: int in 3:
		atlas.px(cell, 9 + glint, 8, Color.WHITE, 1.0, 1.0)


static func _vein(atlas: TileAtlas, cell: int, from: Vector2i) -> void:
	for step: int in TileAtlas.CELL:
		var x: int = from.x + roundi(sin(float(step) / 28.0 * TAU) * 3.0)
		atlas.px(cell, x, step, Color("ff9aa6"), 0.9, 0.5)
		atlas.px(cell, x + 1, step, Color("a03050"), 0.6, 0.2)
