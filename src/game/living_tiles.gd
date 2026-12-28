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
		Tiles.FLESH:
			# Thick bundles that cross the rock, one over the other.
			var bundle: float = float(y) + sin(float(x) / 28.0 * TAU) * 3.2
			var line: int = posmod(roundi(bundle), 14)
			var fibre: float = 0.1 if posmod(roundi(bundle * 1.0) + x / 5, 3) == 0 else 0.0
			return (
				0.12
				if line == 0
				else 0.34 + 0.26 * sin(float(line) / 14.0 * PI) + big * 0.16 + fibre
			)
		Tiles.GILL:
			return _scale(x, y, small)
		Tiles.NERVE:
			return nerve_bed(small)
		Tiles.COMB:
			return _wax(x, y, variant, small)
		Tiles.WOUND:
			return _strand(x, y, variant, small)
	return 0.25 + big * 0.35 + small * 0.25


## The soft ground the nerves lie in, see GrownTiles.
static func nerve_bed(small: float) -> float:
	return 0.2 + small * 0.3


## Round scales in rows, each row half a scale over from the one above it.
static func _scale(x: int, y: int, small: float) -> float:
	var row: int = y / 7
	var from: Vector2 = Vector2(float(posmod(x + row % 2 * 7, 14)) - 6.5, float(y % 7) + 3.0)
	var far: float = from.length() / 9.6
	if far > 0.92:
		return 0.14
	return 0.3 + far * 0.42 + small * 0.12 + (0.14 if far > 0.78 else 0.0)


## Six-sided cells of a comb, some deeper than others.
static func _wax(x: int, y: int, variant: int, small: float) -> float:
	var at: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
	var nearest: float = 99.0
	var second: float = 99.0
	var cell: int = 0
	for row: int in range(-1, 4):
		for column: int in range(-1, 4):
			var middle: Vector2 = Vector2(
				float(column) * 14.0 + (7.0 if posmod(row, 2) == 1 else 0.0), float(row) * 14.0
			)
			var far: float = at.distance_to(middle)
			if far < nearest:
				second = nearest
				nearest = far
				cell = posmod(row, 2) * 2 + posmod(column, 2)
			elif far < second:
				second = far
	var rim: float = second - nearest
	if rim < 1.7:
		return 0.9
	var deep: float = float((cell * 3 + variant) % 4) / 4.0
	return 0.2 + deep * 0.24 + (0.0 if rim < 4.0 else 0.12) + small * 0.1


## Turns of old cable lying one over the other, each twisted out of its strands.
static func _strand(x: int, y: int, variant: int, small: float) -> float:
	var turn: int = y / 8
	var across: int = y % 8
	if across == 0:
		return 0.03
	var round_off: float = 1.0 - absf(float(across) - 3.0) / 5.6
	# The strands run slanted over each turn, the other way in every second one.
	var along: int = x + across if turn % 2 == 0 else x - across
	var twist: int = posmod(along + turn * 3, 8)
	var strand: float = [0.0, 0.42, 0.8, 1.0, 0.94, 0.78, 0.56, 0.3][twist]
	var worn: float = 0.12 if (turn * 5 + variant * 3) % 4 == 0 else 0.0
	return clampf(0.08 + round_off * (0.24 + strand * 0.66) - worn + small * 0.06, 0.0, 0.97)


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
		Tiles.BONE, Tiles.SINEW, Tiles.FLESH, Tiles.GILL, Tiles.NERVE, Tiles.COMB, Tiles.WOUND:
			atlas.paint_rock(cell, kind, variant)
		Tiles.AIRSAC:
			atlas.paint_rock(cell, Tiles.GILL, variant)
			_bulb(atlas, cell, [Color("1c5a60"), Color("7fe0d0"), Color("f0fffa")], 0.35)
		Tiles.KNOT:
			atlas.paint_rock(cell, Tiles.NERVE, variant)
			_bulb(atlas, cell, [Color("3a3f9c"), Color("9fb0ff"), Color.WHITE], 0.8)
		Tiles.RESIN:
			atlas.paint_rock(cell, Tiles.COMB, variant)
			_bulb(atlas, cell, [Color("7a4208"), Color("ffb02c"), Color("fff0b0")], 0.55)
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
			sac(atlas, cell)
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


## A healed wound: new skin in soft folds that run on from tile to tile, with a pale seam. Whole
## walls of it grow back, so it is quiet.
static func _bud(atlas: TileAtlas, cell: int, variant: int) -> void:
	for y: int in TileAtlas.CELL:
		for x: int in TileAtlas.CELL:
			var across: float = float(x) / float(TileAtlas.CELL) * TAU
			var down: float = float(y) / float(TileAtlas.CELL)
			var bend: float = 0.05 * sin(across) + 0.03 * sin(across * 2.0 + 1.3)
			var fold: float = 0.5 + 0.5 * sin((down * 3.0 + bend * 3.0) * TAU)
			var seam: float = absf(down + bend - 0.42) * float(TileAtlas.CELL)
			if variant % 2 == 0 and seam < 0.8 and x % 7 != 3:
				atlas.px(cell, x, y, atlas.ramp_color(Tiles.BUD, 0.86), 0.4)
				continue
			var shade: float = 0.36 + fold * 0.18 + atlas.rng.randf() * 0.06
			atlas.px(cell, x, y, atlas.ramp_color(Tiles.BUD, shade), fold * 0.6)


## A round sac in a collar of bone, with darker cells floating in the acid.
static func sac(atlas: TileAtlas, cell: int) -> void:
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


## Something round and full that waits for the drill: a collar, a body, a light on it.
static func _bulb(atlas: TileAtlas, cell: int, tones: PackedColorArray, glow: float) -> void:
	for y: int in TileAtlas.CELL:
		for x: int in TileAtlas.CELL:
			var offset: Vector2 = Vector2(float(x) - 13.5, float(y) - 13.5)
			var reach: float = offset.length() + sin(offset.angle() * 5.0) * 0.7
			if reach > 10.0:
				continue
			if reach > 8.4:
				atlas.px(cell, x, y, tones[0], 0.2, 0.0)
				continue
			var light: float = clampf(0.62 - (offset.x + offset.y * 1.4) / 26.0, 0.0, 1.0)
			atlas.px(cell, x, y, tones[0].lerp(tones[1], light), 1.0 - reach / 14.0, glow * light)
	for glint: Vector2i in [Vector2i(9, 9), Vector2i(10, 9), Vector2i(9, 10), Vector2i(12, 8)]:
		atlas.px(cell, glint.x, glint.y, tones[2], 1.0, 1.0)


static func _vein(atlas: TileAtlas, cell: int, from: Vector2i) -> void:
	for step: int in TileAtlas.CELL:
		var x: int = from.x + roundi(sin(float(step) / 28.0 * TAU) * 3.0)
		atlas.px(cell, x, step, Color("ff9aa6"), 0.9, 0.5)
		atlas.px(cell, x + 1, step, Color("a03050"), 0.6, 0.2)
