class_name JourneyEarArt
extends RefCounted
## The places of the Living mine: walls of flesh with ribs and nerves in them, drums of skin, eyes
## that sleep, valves and mouths. See JourneyEarPlay.

enum {
	DRUM = JourneyArt.Piece.FIRST,
	HATCH,
	HEARTLET,
	EYE_SHUT,
	EYE_OPEN,
	PEARL,
	VALVE,
	MOUTH_SHUT,
	MOUTH_OPEN,
	WORM_HEAD,
	WORM_PART,
	SPARK,
	LID
}

const FLESH: PackedColorArray = [
	Color("1c0c18"), Color("421a30"), Color("702c42"), Color("a04c58"), Color("d08478")
]
const PLUM: PackedColorArray = [
	Color("140e22"), Color("2c1e44"), Color("4c3464"), Color("745488"), Color("a888b0")
]
const MOSS: PackedColorArray = [
	Color("0c1a1a"), Color("1a3a34"), Color("30604e"), Color("5a8c6a"), Color("98c08c")
]
const BONE: PackedColorArray = [
	Color("3c3034"), Color("786860"), Color("b0a088"), Color("dcd0ac"), Color("fcf8dc")
]
const SKIN: PackedColorArray = HeartLandmarkArt.SHELL
const NERVE: PackedColorArray = [
	Color("0c3838"), Color("186c64"), Color("30ac90"), Color("74e4b8"), Color("d8ffe8")
]
const T: int = JourneyArt.TILE


static func paint() -> Array[Image]:
	return [
		_drum_place(),
		_choir_place(),
		_pace_place(),
		_ear_hall(),
		_drum(),
		_lid(),
		_heartlet(),
		_eye(false),
		_eye(true),
		_pearl(),
		_valve(),
		_mouth(false),
		_mouth(true),
		_worm(true),
		_worm(false),
		_spark(),
		_lid()
	]


## Muscle: long strands that run side by side and part round knots.
static func _strands(canvas: PixelCanvas, ramp: PackedColorArray, turn: float) -> void:
	var size: Vector2 = Vector2(canvas.image.get_size())
	for y: int in int(size.y):
		for x: int in int(size.x):
			var u: float = float(x) * cos(turn) + float(y) * sin(turn)
			var v: float = float(y) * cos(turn) - float(x) * sin(turn)
			var bend: float = sin(v * 0.021 + sin(u * 0.013) * 1.6) * 16.0
			var strand: float = absf(sin((u + bend) * 0.105))
			var fine: float = sin((u + bend) * 0.46 + v * 0.03) * 0.05
			var away: Vector2 = Vector2(float(x) / size.x - 0.5, float(y) / size.y - 0.5) * 1.55
			var tone: float = 0.24 + strand * 0.34 + fine - away.length_squared() * 0.42
			canvas.dot(x, y, PixelCanvas.blend(ramp, tone, x, y))


static func _curve(
	canvas: PixelCanvas,
	points: PackedVector2Array,
	thick: float,
	ramp: PackedColorArray,
	taper: float = 0.0
) -> void:
	var curve: Curve2D = Curve2D.new()
	for at: int in points.size():
		var before: Vector2 = points[maxi(at - 1, 0)]
		var after: Vector2 = points[mini(at + 1, points.size() - 1)]
		var way: Vector2 = (after - before) * 0.2
		curve.add_point(points[at], -way, way)
	var line: PackedVector2Array = curve.get_baked_points()
	for pass_of: int in 2:
		for at: int in line.size():
			var share: float = float(at) / float(line.size())
			var wide: float = thick * (1.0 - taper * share)
			if pass_of == 0:
				canvas.disc(line[at], wide + 1.6, PixelCanvas.OUTLINE)
				continue
			canvas.disc(line[at], wide, ramp[1])
			canvas.disc(line[at] - Vector2(wide, wide) * 0.2, wide * 0.72, ramp[2])
			canvas.disc(line[at] - Vector2(wide, wide) * 0.36, wide * 0.36, ramp[3])


## Ribs that hold a place open, from both walls.
static func _ribs(canvas: PixelCanvas, rows: PackedInt32Array, reach: float) -> void:
	var wide: float = float(canvas.image.get_width())
	for row: int in rows:
		for side: float in [-1.0, 1.0]:
			var root: Vector2 = Vector2(wide * 0.5 + side * wide * 0.5, float(row))
			var points: PackedVector2Array = [
				root,
				root + Vector2(-side * reach * 0.5, -20.0),
				root + Vector2(-side * reach * 0.86, 4.0),
				root + Vector2(-side * reach, 34.0)
			]
			_curve(canvas, points, 8.0, BONE, 0.55)


## A place with a drum: nerves run to it from a small heart in the wall.
static func _nerve(canvas: PixelCanvas, points: PackedVector2Array) -> void:
	_curve(canvas, points, 3.0, NERVE)


static func _drum_place() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(17 * T, 15 * T, 91)
	_strands(canvas, FLESH, 0.35)
	_ribs(canvas, [96, 208, 312], 150.0)
	_nerve(
		canvas,
		[Vector2(9.5 * T, 7.5 * T), Vector2(200, 230), Vector2(140, 150), Vector2(3 * T, 5.5 * T)]
	)
	return canvas.image


static func _choir_place() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(19 * T, 15 * T, 93)
	_strands(canvas, PLUM, -0.5)
	var middle: float = 9.5 * float(T)
	_nerve(
		canvas, [Vector2(3.2 * T, 2.0 * T), Vector2(4.5 * T, 6.0 * T), Vector2(8.0 * T, 8.5 * T)]
	)
	_nerve(
		canvas, [Vector2(15.8 * T, 2.0 * T), Vector2(14.5 * T, 6.0 * T), Vector2(11.0 * T, 8.5 * T)]
	)
	_nerve(
		canvas,
		[
			Vector2(3.5 * T, 13.0 * T),
			Vector2(6.0 * T, 11.6 * T),
			Vector2(middle, 11.4 * T),
			Vector2(middle, 10.0 * T)
		]
	)
	return canvas.image


static func _pace_place() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(17 * T, 15 * T, 95)
	_strands(canvas, MOSS, 1.2)
	for spot: Vector2 in [
		Vector2(4.5, 3.5), Vector2(12.5, 3.5), Vector2(4.5, 11.5), Vector2(12.5, 11.5)
	]:
		_nerve(
			canvas,
			[
				Vector2(8.5, 7.5) * float(T),
				(spot + Vector2(8.5, 8.4)) * 0.5 * float(T),
				spot * float(T)
			]
		)
		canvas.disc(spot * float(T), 22.0, PixelCanvas.OUTLINE)
		canvas.disc(spot * float(T), 20.0, MOSS[0])
	return canvas.image


## An ear as large as the hall: he hangs where it hears best.
static func _ear_hall() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(25 * T, 17 * T, 97)
	_strands(canvas, FLESH, 0.1)
	var middle: Vector2 = Vector2(12.5 * float(T), 8.2 * float(T))
	for y: int in range(20, 15 * T):
		for x: int in range(3 * T, 22 * T):
			var off: Vector2 = (Vector2(x, y) - middle) / Vector2(238.0, 192.0)
			# Its folds wind inwards.
			var far: float = off.length() * (1.0 + 0.1 * sin(off.angle() - 0.8))
			if far > 1.0:
				continue
			var fold: float = sin(far * 19.0 - off.angle() * 1.0)
			var tone: float = 0.34 + fold * 0.26 + (far - 0.5) * 0.3 - off.dot(Vector2(0.12, 0.2))
			var color: Color = PixelCanvas.blend(SKIN, tone, x, y)
			if far > 0.978:
				color = PixelCanvas.OUTLINE
			elif far < 0.3:
				color = PixelCanvas.blend(FLESH, far * 1.1, x, y)
			canvas.dot(x, y, color)
	return canvas.image


## Skin stretched over a ring of bone, seen from the side he strikes it: it points to the right.
static func _drum() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(30, 44, 3)
	for y: int in range(3, 41):
		var up: float = (float(y) - 22.0) / 19.0
		var half: int = roundi(sqrt(1.0 - up * up) * 7.0)
		canvas.rect(6, y, 8 + half, 1, SKIN[2])
		canvas.rect(10 + half, y, 4, 1, SKIN[4])
		canvas.rect(6, y, 3, 1, SKIN[1])
	for y: int in range(1, 43):
		canvas.rect(2, y, 6, 1, BONE[3] if y % 9 > 1 else BONE[1])
		canvas.rect(2, y, 2, 1, BONE[4])
	canvas.outline()
	return canvas.image


static func _heartlet() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(36, 36, 3)
	for y: int in 36:
		for x: int in 36:
			var u: float = (float(x) - 17.5) / 13.0
			var v: float = (16.5 - float(y)) / 13.0
			var shape: float = pow(u * u + v * v - 0.72, 3.0) - u * u * v * v * v
			if shape < 0.0:
				var tone: float = 0.6 - u * 0.28 + v * 0.26
				canvas.dot(x, y, PixelCanvas.blend(HeartLandmarkArt.POLE, tone, x, y))
	canvas.rect(11, 11, 4, 3, HeartLandmarkArt.POLE[4])
	canvas.outline()
	return canvas.image


static func _eye(is_open: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(48, 36, 3)
	for y: int in range(3, 33):
		for x: int in range(3, 45):
			var off: Vector2 = Vector2((float(x) - 23.5) / 20.0, (float(y) - 17.5) / 14.0)
			if off.length() > 1.0:
				continue
			var lid: float = absf(off.y) - (1.0 - off.x * off.x) * 0.62
			if is_open and lid < 0.0:
				var pupil: float = Vector2(off.x * 2.6, off.y * 0.9).length()
				var iris: float = Vector2(off.x * 1.5, off.y).length()
				var color: Color = Color("fff0b0")
				if pupil < 0.34:
					color = PixelCanvas.OUTLINE
				elif iris < 0.55:
					color = Color("f0a020") if iris > 0.4 else Color("ffd040")
				canvas.dot(x, y, color)
				continue
			var tone: float = 0.56 - off.x * 0.2 - off.y * 0.3
			if not is_open and absf(off.y - (0.24 - off.x * off.x * 0.3)) < 0.08:
				tone = 0.0
			canvas.dot(x, y, PixelCanvas.blend(FLESH, tone + 0.12, x, y))
	canvas.outline()
	return canvas.image


static func _pearl() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(22, 22, 3)
	JourneyArt.ball(canvas, Vector2(11, 11), Vector2(8, 8), NERVE)
	canvas.rect(7, 6, 3, 3, Color.WHITE)
	return canvas.image


## Half a valve, a tile wide and as long as the half of a place; the other one is turned round.
static func _valve() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(T, 7 * T, 3)
	for y: int in 7 * T:
		var share: float = float(y) / float(7 * T)
		var half: float = 11.0 - share * share * 4.0
		if y > 7 * T - 12:
			half *= float(7 * T - y) / 12.0
		var middle: float = 14.0 + sin(float(y) * 0.05) * 1.6
		for x: int in range(int(middle - half), int(middle + half) + 1):
			var tone: float = 0.7 - absf(float(x) - middle + 3.0) / 14.0
			tone += 0.12 * sin(float(y) * 0.35 + float(x) * 0.3)
			canvas.dot(x, y, PixelCanvas.blend(SKIN, tone * 0.84, x, y))
	canvas.outline()
	return canvas.image


static func _mouth(is_open: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(58, 58, 3)
	for y: int in 58:
		for x: int in 58:
			var off: Vector2 = Vector2(float(x) - 28.5, float(y) - 28.5)
			var far: float = off.length()
			var lip: float = 26.0 + sin(off.angle() * 9.0) * 1.4
			var hole: float = 16.0 if is_open else 4.0
			if far > lip:
				continue
			if far < hole:
				canvas.dot(x, y, PixelCanvas.blend(FLESH, 0.1 + far * 0.012, x, y))
				continue
			var tone: float = (
				0.6 + sin(off.angle() * 14.0) * 0.12 - off.dot(Vector2(0.4, 0.6)) * 0.014
			)
			canvas.dot(x, y, PixelCanvas.blend(SKIN, tone, x, y))
	if is_open:
		for tooth: int in 10:
			var way: Vector2 = Vector2.from_angle(TAU * float(tooth) / 10.0)
			for step: int in 7:
				canvas.disc(
					Vector2(28.5, 28.5) + way * (17.0 - float(step)),
					2.4 - float(step) * 0.3,
					BONE[4]
				)
	canvas.outline()
	return canvas.image


## Something without eyes: rings, and a head that is all ear.
static func _worm(is_head: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(44, 44, 3)
	var half: float = 17.0 if is_head else 14.0
	JourneyArt.ball(canvas, Vector2(22, 22), Vector2(half, half), BONE)
	for ring: int in 2:
		for step: int in 40:
			var way: Vector2 = Vector2.from_angle(PI * float(step) / 40.0)
			var at: Vector2 = Vector2(22, 18 + ring * 7) + way * Vector2(half * 0.8, 4.0)
			canvas.dot(int(at.x), int(at.y), BONE[1])
	if is_head:
		canvas.disc(Vector2(22, 20), 8.0, FLESH[1])
		canvas.disc(Vector2(22, 20), 5.6, FLESH[3])
		canvas.disc(Vector2(22, 20), 2.6, FLESH[0])
	return canvas.image


static func _spark() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(24, 24, 3)
	for y: int in 24:
		for x: int in 24:
			var off: Vector2 = (Vector2(x, y) - Vector2(11.5, 11.5)).abs()
			if off.x * off.y < 7.0 and off.x + off.y < 11.0:
				canvas.dot(x, y, NERVE[4] if off.x + off.y < 5.0 else NERVE[3])
	canvas.outline()
	return canvas.image


## A lid of cartilage, three tiles wide.
static func _lid() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(84, 28, 3)
	for y: int in 28:
		for x: int in 84:
			var fold: float = sin(float(x) * 0.075 * PI) * 3.0
			var tone: float = 0.7 - float(y) * 0.02 - absf(float(x) - 41.5) * 0.004
			if absi(y - 14 - roundi(fold)) < 1:
				tone = 0.08
			canvas.dot(x, y, PixelCanvas.blend(BONE, tone, x, y))
	canvas.rect(0, 0, 84, 1, PixelCanvas.OUTLINE)
	canvas.rect(0, 27, 84, 1, PixelCanvas.OUTLINE)
	return canvas.image
