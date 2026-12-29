class_name JourneySecondArt
extends RefCounted
## Pictures of what comes in the second halves of the places: rats, the eel, crabs of iron and the
## balls for the guns. Painted together with the place they belong to, see JourneyArt.

enum Piece {
	RAT,
	RAT_LOADED,
	SMALL_PAN,
	STOPPER,
	EEL,
	BELL,
	BALL_BLUE,
	BALL_RED,
	CRAB_BLUE,
	CRAB_RED,
	WEIGHT,
	INGOT,
	SACK,
	ROLLER,
	TOAD,
	SHELL,
	PLATE_BLUE,
	PLATE_RED,
	CRATE,
	LAMP,
	LAMP_LIT,
}

const FUR: PackedColorArray = [
	Color("241814"), Color("46302a"), Color("705044"), Color("9c7864"), Color("ccac94")
]
const SKIN: PackedColorArray = [
	Color("0c2420"), Color("164840"), Color("2c7864"), Color("58b088"), Color("b0ecb8")
]
const CORK: PackedColorArray = [
	Color("2c1a10"), Color("5c3820"), Color("8c5c34"), Color("bc8850"), Color("e4bc84")
]
const TOAD_SKIN: PackedColorArray = [
	Color("1c2410"), Color("38481c"), Color("64782c"), Color("94a848"), Color("d0d47c")
]
const PEARL: PackedColorArray = [
	Color("38283c"), Color("745468"), Color("b08c98"), Color("dcc0c0"), Color("fff4ec")
]
const FLAME: PackedColorArray = [
	Color("7a3410"), Color("c8641c"), Color("f4a030"), Color("ffd870"), Color("fff8d8")
]


static func paint() -> Array[Image]:
	return [
		_rat(false),
		_rat(true),
		_small_pan(),
		_stopper(),
		_eel(),
		_bell(),
		_ball(JourneyPolesArt.BLUE_IRON, true),
		_ball(HeartLandmarkArt.POLE, false),
		_crab(JourneyPolesArt.BLUE_IRON, true),
		_crab(HeartLandmarkArt.POLE, false),
		_weight(),
		_ingot(),
		_sack(),
		_roller(),
		_toad(),
		_shell(),
		_plate(JourneyPolesArt.BLUE_IRON, true),
		_plate(HeartLandmarkArt.POLE, false),
		_crate(),
		_lamp(false),
		_lamp(true),
	]


## Head down on the chain, tail up.
static func _rat(loaded: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(34, 46, 5)
	for step: int in 16:
		canvas.rect(17 + int(3.0 * sin(float(step) * 0.5)), step, 2, 2, FUR[3])
	JourneyArt.ball(canvas, Vector2(17, 23), Vector2(9, 11), FUR)
	JourneyArt.ball(canvas, Vector2(17, 34), Vector2(7, 7), FUR)
	for side: int in [-1, 1]:
		canvas.disc(Vector2(17 + side * 7, 29), 3.4, FUR[1])
		canvas.disc(Vector2(17 + side * 7, 29), 2.0, Color("d88c84"))
		canvas.rect(17 + side * 4 - 1, 34, 2, 3, Color("fff0a0"))
		canvas.rect(17 + side * 9 - 1, 19, 3, 3, FUR[3])
		canvas.rect(17 + side * 9 - 1, 27, 3, 3, FUR[3])
	canvas.rect(16, 40, 3, 2, Color("e0948c"))
	if loaded:
		JourneyArt.ball(canvas, Vector2(17, 42), Vector2(6, 4), HeartLandmarkArt.BRASS)
	canvas.outline()
	return canvas.image


static func _small_pan() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(48, 40, 7)
	for step: int in 22:
		canvas.rect(23 - step, 4 + step, 2, 2, HeartLandmarkArt.IRON[3])
		canvas.rect(23 + step, 4 + step, 2, 2, HeartLandmarkArt.IRON[3])
	for y: int in range(26, 36):
		var half: int = 22 - (y - 26) * 2
		for x: int in range(24 - half, 24 + half):
			var tone: float = 0.8 - float(y - 26) * 0.05 - absf(float(x) - 16.0) * 0.012
			canvas.dot(x, y, PixelCanvas.blend(HeartLandmarkArt.BRASS, tone, x, y))
	canvas.outline()
	return canvas.image


static func _stopper() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(36, 34, 9)
	for y: int in range(12, 31):
		var half: int = 14 - (y - 12) / 4
		for x: int in range(18 - half, 18 + half):
			var tone: float = (
				0.72 - float(x - 12) * 0.02 + (0.12 if (x * 7 + y * 3) % 11 == 0 else 0.0)
			)
			canvas.dot(x, y, PixelCanvas.blend(CORK, tone, x, y))
	for step: int in 30:
		var way: Vector2 = Vector2.from_angle(TAU * float(step) / 30.0) * Vector2(6, 6)
		canvas.rect(17 + int(way.x), 7 + int(way.y), 2, 2, HeartLandmarkArt.IRON[4])
	canvas.outline()
	return canvas.image


## Its head and as much of the body as shows over the water; it looks to the right.
static func _eel() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(76, 48, 11)
	for step: int in 58:
		var share: float = float(step) / 57.0
		var at: Vector2 = Vector2(6.0 + 50.0 * share, 30.0 - 15.0 * sin(share * PI * 1.1))
		JourneyArt.ball(canvas, at, Vector2(5.0 + 4.0 * share, 6.0 + 4.0 * share), SKIN)
	JourneyArt.ball(canvas, Vector2(60, 28), Vector2(12, 9), SKIN)
	canvas.disc(Vector2(62, 23), 3.0, Color("fff4a8"))
	canvas.rect(62, 22, 2, 3, PixelCanvas.OUTLINE)
	canvas.rect(58, 32, 14, 2, PixelCanvas.OUTLINE)
	for tooth: int in 4:
		canvas.rect(60 + tooth * 3, 32, 1, 3, Color("f4fce8"))
	canvas.outline()
	return canvas.image


static func _bell() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(30, 34, 13)
	for y: int in range(4, 27):
		var half: float = 4.0 + 8.0 * pow(float(y - 4) / 22.0, 1.6)
		for x: int in range(15 - int(half), 15 + int(half)):
			var tone: float = 0.8 - absf(float(x) - 11.0) * 0.05 - (0.2 if y > 23 else 0.0)
			canvas.dot(x, y, PixelCanvas.blend(HeartLandmarkArt.BRASS, tone, x, y))
	canvas.disc(Vector2(15, 28), 2.6, HeartLandmarkArt.IRON[3])
	canvas.outline()
	return canvas.image


## The sign of the pole, ring or cross, on something round.
static func _mark(canvas: PixelCanvas, middle: Vector2, tone: Color, round_one: bool) -> void:
	for y: int in range(-7, 8):
		for x: int in range(-7, 8):
			var far: float = Vector2(x, y).length()
			var ring: bool = far > 3.6 and far < 6.4
			var cross: bool = mini(absi(x), absi(y)) < 2 and far < 6.8
			if ring if round_one else cross:
				canvas.dot(int(middle.x) + x, int(middle.y) + y, tone)


static func _ball(ramp: PackedColorArray, round_one: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(36, 36, 15)
	JourneyArt.ball(canvas, Vector2(18, 18), Vector2(14, 14), ramp)
	_mark(canvas, Vector2(18, 18), ramp[4], round_one)
	canvas.outline()
	return canvas.image


static func _crab(ramp: PackedColorArray, round_one: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(64, 42, 17)
	for side: int in [-1, 1]:
		for leg: int in 3:
			var from: Vector2 = Vector2(32 + side * 12, 26 + leg * 2)
			for step: int in 12:
				var at: Vector2 = (
					from + Vector2(side * step, absf(float(step) - 5.0) - 4.0 + leg * 2)
				)
				canvas.rect(int(at.x), int(at.y), 2, 3, HeartLandmarkArt.IRON[2])
		JourneyArt.ball(canvas, Vector2(32 + side * 22, 13), Vector2(7, 6), HeartLandmarkArt.IRON)
		canvas.rect(32 + side * 24 - 1, 6, 3, 6, PixelCanvas.OUTLINE)
		canvas.disc(Vector2(32 + side * 6, 9), 2.6, Color("fff0a0"))
		canvas.rect(32 + side * 6, 9, 1, 2, PixelCanvas.OUTLINE)
	JourneyArt.ball(canvas, Vector2(32, 23), Vector2(17, 12), ramp)
	_mark(canvas, Vector2(32, 23), ramp[4], round_one)
	canvas.outline()
	return canvas.image


static func _weight() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(28, 34, 19)
	for y: int in range(9, 31):
		var half: int = 8 + (y - 9) / 6
		for x: int in range(14 - half, 14 + half):
			var tone: float = 0.74 - float(x - 8) * 0.024 - float(y - 9) * 0.006
			canvas.dot(x, y, PixelCanvas.blend(HeartLandmarkArt.BRASS, tone, x, y))
	canvas.disc(Vector2(14, 6), 4.6, HeartLandmarkArt.BRASS[3])
	canvas.disc(Vector2(14, 6), 2.0, PixelCanvas.OUTLINE)
	canvas.rect(10, 17, 8, 2, HeartLandmarkArt.BRASS[1])
	canvas.outline()
	return canvas.image


static func _ingot() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(58, 26, 21)
	for y: int in range(3, 23):
		var half: int = 19 + (y - 3) / 3
		for x: int in range(29 - half, 29 + half):
			var tone: float = 0.8 - float(y) * 0.018 + (0.16 if y < 7 else 0.0)
			canvas.dot(x, y, PixelCanvas.blend(JourneyPolesArt.RUST, tone, x, y))
	canvas.outline()
	return canvas.image


static func _sack() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(34, 38, 23)
	JourneyArt.ball(canvas, Vector2(17, 25), Vector2(12, 10), CORK)
	for y: int in range(4, 15):
		var half: int = 3 + absi(y - 11)
		canvas.rect(17 - half, y, half * 2, 1, PixelCanvas.blend(CORK, 0.7, 17, y))
	canvas.rect(12, 11, 10, 2, HeartLandmarkArt.BRASS[3])
	canvas.outline()
	return canvas.image


static func _roller() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(52, 52, 27)
	JourneyArt.ball(canvas, Vector2(26, 26), Vector2(21, 21), HeartLandmarkArt.IRON)
	for bolt: int in 8:
		var way: Vector2 = Vector2.from_angle(TAU * float(bolt) / 8.0) * 16.0
		canvas.disc(Vector2(26, 26) + way, 2.0, HeartLandmarkArt.IRON[4])
	canvas.disc(Vector2(26, 26), 9.0, HeartLandmarkArt.IRON[1])
	canvas.outline()
	return canvas.image


## It looks to the right.
static func _toad() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(60, 46, 29)
	JourneyArt.ball(canvas, Vector2(27, 29), Vector2(22, 14), TOAD_SKIN)
	JourneyArt.ball(canvas, Vector2(13, 36), Vector2(11, 7), TOAD_SKIN)
	JourneyArt.ball(canvas, Vector2(44, 20), Vector2(12, 10), TOAD_SKIN)
	for wart: int in 9:
		var spot: Vector2 = Vector2(10 + (wart * 7) % 30, 19 + (wart * 5) % 14)
		canvas.disc(spot, 1.6, TOAD_SKIN[4])
	canvas.disc(Vector2(45, 11), 5.0, TOAD_SKIN[3])
	canvas.disc(Vector2(46, 11), 3.2, Color("ffe07c"))
	canvas.rect(45, 11, 4, 1, PixelCanvas.OUTLINE)
	canvas.rect(40, 25, 15, 1, PixelCanvas.OUTLINE)
	for leg: int in [36, 42]:
		canvas.rect(leg, 36, 4, 6, TOAD_SKIN[2])
		canvas.rect(leg - 1, 41, 7, 2, TOAD_SKIN[3])
	canvas.outline()
	return canvas.image


static func _shell() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(38, 32, 31)
	for half: int in 2:
		for y: int in 11:
			var wide: int = int(15.0 * sqrt(1.0 - pow(float(y) / 11.0, 2.0)))
			for x: int in range(19 - wide, 19 + wide):
				var rib: float = 0.2 if (x - 19 + y * signi(x - 19) / 3) % 5 == 0 else 0.0
				var row: int = 12 - y if half == 0 else 19 + y
				canvas.dot(x, row, PixelCanvas.blend(PEARL, 0.75 - rib - y * 0.02, x, row))
	canvas.rect(6, 13, 26, 6, Color("5c2c44"))
	canvas.disc(Vector2(19, 16), 4.6, PEARL[4])
	canvas.disc(Vector2(17, 14), 1.6, Color.WHITE)
	canvas.outline()
	return canvas.image


static func _plate(ramp: PackedColorArray, round_one: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(52, 20, 33)
	for y: int in range(2, 18):
		for x: int in range(3, 49):
			var tone: float = 0.7 - float(y) * 0.02 + (0.2 if y < 5 else 0.0)
			canvas.dot(x, y, PixelCanvas.blend(ramp, tone, x, y))
	for bolt: int in [7, 44]:
		canvas.disc(Vector2(bolt, 10), 1.8, HeartLandmarkArt.IRON[4])
	_mark(canvas, Vector2(26, 10), ramp[4], round_one)
	canvas.outline()
	return canvas.image


static func _crate() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(38, 34, 35)
	for y: int in range(3, 31):
		for x: int in range(3, 35):
			var tone: float = 0.62 - (0.3 if y % 7 == 3 else 0.0) + 0.1 * sin(float(x) * 0.7)
			canvas.dot(x, y, PixelCanvas.blend(CORK, tone, x, y))
	for band: int in [6, 28]:
		canvas.rect(band, 3, 4, 28, HeartLandmarkArt.IRON[3])
	for step: int in 18:
		canvas.rect(10 + step, 7 + step, 2, 3, CORK[4])
	canvas.outline()
	return canvas.image


## A miner's lamp of brass with a glass in a cage.
static func _lamp(lit: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(26, 38, 37)
	canvas.rect(11, 2, 4, 4, HeartLandmarkArt.BRASS[2])
	for y: int in range(6, 12):
		var half: int = 3 + (y - 6)
		for x: int in range(13 - half, 13 + half):
			var tone: float = 0.85 - float(x - 5) * 0.045
			canvas.dot(x, y, PixelCanvas.blend(HeartLandmarkArt.BRASS, tone, x, y))
	for y: int in range(12, 29):
		for x: int in range(6, 20):
			var far: float = Vector2(float(x) - 12.5, (float(y) - 21.0) * 0.8).length()
			var tone: float = 1.05 - far * 0.09 if lit else 0.34 - far * 0.03
			canvas.dot(
				x, y, PixelCanvas.blend(JourneySwingArt.GLASS if not lit else FLAME, tone, x, y)
			)
	for bar: int in [6, 12, 19]:
		canvas.rect(bar, 12, 1, 17, HeartLandmarkArt.BRASS[1])
	canvas.board(4, 29, 18, 6, HeartLandmarkArt.BRASS)
	canvas.outline()
	return canvas.image
