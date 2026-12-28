class_name JourneyLocksArt
extends RefCounted
## The tubs and the Locks of the Drowned mine: baths of glazed tile, pipes of copper as thick as a
## man, and round windows with something behind them.

enum { WHEEL = JourneyArt.Piece.FIRST, HATCH, BUOY, BARGE, GATE }

const SAND: PackedColorArray = [
	Color("2c2018"), Color("5c4430"), Color("94704c"), Color("c8a070"), Color("f4dcac")
]
const CORAL: PackedColorArray = [
	Color("341828"), Color("682c3c"), Color("a44c50"), Color("d88470"), Color("fcc8a8")
]
const JADE: PackedColorArray = [
	Color("0c2820"), Color("1c5040"), Color("388068"), Color("6cb490"), Color("c0ecc8")
]
const PEARL: PackedColorArray = [
	Color("201c38"), Color("443c64"), Color("746890"), Color("aca0bc"), Color("ece4ec")
]
const COPPER: PackedColorArray = [
	Color("2c1410"), Color("642c1c"), Color("a4502c"), Color("dc8448"), Color("ffc88c")
]
const DEEP: PackedColorArray = [
	Color("04141c"), Color("0c3040"), Color("185468"), Color("308498"), Color("7cd0d0")
]


static func paint() -> Array[Image]:
	return [
		_tub(), _twins(), _tide(), _hall(), _wheel(), JourneyArt.hatch(), _buoy(), _barge(), _gate()
	]


## Tiles with a border of darker ones every few rows.
static func _tiles(
	canvas: PixelCanvas, ramp: PackedColorArray, other: PackedColorArray, side: int
) -> void:
	var size: Vector2 = Vector2(canvas.image.get_size())
	for y: int in int(size.y):
		var row: int = y / side
		var down: float = (float(y) / size.y - 0.5) * 1.4
		for x: int in int(size.x):
			var column: int = x / side
			var off: Vector2i = Vector2i(x % side, y % side)
			var across: float = (float(x) / size.x - 0.5) * 1.5
			var tone: float = 0.68 - (across * across + down * down) * 0.45
			tone += float((column * 31 + row * 57) % 5) * 0.02
			if off.x == 0 or off.y == 0:
				tone -= 0.26
			elif off.x + off.y < side / 2:
				tone += 0.1
			var band: bool = row % 7 == 3 and (column + row) % 2 == 0
			canvas.dot(x, y, PixelCanvas.blend(other if band else ramp, tone, x, y))


## A pipe with a flange at every end, through these corners.
static func _pipe(canvas: PixelCanvas, points: PackedVector2Array, half: int) -> void:
	for at: int in points.size() - 1:
		var from: Vector2 = points[at]
		var to: Vector2 = points[at + 1]
		var flat: bool = absf(from.y - to.y) < 1.0
		var low: Vector2 = from.min(to)
		var long: int = int(from.distance_to(to))
		for step: int in range(-half, long + half + 1):
			for side: int in range(-half - 1, half + 2):
				var tone: float = 0.78 - absf(float(side) / float(half) + 0.3) * 0.62
				var spot: Vector2 = low + (Vector2(step, side) if flat else Vector2(side, step))
				var rim: bool = absi(side) > half
				var color: Color = PixelCanvas.blend(COPPER, tone, int(spot.x), int(spot.y))
				canvas.dot(int(spot.x), int(spot.y), PixelCanvas.OUTLINE if rim else color)
		for end: float in [0.3, 0.7]:
			var ring: Vector2 = from.lerp(to, end)
			var box: Vector2i = Vector2i(8, half * 2 + 8) if flat else Vector2i(half * 2 + 8, 8)
			var corner: Vector2i = Vector2i(ring) - box / 2
			canvas.rect(corner.x, corner.y, box.x, box.y, PixelCanvas.OUTLINE)
			canvas.rect(corner.x + 1, corner.y + 1, box.x - 2, box.y - 2, COPPER[3])
			canvas.rect(corner.x + 1, corner.y + 1, box.x - 2, 2, COPPER[4])
	for corner: Vector2 in points:
		JourneyArt.ball(canvas, corner, Vector2(half + 3, half + 3), COPPER)


## A round window: the old sea behind it, and a fish.
static func _window(canvas: PixelCanvas, middle: Vector2, radius: float, fish: bool) -> void:
	JourneyArt.ball(canvas, middle, Vector2(radius, radius), HeartLandmarkArt.BRASS)
	var glass: float = radius - 7.0
	for y: int in range(-int(glass), int(glass) + 1):
		for x: int in range(-int(glass), int(glass) + 1):
			var off: Vector2 = Vector2(x, y)
			if off.length() > glass:
				continue
			var at: Vector2i = Vector2i(middle) + Vector2i(x, y)
			var tone: float = (
				0.5 - float(y) / glass * 0.32 + 0.08 * sin(float(x) * 0.3 + float(y) * 0.1)
			)
			if off.length() > glass - 1.5:
				tone = 0.0
			canvas.dot(at.x, at.y, PixelCanvas.blend(DEEP, tone, at.x, at.y))
	for bolt: int in 8:
		var way: Vector2 = Vector2.from_angle(TAU * (float(bolt) + 0.5) / 8.0)
		canvas.disc(middle + way * (radius - 3.5), 1.6, HeartLandmarkArt.BRASS[1])
	if fish:
		var body: Vector2 = middle + Vector2(-2.0, 3.0)
		var half: Vector2 = Vector2(glass * 0.5, glass * 0.26)
		for step: int in int(glass * 0.4):
			var x: int = int(body.x + half.x) + step - 2
			canvas.rect(x, int(body.y) - step / 2, 1, step + 1, DEEP[0])
		JourneyArt.ball(canvas, body, half, DEEP)
		canvas.disc(body - Vector2(half.x * 0.55, 1.0), 2.0, HeartLandmarkArt.BRASS[4])


## Marks for the height of the water, as on a ship.
static func _marks(canvas: PixelCanvas, x: int, rows: Vector2i, side: int) -> void:
	for row: int in range(rows.x, rows.y + 1):
		var y: float = (float(row) + 0.5) * float(JourneyArt.TILE)
		var long: float = 20.0 if row % 5 == 0 else 11.0
		JourneyArt.chalk(canvas, [Vector2(x, y), Vector2(float(x) + long * float(side), y)], 0.8)


static func _new(tiles: Vector2i, seed_value: int) -> PixelCanvas:
	return PixelCanvas.new(tiles.x * JourneyArt.TILE, tiles.y * JourneyArt.TILE, seed_value)


static func _tub() -> Image:
	var canvas: PixelCanvas = _new(Vector2i(17, 17), 41)
	_tiles(canvas, SAND, CORAL, 14)
	_pipe(canvas, [Vector2(118, 0), Vector2(118, 120), Vector2(90, 120)], 11)
	_pipe(canvas, [Vector2(360, 0), Vector2(360, 120), Vector2(390, 120)], 11)
	_window(canvas, Vector2(238, 250), 48.0, true)
	_window(canvas, Vector2(180, 372), 26.0, false)
	_window(canvas, Vector2(300, 372), 26.0, false)
	_marks(canvas, 116, Vector2i(5, 15), 1)
	_marks(canvas, 360, Vector2i(5, 15), -1)
	return canvas.image


## Two baths, and one pipe that joins them.
static func _twins() -> Image:
	var canvas: PixelCanvas = _new(Vector2i(17, 17), 43)
	_tiles(canvas, CORAL, PEARL, 18)
	_pipe(canvas, [Vector2(126, 0), Vector2(126, 404), Vector2(350, 404), Vector2(350, 0)], 13)
	_window(canvas, Vector2(126, 210), 36.0, true)
	_window(canvas, Vector2(350, 290), 36.0, true)
	_marks(canvas, 60, Vector2i(5, 15), 1)
	_marks(canvas, 416, Vector2i(5, 15), -1)
	return canvas.image


## The sea itself is behind this one: it breathes.
static func _tide() -> Image:
	var canvas: PixelCanvas = _new(Vector2i(17, 17), 47)
	_tiles(canvas, JADE, SAND, 16)
	_window(canvas, Vector2(238, 268), 86.0, true)
	for side: float in [-1.0, 1.0]:
		var x: float = 238.0 + side * 112.0
		_pipe(canvas, [Vector2(x, 0), Vector2(x, 88)], 9)
	_marks(canvas, 116, Vector2i(5, 15), 1)
	_marks(canvas, 360, Vector2i(5, 15), -1)
	return canvas.image


static func _hall() -> Image:
	var canvas: PixelCanvas = _new(Vector2i(21, 21), 53)
	_tiles(canvas, PEARL, DEEP, 20)
	for lock: int in 3:
		var y: float = 154.0 + float(lock) * 168.0
		_window(canvas, Vector2(294, y), 46.0 - 4.0 * float(lock), true)
		for side: float in [-1.0, 1.0]:
			_window(canvas, Vector2(294.0 + side * 112.0, y), 24.0, false)
		_marks(canvas, 116, Vector2i(3 + lock * 6, 7 + lock * 6), 1)
		_marks(canvas, 472, Vector2i(3 + lock * 6, 7 + lock * 6), -1)
	_pipe(canvas, [Vector2(56, 40), Vector2(56, 580)], 10)
	return canvas.image


static func _wheel() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(56, 56, 3)
	for y: int in 56:
		for x: int in 56:
			var off: Vector2 = Vector2(x - 28, y - 28)
			var far: float = off.length()
			var spoke: bool = absf(sin(off.angle() * 2.0)) * far < 3.4 and far < 22.0
			if (far > 18.0 and far < 26.0) or spoke or far < 7.0:
				var tone: float = 0.6 - off.dot(Vector2(0.45, 0.6)) / 60.0
				tone += 0.18 if absf(far - 21.0) < 1.5 else 0.0
				canvas.dot(x, y, PixelCanvas.blend(HeartLandmarkArt.POLE, tone, x, y))
	canvas.disc(Vector2(28, 28), 4.0, HeartLandmarkArt.BRASS[4])
	canvas.outline()
	return canvas.image


## Iron, painted red once, with a ring all round it.
static func _buoy() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(72, 74, 5)
	JourneyArt.ball(canvas, Vector2(36, 40), Vector2(29, 29), HeartLandmarkArt.POLE)
	for y: int in range(33, 47):
		for x: int in range(4, 69):
			if absf(float(x) - 36.0) > 32.0:
				continue
			var tone: float = 0.8 - absf(float(x) - 24.0) / 60.0 - absf(float(y) - 38.0) * 0.03
			var rim: bool = y == 33 or y == 46 or absi(x - 36) > 31
			var color: Color = PixelCanvas.blend(PEARL, tone, x, y)
			canvas.dot(x, y, PixelCanvas.OUTLINE if rim else color)
	JourneyArt.ball(canvas, Vector2(36, 9), Vector2(7, 6), HeartLandmarkArt.IRON)
	return canvas.image


## Flat and as wide as the gate: what it carries is ballast, and it is on its way to the last door.
static func _barge() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(136, 60, 7)
	for stone: int in 6:
		var at: Vector2 = Vector2(26 + stone * 17, 22 - (stone % 2) * 5)
		JourneyArt.ball(canvas, at, Vector2(12, 11), HeartLandmarkArt.IRON)
	for y: int in range(26, 58):
		var tucked: float = maxf(float(y - 42), 0.0) * 1.1
		for x: int in range(2 + int(tucked), 134 - int(tucked)):
			var tone: float = 0.74 - float(y - 26) * 0.013 - absf(float(x) - 50.0) * 0.003
			if (y - 26) % 9 == 0:
				tone -= 0.3
			canvas.dot(x, y, PixelCanvas.blend(COPPER, tone, x, y))
	canvas.rect(0, 26, 136, 6, HeartLandmarkArt.BRASS[3])
	canvas.rect(0, 26, 136, 2, HeartLandmarkArt.BRASS[4])
	canvas.outline()
	return canvas.image


static func _gate() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(140, 28, 9)
	canvas.rect(0, 0, 140, 28, PixelCanvas.OUTLINE)
	for half: int in 2:
		var x: int = 1 + half * 70
		canvas.board(x, 1, 68, 26, [COPPER[1], COPPER[2], COPPER[3]])
		for bar: int in 5:
			canvas.rect(x + 4 + bar * 13, 3, 4, 22, HeartLandmarkArt.IRON[2])
			canvas.rect(x + 4 + bar * 13, 3, 1, 22, HeartLandmarkArt.IRON[4])
	return canvas.image
