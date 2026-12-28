class_name GrownTiles
extends RefCounted
## Rock whose drawing runs on over many tiles: glowing rock and the coals of the bottom, dark
## plates with the glow in the gaps between them, and the nerves of the Living Rock. Drawn once
## over SIDE by SIDE tiles that join at every border; a tile then shows the piece of its place.
## Lines that a tile draws for itself run in right angles and end at its border, and were taken
## for an error.

## How the rock goes on at a corner of a tile: not at all, to the side, up or down, both ways but
## not across the corner, everywhere.
enum Shape { ALONE, ACROSS, DOWN, NOTCH, WHOLE }

## Tiles of one drawing, across and down.
const SIDE: int = 3
const PIXELS: int = SIDE * TileAtlas.CELL
const TILES: int = SIDE * SIDE
const EMBER_CELLS: int = 5 * TILES
const COALS_FIRST: int = EMBER_CELLS + TILES
const COUNT: int = COALS_FIRST + TILES
const HALF: int = TileAtlas.CELL / 2

## Plates across and down in one drawing.
const PLATES: int = 6
## The widest gap between two plates, and the rock beside it that is lit by the glow.
const GAP: float = 3.8
const WARM: float = 4.5
const PLATE: Array[Color] = [
	Color("120c10"), Color("211820"), Color("2f232a"), Color("41313a"), Color("5a454a")
]
const HEAT: Array[Color] = [
	Color("4a150d"), Color("862a10"), Color("c94f17"), Color("ff962f"), Color("ffdd7c")
]
## The coals under the last gate are half burnt out.
const COALS: float = 0.62
const LIT: Color = Color("8a3216")
## Trunks of nerves, how long they grow and how wide they start.
const TRUNKS: int = 4
const LENGTH: int = 74
const TRUNK: float = 2.7

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## For every pixel of the drawing: how far the gap is, which plate it is of, how much of its light
## that plate catches here, and how hot the ground is.
var _gap: PackedFloat32Array = PackedFloat32Array()
var _plate: PackedFloat32Array = PackedFloat32Array()
var _lean: PackedFloat32Array = PackedFloat32Array()
var _warmth: PackedFloat32Array = PackedFloat32Array()
var _nerve: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	_rng.seed = 90417
	for field: PackedFloat32Array in [_gap, _plate, _lean, _warmth, _nerve]:
		field.resize(PIXELS * PIXELS)
	_break_plates()
	for trunk: int in TRUNKS:
		var from: Vector2 = Vector2(float(trunk) + 0.3, _rng.randf() * float(TRUNKS))
		_grow(from * float(PIXELS) / float(TRUNKS), _rng.randf_range(0.9, 2.2), TRUNK, LENGTH)


## The piece of the drawing at this place of the mine.
static func at(x: int, y: int) -> int:
	return posmod(y, SIDE) * SIDE + posmod(x, SIDE)


## What a corner of glowing rock looks like, from whether the rock goes on beside, above or under
## it, and across the corner.
static func corner_of(beside: bool, along: bool, across: bool) -> Shape:
	if beside and along:
		return Shape.WHOLE if across else Shape.NOTCH
	if beside:
		return Shape.ACROSS
	return Shape.DOWN if along else Shape.ALONE


## Paints one of the COUNT cells of this rock into the atlas.
func paint(atlas: TileAtlas, cell: int, which: int) -> void:
	if which < EMBER_CELLS:
		_paint_plates(atlas, cell, which % TILES, which / TILES, 1.0)
	elif which >= COALS_FIRST:
		_paint_plates(atlas, cell, which - COALS_FIRST, Shape.WHOLE, COALS)
	else:
		_paint_nerve(atlas, cell, which - EMBER_CELLS)


## Dark plates; the glow between them is widest and yellow far from the edge of the patch, and
## closes before it reaches other rock.
func _paint_plates(atlas: TileAtlas, cell: int, piece: int, corner: int, most: float) -> void:
	var from: Vector2i = Vector2i(piece % SIDE, piece / SIDE) * TileAtlas.CELL
	for y: int in TileAtlas.CELL:
		for x: int in TileAtlas.CELL:
			var spot: int = (from.y + y) * PIXELS + from.x + x
			var deep: float = _depth(corner, mini(x, 27 - x) + 0.5, mini(y, 27 - y) + 0.5)
			var heat: float = smoothstep(1.5, 10.0, deep + _warmth[spot] * 3.0 - 1.5)
			heat *= most * (0.62 + 0.38 * _warmth[spot])
			var gap: float = _gap[spot]
			var wide: float = GAP * heat
			if gap < wide and heat > 0.1:
				var level: float = clampf(heat * 1.25 - 0.75 * gap / wide, 0.0, 0.99)
				atlas.px(cell, x, y, HEAT[int(level * 5.0)], 0.1, 0.25 + 0.75 * level)
				continue
			var tone: float = 0.3 + _plate[spot] * 0.25
			if gap < wide + 1.6:
				tone = 0.05
			elif gap < wide + 5.0:
				tone += _lean[spot] * 0.3
			var color: Color = PLATE[clampi(int(tone * 5.0), 0, 4)]
			var near: float = 1.0 - (gap - wide) / WARM
			if near > 0.0:
				color = color.lerp(LIT, snappedf(near * heat, 0.25) * 0.6)
			atlas.px(cell, x, y, color, tone + 0.2, 0.0)


## Pixels to the edge of the patch, seen from a corner of a tile with other rock on these sides.
static func _depth(corner: int, x: float, y: float) -> float:
	var middle: float = float(HALF)
	match corner:
		Shape.ALONE:
			return middle - Vector2(middle - x, middle - y).length()
		Shape.ACROSS:
			return y
		Shape.DOWN:
			return x
		Shape.NOTCH:
			return minf(Vector2(x, y).length(), middle)
	return middle


## Plates of all sizes and slants: every pixel belongs to the nearest of some loose points, and
## where the second one is as near there is a gap. The lines are bent, nothing broken is straight.
func _break_plates() -> void:
	var step: float = float(PIXELS) / float(PLATES)
	var points: Array[Vector2] = []
	var tones: PackedFloat32Array = PackedFloat32Array()
	for at_point: int in PLATES * PLATES:
		var loose: Vector2 = Vector2(_rng.randf_range(0.02, 0.98), _rng.randf_range(0.02, 0.98))
		points.append((Vector2(at_point % PLATES, at_point / PLATES) + loose) * step)
		tones.append(_rng.randf())
	var turn: float = TAU / float(PIXELS)
	for y: int in PIXELS:
		for x: int in PIXELS:
			var here: Vector2 = Vector2(x, y)
			here.x += 2.3 * sin(float(y) * turn * 3.0) + 1.2 * sin(float(y) * turn * 7.0 + 1.0)
			here.y += 2.3 * sin(float(x) * turn * 2.0 + 2.0) + 1.2 * sin(float(x) * turn * 6.0)
			var spot: int = y * PIXELS + x
			_place(spot, here, points, tones, step)
			var warm: float = sin(float(x) * turn + 0.7) * sin(float(y) * turn * 2.0)
			warm += 0.6 * sin(float(x + y) * turn * 2.0)
			_warmth[spot] = clampf(0.5 + warm * 0.4, 0.0, 1.0)


func _place(
	spot: int, here: Vector2, points: Array[Vector2], tones: PackedFloat32Array, step: float
) -> void:
	var nearest: float = INF
	var second: float = INF
	var own: int = 0
	var way: Vector2 = Vector2.ZERO
	var column: int = floori(here.x / step)
	var row: int = floori(here.y / step)
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var home: Vector2i = Vector2i(posmod(column + dx, PLATES), posmod(row + dy, PLATES))
			var index: int = home.y * PLATES + home.x
			var turned: Vector2 = Vector2(column + dx - home.x, row + dy - home.y) * step
			var to: Vector2 = here - points[index] - turned
			var far: float = to.length()
			if far < nearest:
				second = nearest
				nearest = far
				own = index
				way = to
			elif far < second:
				second = far
	_gap[spot] = second - nearest
	_plate[spot] = tones[own]
	_lean[spot] = way.normalized().dot(Vector2(-0.55, -0.83))


## A nerve grows on, bends, gets thinner and puts out thinner ones to both sides.
func _grow(from: Vector2, heading: float, wide: float, steps: int) -> void:
	var here: Vector2 = from
	var way: float = heading
	var side: float = 1.0 if _rng.randf() < 0.5 else -1.0
	var fork: int = _rng.randi_range(7, 12)
	for step: int in steps:
		var left: float = 1.0 - float(step) / float(steps)
		var now: float = wide * sqrt(left)
		_dab(here, now)
		way += _rng.randf_range(-0.22, 0.22) + (heading - way) * 0.06
		here += Vector2.RIGHT.rotated(way)
		fork -= 1
		if fork <= 0 and now > 1.0:
			_grow(
				here, way + side * _rng.randf_range(0.6, 1.1), now * 0.66, int(steps * left * 0.45)
			)
			side = -side
			fork = _rng.randi_range(8, 15)


## One step of a nerve: bright in the middle, soft at its sides, over the border of the drawing
## on its other side.
func _dab(here: Vector2, wide: float) -> void:
	var reach: int = ceili(wide) + 1
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var spot: Vector2i = Vector2i(here.round()) + Vector2i(dx, dy)
			var far: float = Vector2(spot).distance_to(here)
			var light: float = (
				clampf(1.0 - far / (wide + 0.6), 0.0, 1.0) * minf(0.45 + wide * 0.4, 1.0)
			)
			var index: int = posmod(spot.y, PIXELS) * PIXELS + posmod(spot.x, PIXELS)
			_nerve[index] = maxf(_nerve[index], light)


func _paint_nerve(atlas: TileAtlas, cell: int, piece: int) -> void:
	var small: PackedFloat32Array = atlas.lattice(Tiles.NERVE, 7)
	var from: Vector2i = Vector2i(piece % SIDE, piece / SIDE) * TileAtlas.CELL
	for y: int in TileAtlas.CELL:
		for x: int in TileAtlas.CELL:
			var light: float = _nerve[(from.y + y) * PIXELS + from.x + x]
			var above: int = (
				posmod(from.y + y - 2, PIXELS) * PIXELS + posmod(from.x + x - 1, PIXELS)
			)
			var level: float = LivingTiles.nerve_bed(atlas.sample(small, 7, x, y))
			if light > 0.12:
				level = maxf(level, 0.4 + light * 0.62)
			elif _nerve[above] > 0.3:
				# It lies on the rock and throws a shadow.
				level = 0.05
			atlas.px(cell, x, y, atlas.ramp_color(Tiles.NERVE, minf(level, 0.97)), level)
