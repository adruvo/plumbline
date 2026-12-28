class_name JourneyScalesArt
extends RefCounted
## The scales and the Balance of the Faulted mine: plates of ochre stone that slid past each other,
## iron that has weighed for a hundred years, and light in the crack behind it.

enum {
	PAN = JourneyArt.Piece.FIRST, BEAM, GREAT_BEAM, COLUMN, GREAT_PAN, STONES, RUBBLE, STONE, HATCH
}

const BEDS: PackedColorArray = [
	Color("2c1c18"), Color("54382a"), Color("866040"), Color("b88c54"), Color("e4c078")
]
const LAYERS: PackedFloat32Array = [0.0, 0.16, -0.08, 0.1, -0.14, 0.06]
## The plates of the second and of the third place.
const ROSE: PackedColorArray = [
	Color("2c1420"), Color("542838"), Color("864a54"), Color("b87870"), Color("e8b49c")
]
const SLATE: PackedColorArray = [
	Color("18222c"), Color("2c4450"), Color("4a6c74"), Color("789c98"), Color("bcd8c4")
]
const GLOW: PackedColorArray = [
	Color("7c4818"), Color("c07c28"), Color("f0b04c"), Color("fce09c"), Color("fffae0")
]


static func paint() -> Array[Image]:
	return [
		_place(330.0, BEDS),
		_place(150.0, ROSE),
		_place(286.0, SLATE),
		_hall(),
		_pan(84, 22),
		_beam(12, 14),
		_beam(19, 22),
		_column(),
		_pan(84, 26),
		_stones(),
		_rubble(),
		_stone(),
		JourneyArt.hatch()
	]


## Slanting plates; right of the crack all of them lie deeper.
static func _plates(
	canvas: PixelCanvas, crack_at: float, drop: int, bright: float, ramp: PackedColorArray = BEDS
) -> void:
	var size: Vector2 = Vector2(canvas.image.get_size())
	for y: int in int(size.y):
		var crack: float = crack_at + float(absi(posmod(y, 60) - 30)) * 0.9 - float(y) * 0.12
		var down: float = (float(y) / size.y - 0.5) * 1.4
		for x: int in int(size.x):
			var off: float = float(x) - crack
			var gap: float = absf(off)
			if gap < 12.0:
				canvas.dot(x, y, PixelCanvas.blend(GLOW, 1.0 - gap / 12.0, x, y))
				continue
			if gap < 14.0:
				canvas.dot(x, y, PixelCanvas.OUTLINE)
				continue
			var slope: float = 0.18 if off > 0.0 else -0.12
			var row: float = float(y - (drop if off > 0.0 else 0)) + float(x) * slope
			row += sin(float(x) * 0.031) * 5.0
			var bed: int = floori(row / 34.0)
			var place: float = posmod(row, 34.0)
			var side: float = (float(x) / size.x - 0.5) * 1.6
			var tone: float = bright - (side * side + down * down) * 0.45
			tone += LAYERS[posmod(bed, LAYERS.size())] + maxf(0.0, 0.3 - gap / 160.0)
			if place < 1.0:
				tone -= 0.3
			elif place < 3.0:
				tone += 0.14
			canvas.dot(x, y, PixelCanvas.blend(ramp, tone, x, y))


static func _place(crack: float, ramp: PackedColorArray) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(17 * JourneyArt.TILE, 8 * JourneyArt.TILE, 21)
	_plates(canvas, crack, 20, 0.56, ramp)
	for x: int in [34, 430]:
		canvas.post(x, 28, 12, 150, JourneyArt.TIMBER)
	canvas.board(28, 28, 420, 12, JourneyArt.TIMBER)
	# Two pans on one line: that is all there is to know.
	JourneyArt.chalk(canvas, [Vector2(96, 96), Vector2(132, 96)])
	JourneyArt.chalk(canvas, [Vector2(96, 104), Vector2(132, 104)])
	JourneyArt.chalk(canvas, [Vector2(344, 96), Vector2(380, 96)])
	JourneyArt.chalk(canvas, [Vector2(344, 104), Vector2(380, 104)])
	return canvas.image


static func _hall() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(29 * JourneyArt.TILE, 13 * JourneyArt.TILE, 23)
	_plates(canvas, 440.0, 44, 0.66)
	for x: int in [96, 716]:
		JourneyArt.pillar(canvas, Rect2i(x - 15, 34, 30, 240), BEDS)
	for x: int in [196, 616]:
		JourneyArt.chain(canvas, Vector2(x, 0), Vector2(x, 150), HeartLandmarkArt.IRON)
	JourneyArt.ball(canvas, Vector2(196, 168), Vector2(20, 22), HeartLandmarkArt.IRON)
	JourneyArt.ball(canvas, Vector2(616, 168), Vector2(20, 22), HeartLandmarkArt.IRON)
	return canvas.image


static func _pan(wide: int, high: int) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(wide, high, 25)
	var half: float = float(wide) * 0.5 - 2.0
	for y: int in range(2, high):
		var share: float = float(y - 2) / float(high - 3)
		var reach: float = half * sqrt(maxf(1.0 - share * share, 0.0))
		for x: int in range(-ceili(reach) - 1, ceili(reach) + 2):
			var rim: bool = absf(float(x)) > reach
			var tone: float = 0.7 - share * 0.4 - float(x) / half * 0.25
			var color: Color = PixelCanvas.blend(HeartLandmarkArt.BRASS, tone, x + 50, y)
			canvas.dot(wide / 2 + x, y, PixelCanvas.OUTLINE if rim else color)
	canvas.rect(0, 0, wide, 4, PixelCanvas.OUTLINE)
	canvas.rect(1, 1, wide - 2, 2, HeartLandmarkArt.BRASS[4])
	return canvas.image


## A beam so many tiles long, thickest in the middle.
static func _beam(tiles: int, thick: int) -> Image:
	var wide: int = tiles * JourneyArt.TILE
	var canvas: PixelCanvas = PixelCanvas.new(wide, thick + 4, 27)
	for x: int in wide:
		var off: float = absf(float(x) / float(wide) - 0.5) * 2.0
		var half: float = float(thick) * 0.5 * (1.0 - off * 0.5)
		for y: int in range(-ceili(half) - 1, ceili(half) + 2):
			var rim: bool = absf(float(y)) > half or x == 0 or x == wide - 1
			var tone: float = 0.62 - float(y) / half * 0.32
			if posmod(x, JourneyArt.TILE) < 2:
				tone -= 0.3
			var row: int = thick / 2 + 2 + y
			var color: Color = PixelCanvas.blend(HeartLandmarkArt.IRON, tone, x, row)
			canvas.dot(x, row, PixelCanvas.OUTLINE if rim else color)
	for rivet: int in tiles:
		var at: Vector2 = Vector2(float(rivet) * 28.0 + 14.0, float(thick) * 0.5 + 2.0)
		canvas.disc(at, 2.4, PixelCanvas.OUTLINE)
		canvas.disc(at, 1.5, HeartLandmarkArt.BRASS[4])
	return canvas.image


## Carries the small scales.
static func _column() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(44, 150, 29)
	JourneyArt.pillar(canvas, Rect2i(14, 16, 16, 134), HeartLandmarkArt.IRON)
	JourneyArt.ball(canvas, Vector2(22, 14), Vector2(12, 12), HeartLandmarkArt.BRASS)
	return canvas.image


static func _stones() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(64, 34, 31)
	for stone: Vector3 in [
		Vector3(14, 24, 10),
		Vector3(32, 22, 12),
		Vector3(50, 25, 9),
		Vector3(24, 10, 9),
		Vector3(41, 11, 8)
	]:
		JourneyArt.ball(canvas, Vector2(stone.x, stone.y), Vector2(stone.z, stone.z * 0.8), BEDS)
	return canvas.image


static func _rubble() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(40, 30, 33)
	for stone: Vector3 in [Vector3(12, 20, 10), Vector3(28, 20, 9), Vector3(20, 10, 8)]:
		JourneyArt.ball(canvas, Vector2(stone.x, stone.y), Vector2(stone.z, stone.z * 0.8), BEDS)
	return canvas.image


## Cut to size, with room for its marks.
static func _stone() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(28, 26, 39)
	canvas.rect(2, 1, 24, 24, PixelCanvas.OUTLINE)
	canvas.rect(1, 3, 26, 20, PixelCanvas.OUTLINE)
	for y: int in range(2, 24):
		for x: int in range(2, 26):
			var tone: float = 0.8 - float(y) * 0.02 - float(x) * 0.012
			tone += 0.15 if y < 4 else 0.0
			canvas.dot(x, y, PixelCanvas.blend(SLATE, tone, x, y))
	return canvas.image
