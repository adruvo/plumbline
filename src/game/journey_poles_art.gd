class_name JourneyPolesArt
extends RefCounted
## The lanes and the crane of the Iron mine: walls of plate, coils of copper wire, and magnets that
## are painted by their pole: a round one in blue, a cross in red.

enum { ANVIL = JourneyArt.Piece.FIRST, HATCH, BLUE, RED, CLAMP, MAGNET, TROLLEY, PLATE, CABIN }

const BLUE_IRON: PackedColorArray = [
	Color("0c1838"), Color("18386c"), Color("2c64ac"), Color("5c9ce0"), Color("b8e0ff")
]
const STEEL: PackedColorArray = [
	Color("181c24"), Color("323c48"), Color("566470"), Color("84949c"), Color("c0ccd0")
]
const RUST: PackedColorArray = [
	Color("24140c"), Color("4c2c1c"), Color("7c4c30"), Color("ac744c"), Color("dcac80")
]
const VIOLET: PackedColorArray = [
	Color("1a1430"), Color("362c58"), Color("5c5088"), Color("8c80b8"), Color("c8c0e8")
]


static func paint() -> Array[Image]:
	return [
		_lanes(17, STEEL, [Vector2(238, 56)]),
		_lanes(21, RUST, [Vector2(168, 56), Vector2(420, 56)]),
		_lanes(17, VIOLET, [Vector2(118, 400), Vector2(358, 400)]),
		_hall(),
		_anvil(),
		JourneyArt.hatch(),
		_plate_of(BLUE_IRON, true),
		_plate_of(HeartLandmarkArt.POLE, false),
		_clamp(),
		_magnet(),
		_trolley(),
		_sheet(),
		_cabin()
	]


## Sheets of iron, riveted at their edges.
static func _sheets(canvas: PixelCanvas, ramp: PackedColorArray, sheet: Vector2i) -> void:
	var size: Vector2 = Vector2(canvas.image.get_size())
	for y: int in int(size.y):
		var row: int = y / sheet.y
		var down: float = (float(y) / size.y - 0.5) * 1.4
		for x: int in int(size.x):
			var along: int = x + (row % 2) * sheet.x / 2
			var off: Vector2i = Vector2i(along % sheet.x, y % sheet.y)
			var across: float = (float(x) / size.x - 0.5) * 1.5
			var tone: float = 0.66 - (across * across + down * down) * 0.42
			tone += float((along / sheet.x * 41 + row * 23) % 5) * 0.03
			tone += 0.05 * sin(float(along) * 0.05 + float(y) * 0.21)
			var rivet: Vector2i = Vector2i(off.x % 14, off.y % 14)
			var rim: bool = off.x < 12 or off.y < 12
			if off.x < 1 or off.y < 1:
				tone -= 0.34
			elif rim and rivet.x > 5 and rivet.x < 9 and rivet.y > 5 and rivet.y < 9:
				tone += 0.24 if rivet.y < 7 else -0.16
			canvas.dot(x, y, PixelCanvas.blend(ramp, tone, x, y))


## A coil: turns of copper wire round a core.
static func _coil(canvas: PixelCanvas, middle: Vector2, half: Vector2) -> void:
	var from: Vector2i = Vector2i(middle - half)
	canvas.rect(from.x - 5, from.y - 7, int(half.x) * 2 + 10, 7, PixelCanvas.OUTLINE)
	canvas.rect(from.x - 4, from.y - 6, int(half.x) * 2 + 8, 5, STEEL[3])
	canvas.rect(from.x - 5, from.y + int(half.y) * 2, int(half.x) * 2 + 10, 7, PixelCanvas.OUTLINE)
	canvas.rect(from.x - 4, from.y + int(half.y) * 2 + 1, int(half.x) * 2 + 8, 5, STEEL[2])
	for y: int in int(half.y) * 2:
		for x: int in int(half.x) * 2:
			var side: float = absf(float(x) / half.x - 0.75)
			var tone: float = 0.82 - side * 0.6 - (0.34 if y % 7 == 0 else 0.0)
			tone += 0.14 if y % 7 == 2 else 0.0
			var at: Vector2i = from + Vector2i(x, y)
			canvas.dot(at.x, at.y, PixelCanvas.blend(JourneyLocksArt.COPPER, tone, at.x, at.y))


static func _lanes(wide: int, ramp: PackedColorArray, coils: PackedVector2Array) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(wide * JourneyArt.TILE, 17 * JourneyArt.TILE, 61)
	_sheets(canvas, ramp, Vector2i(112, 84))
	for coil: Vector2 in coils:
		_coil(canvas, coil, Vector2(30, 22))
	return canvas.image


## A hall for engines: girders, a window of light and the bays in the floor.
static func _hall() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(27 * JourneyArt.TILE, 16 * JourneyArt.TILE, 67)
	_sheets(canvas, STEEL, Vector2i(126, 112))
	for x: int in [98, 266, 476, 644]:
		JourneyArt.pillar(canvas, Rect2i(x - 9, 34, 18, 380), RUST)
	for side: float in [-1.0, 1.0]:
		_coil(canvas, Vector2(378.0 + side * 196.0, 196), Vector2(38, 52))
	var middle: Vector2 = Vector2(378, 190)
	for ring: int in 5:
		for step: int in 260:
			var way: Vector2 = Vector2.from_angle(TAU * float(step) / 260.0)
			var at: Vector2 = (
				middle + way * Vector2(44.0 + 13.0 * float(ring), 62.0 + 11.0 * float(ring))
			)
			var warm: bool = way.x > 0.0
			var ramp: PackedColorArray = HeartLandmarkArt.POLE if warm else BLUE_IRON
			if (step + ring * 3) % 6 < 4:
				canvas.rect(int(at.x), int(at.y), 2, 2, ramp[3])
	JourneyArt.ball(canvas, middle, Vector2(38, 54), HeartLandmarkArt.IRON)
	return canvas.image


static func _anvil() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(64, 40, 3)
	for y: int in range(4, 38):
		var half: float = 27.0 if y < 15 else (11.0 if y < 27 else 20.0)
		for x: int in range(32 - int(half), 32 + int(half)):
			var tone: float = 0.7 - float(y) * 0.011 - float(x - 32) * 0.007
			tone += 0.2 if y < 7 else 0.0
			canvas.dot(x, y, PixelCanvas.blend(HeartLandmarkArt.IRON, tone, x, y))
	for step: int in 9:
		canvas.rect(5 - step / 2, 5 + step / 3, 4, 7 - step / 2, HeartLandmarkArt.IRON[3])
	canvas.outline()
	return canvas.image


## A magnet in the wall of a lane, one tile high. round: the sign of the blue pole.
static func _plate_of(ramp: PackedColorArray, round_one: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(26, 28, 5)
	canvas.rect(0, 0, 26, 28, PixelCanvas.OUTLINE)
	for y: int in range(1, 27):
		for x: int in range(1, 25):
			var tone: float = 0.62 - float(y) * 0.008 - absf(float(x) - 9.0) * 0.012
			canvas.dot(x, y, PixelCanvas.blend(ramp, tone, x, y))
	for y: int in 28:
		for x: int in 26:
			var off: Vector2 = Vector2(float(x) - 12.5, float(y) - 13.5)
			var ring: bool = off.length() > 4.6 and off.length() < 8.2
			var cross: bool = minf(absf(off.x), absf(off.y)) < 1.8 and off.length() < 8.4
			if ring if round_one else cross:
				canvas.dot(x, y, ramp[4])
	return canvas.image


## Shut, it holds a bolt of the door; two jaws.
static func _clamp() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(34, 34, 7)
	for y: int in range(3, 31):
		for x: int in range(3, 31):
			var off: Vector2 = Vector2(x - 17, y - 17)
			var far: float = off.length()
			if far > 13.5 or (far < 6.0 and absf(off.y) > 1.5):
				continue
			var tone: float = 0.66 - off.dot(Vector2(0.4, 0.6)) / 34.0
			canvas.dot(x, y, PixelCanvas.blend(HeartLandmarkArt.BRASS, tone, x, y))
	canvas.outline()
	return canvas.image


## The horseshoe of the crane, one leg blue and one red.
static func _magnet() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(96, 70, 9)
	for y: int in 70:
		for x: int in 96:
			var off: Vector2 = Vector2(x - 48, y - 40)
			var bow: bool = off.y < 0.0 and off.length() < 36.0 and off.length() > 17.0
			var leg: bool = off.y >= 0.0 and off.y < 26.0 and absf(absf(off.x) - 26.5) < 9.5
			if not bow and not leg:
				continue
			var tone: float = 0.7 - absf(off.length() - 24.0) * 0.024 - float(y) * 0.002
			var ramp: PackedColorArray = BLUE_IRON if off.x < 0.0 else HeartLandmarkArt.POLE
			if off.y > 14.0:
				ramp = HeartLandmarkArt.IRON
				tone += 0.2
			canvas.dot(x, y, PixelCanvas.blend(ramp, tone, x, y))
	canvas.outline()
	return canvas.image


static func _trolley() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(92, 34, 11)
	canvas.board(4, 8, 84, 18, [RUST[1], RUST[3], RUST[4]])
	for x: int in [18, 74]:
		JourneyArt.ball(canvas, Vector2(x, 8), Vector2(7, 7), HeartLandmarkArt.IRON)
	JourneyArt.ball(canvas, Vector2(46, 24), Vector2(9, 8), HeartLandmarkArt.BRASS)
	return canvas.image


## One of the plates that lie on the chamber: five tiles wide, and nobody carries that.
static func _sheet() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(140, 26, 13)
	canvas.board(0, 0, 140, 26, [STEEL[1], STEEL[3], STEEL[4]])
	for bolt: int in 9:
		canvas.disc(Vector2(10 + bolt * 15, 13), 3.0, PixelCanvas.OUTLINE)
		canvas.disc(Vector2(10 + bolt * 15, 12), 1.8, HeartLandmarkArt.BRASS[4])
	return canvas.image


## Where he works the crane: a seat behind bars, two levers.
static func _cabin() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(64, 60, 15)
	canvas.board(2, 48, 60, 10, [RUST[1], RUST[2], RUST[3]])
	canvas.board(2, 2, 60, 8, [RUST[1], RUST[2], RUST[3]])
	for x: int in [3, 56]:
		canvas.rect(x, 10, 5, 38, RUST[2])
		canvas.rect(x, 10, 1, 38, RUST[4])
	for x: int in [40, 50]:
		canvas.rect(x, 30, 2, 18, HeartLandmarkArt.IRON[3])
		var knob: PackedColorArray = BLUE_IRON if x == 40 else HeartLandmarkArt.POLE
		canvas.disc(Vector2(x + 1, 28), 4.0, knob[3])
	canvas.outline()
	return canvas.image
