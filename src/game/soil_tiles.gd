class_name SoilTiles
extends RefCounted
## Paints the beds of the topsoil into a TileAtlas: smooth folded clay, rippled sand, blocks of
## chalk with flint in them, coal that glints, earth full of roots and stone under moss; and the
## drumskin of the Living Rock. Static functions on a TileAtlas.

const ROOT: Color = Color("b89a6a")
const ROOT_DARK: Color = Color("5e472c")
const FLINT: Color = Color("343648")
const GLINT: Color = Color("dce8ff")
const TUFT: PackedColorArray = [Color("2f6b3a"), Color("5fae4a"), Color("b4e070")]
const STITCH: Color = Color("6a2a34")


static func level(kind: int, x: int, y: int, variant: int, big: float, small: float) -> float:
	match kind:
		Tiles.CLAY:
			# Folds that run on from tile to tile.
			var fold: float = float(y) + sin(float(x) / 28.0 * TAU) * 2.4
			var line: int = posmod(roundi(fold), 7)
			if line == 0:
				return 0.2 + small * 0.12
			return 0.42 + float(posmod(roundi(fold) / 7, 2)) * 0.12 + big * 0.22 + small * 0.1
		Tiles.SAND:
			var ripple: float = float(y) + sin(float(x) / 14.0 * TAU) * 0.9
			var step: int = posmod(roundi(ripple), 4)
			return 0.42 + big * 0.26 + (0.16 if step == 0 else 0.0) - (0.1 if step == 3 else 0.0)
		Tiles.CHALK:
			var row: int = y / 14
			var joint: bool = y % 14 == 13 or posmod(x + row * 14 + variant * 3, 28) == 27
			return 0.28 if joint else 0.6 + big * 0.24 + small * 0.12
		Tiles.COAL:
			var slope: int = posmod(x + y * 2 + variant * 5, 14)
			if slope == 0 or small < 0.2:
				return 0.04
			return 0.2 + big * 0.3 + (0.34 if slope == 1 and small > 0.5 else 0.0)
		Tiles.HUMUS:
			return 0.18 + big * 0.42 + small * 0.24
		Tiles.MOSS:
			return 0.1 if absf(big - 0.5) < 0.04 else 0.22 + big * 0.3 + small * 0.16
	var far: float = Vector2(float(x) - 13.5, float(y) - 13.5).length()
	return 0.34 + 0.3 * float(posmod(roundi(far), 5) != 0) + small * 0.16


static func paint(atlas: TileAtlas, cell: int, kind: int, variant: int) -> void:
	atlas.paint_rock(cell, kind, variant)
	var rng: RandomNumberGenerator = atlas.rng
	match kind:
		Tiles.CLAY:
			for pebble: int in 3:
				var at: Vector2 = Vector2(rng.randi_range(4, 23), rng.randi_range(4, 23))
				atlas.paint_round(cell, TilePalette.RAMPS[Tiles.CLAY], at, 1.8, 0.6)
		Tiles.CHALK:
			for flint: int in 1 + variant % 2:
				var at: Vector2i = Vector2i(rng.randi_range(4, 21), rng.randi_range(4, 21))
				for x: int in 5:
					for y: int in 3:
						if (x == 0 or x == 4) and y != 1:
							continue
						var tone: Color = FLINT.lightened(0.25) if y == 0 else FLINT
						atlas.px(cell, at.x + x, at.y + y, tone, 0.9 - 0.2 * float(y))
		Tiles.SAND:
			for grain: int in 16:
				var bright: bool = grain % 3 != 0
				var tone: Color = atlas.ramp_color(kind, 0.95 if bright else 0.15)
				atlas.px(cell, rng.randi_range(1, 26), rng.randi_range(1, 26), tone, 0.7)
		Tiles.COAL:
			for glint: int in 3:
				var at: Vector2i = Vector2i(rng.randi_range(3, 24), rng.randi_range(3, 24))
				atlas.px(cell, at.x, at.y, GLINT, 1.0, 0.04)
				atlas.px(cell, at.x + 1, at.y, Color("6d7a94"), 0.8)
		Tiles.HUMUS:
			for root: int in 2:
				_root(atlas, cell, Vector2(rng.randf_range(3.0, 25.0), 0.0), 26)
			_root(atlas, cell, Vector2(rng.randf_range(3.0, 25.0), 9.0), 9)
		Tiles.MOSS:
			for tuft: int in 7:
				_tuft(atlas, cell, Vector2i(rng.randi_range(2, 24), rng.randi_range(3, 25)))
		Tiles.SKIN:
			for stitch: int in 7:
				for side: int in 2:
					var along: int = 2 + stitch * 4
					var at: Vector2i = Vector2i(along, 1 if side == 0 else 25)
					atlas.px(cell, at.x, at.y, STITCH, 0.2)
					atlas.px(cell, at.x, at.y + 1, STITCH, 0.2)


static func _root(atlas: TileAtlas, cell: int, from: Vector2, steps: int) -> void:
	var at: Vector2 = from
	var lean: float = atlas.rng.randf_range(-0.5, 0.5)
	for step: int in steps:
		var x: int = roundi(at.x)
		atlas.px(cell, x, roundi(at.y), ROOT, 0.95)
		atlas.px(cell, x + 1, roundi(at.y), ROOT_DARK, 0.3)
		lean = clampf(lean + atlas.rng.randf_range(-0.45, 0.45), -0.9, 0.9)
		at += Vector2(lean, 1.0)


static func _tuft(atlas: TileAtlas, cell: int, at: Vector2i) -> void:
	for x: int in range(-2, 3):
		var tall: int = 2 + atlas.rng.randi_range(0, 2) - absi(x) / 2
		for y: int in tall:
			var tone: Color = TUFT[mini(tall - 1 - y, 2) if y > 0 else 0]
			atlas.px(cell, at.x + x, at.y - y, tone, 0.6 + 0.1 * float(y))
