class_name JourneySwingArt
extends RefCounted
## The gulfs and the Clock of the Hollow mine: blue stone, brass wheels, and a face as large as a
## house with the pendulum of the mine in front of it.

enum { GONG = JourneyArt.Piece.FIRST, HATCH, BALL, HAND, WALL_1, WALL_2, WALL_3, PLATE, BOB }

const STONE: PackedColorArray = [
	Color("14122c"), Color("252250"), Color("3c3a78"), Color("5c5ca4"), Color("8c92d0")
]
## The stone of the second and of the third gulf.
const GREEN: PackedColorArray = [
	Color("0c2024"), Color("16403e"), Color("286658"), Color("48947a"), Color("8cd0ac")
]
const PLUM: PackedColorArray = [
	Color("24101c"), Color("4a2034"), Color("783a4c"), Color("a86068"), Color("dca094")
]
const GLASS: PackedColorArray = [
	Color("182448"), Color("24407a"), Color("3c68ac"), Color("6ca4dc"), Color("b4e0fc")
]
const DIM: PackedColorArray = [
	Color("1c1828"), Color("3a2c34"), Color("604a40"), Color("8c7048"), Color("b89858")
]
const RUBBLE: PackedColorArray = [
	Color("201c38"), Color("403c60"), Color("6c6a90"), Color("9c9cbc"), Color("d0d4e8")
]
const FACE: Vector2 = Vector2(406, 292)
const FACE_RADIUS: float = 182.0


static func paint() -> Array[Image]:
	var all: Array[Image] = [
		_gulf(), _bells(), _pit(), _clock(), _gong(), JourneyArt.hatch(), _ball(), _hand()
	]
	for stage: int in 3:
		all.append(_cracked(stage))
	all.append(_plate())
	all.append(_bob())
	return all


static func _gulf() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(17 * JourneyArt.TILE, 19 * JourneyArt.TILE, 7)
	JourneyArt.wall(canvas, STONE, Vector2i(56, 42), 0.62)
	JourneyArt.gear(canvas, Vector2(150, 96), 40.0, 14, DIM)
	JourneyArt.gear(canvas, Vector2(214, 128), 26.0, 9, DIM)
	JourneyArt.gear(canvas, Vector2(330, 330), 34.0, 12, DIM)
	for x: int in [128, 350]:
		JourneyArt.pillar(canvas, Rect2i(x - 9, 40, 18, 420), STONE)
	# Whoever was here before drew what to do.
	JourneyArt.chalk_arc(canvas, Vector2(238, 60), 150.0, 0.5)
	JourneyArt.chalk_arc(canvas, Vector2(238, 170), 230.0, 0.26)
	return canvas.image


## Ropes of bells between the wheels, and an arrow from the gong down to the wall.
static func _bells() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(17 * JourneyArt.TILE, 25 * JourneyArt.TILE, 15)
	JourneyArt.wall(canvas, GREEN, Vector2i(42, 56), 0.6)
	JourneyArt.gear(canvas, Vector2(238, 300), 62.0, 20, DIM)
	JourneyArt.gear(canvas, Vector2(318, 342), 30.0, 11, DIM)
	JourneyArt.gear(canvas, Vector2(180, 590), 34.0, 10, DIM)
	for x: int in [128, 350]:
		JourneyArt.pillar(canvas, Rect2i(x - 9, 40, 18, 590), GREEN)
	for bell: Vector3 in [
		Vector3(176, 62, 13), Vector3(206, 88, 10), Vector3(270, 88, 10), Vector3(300, 62, 13)
	]:
		var at: Vector2 = Vector2(bell.x, bell.y)
		JourneyArt.chain(canvas, Vector2(bell.x, 0), at, HeartLandmarkArt.IRON)
		JourneyArt.ball(canvas, at, Vector2(bell.z * 0.8, bell.z), HeartLandmarkArt.BRASS)
		canvas.rect(
			int(at.x - bell.z) - 1, int(at.y) + 4, int(bell.z) * 2 + 2, 6, PixelCanvas.OUTLINE
		)
		canvas.rect(
			int(at.x - bell.z), int(at.y) + 5, int(bell.z) * 2, 4, HeartLandmarkArt.BRASS[4]
		)
	for side: float in [-1.0, 1.0]:
		for top: float in [226.0, 476.0]:
			var x: float = 238.0 + side * 82.0
			JourneyArt.chalk(canvas, [Vector2(x, top), Vector2(x, top + 64.0)])
			JourneyArt.chalk(canvas, [Vector2(x, top + 64.0), Vector2(x - 7.0, top + 54.0)])
			JourneyArt.chalk(canvas, [Vector2(x, top + 64.0), Vector2(x + 7.0, top + 54.0)])
	return canvas.image


## As deep as it is wide, with braces of iron that hold the walls apart.
static func _pit() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(21 * JourneyArt.TILE, 17 * JourneyArt.TILE, 19)
	JourneyArt.wall(canvas, PLUM, Vector2i(84, 34), 0.62)
	JourneyArt.gear(canvas, Vector2(176, 250), 44.0, 15, DIM)
	JourneyArt.gear(canvas, Vector2(410, 118), 50.0, 17, DIM)
	JourneyArt.gear(canvas, Vector2(424, 392), 36.0, 12, DIM)
	for y: int in [60, 262]:
		canvas.board(
			96,
			y,
			396,
			13,
			[HeartLandmarkArt.IRON[1], HeartLandmarkArt.IRON[2], HeartLandmarkArt.IRON[3]]
		)
	for x: int in [106, 482]:
		JourneyArt.pillar(canvas, Rect2i(x - 10, 34, 20, 390), PLUM)
	JourneyArt.chalk_arc(canvas, Vector2(294, -60), 250.0, 0.42)
	JourneyArt.chalk_arc(canvas, Vector2(294, 60), 300.0, 0.34)
	return canvas.image


static func _clock() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(29 * JourneyArt.TILE, 20 * JourneyArt.TILE, 11)
	JourneyArt.wall(canvas, STONE, Vector2i(70, 42), 0.72)
	JourneyArt.gear(canvas, Vector2(262, 88), 58.0, 18, DIM)
	JourneyArt.gear(canvas, Vector2(352, 60), 34.0, 11, DIM)
	JourneyArt.gear(canvas, Vector2(556, 92), 64.0, 20, DIM)
	JourneyArt.gear(canvas, Vector2(252, 478), 46.0, 14, DIM)
	JourneyArt.gear(canvas, Vector2(560, 470), 54.0, 17, DIM)
	_face(canvas)
	for x: int in [212, 600]:
		JourneyArt.pillar(canvas, Rect2i(x - 13, 30, 26, 480), STONE)
	return canvas.image


## Glass in a ring of brass, with twelve plumb bobs for the hours.
static func _face(canvas: PixelCanvas) -> void:
	var out: int = int(FACE_RADIUS) + 2
	for y: int in range(-out, out + 1):
		for x: int in range(-out, out + 1):
			var off: Vector2 = Vector2(x, y)
			var far: float = off.length()
			if far > FACE_RADIUS + 1.6:
				continue
			var at: Vector2i = Vector2i(FACE) + Vector2i(x, y)
			var color: Color = PixelCanvas.OUTLINE
			if far <= FACE_RADIUS and far > FACE_RADIUS - 20.0:
				var ring: float = (FACE_RADIUS - far) / 20.0
				var tone: float = 0.6 - off.normalized().dot(Vector2(0.45, 0.6)) * 0.35
				tone += 0.2 if absf(ring - 0.5) < 0.12 else 0.0
				tone -= 0.35 if absf(ring - 0.2) < 0.05 or absf(ring - 0.8) < 0.05 else 0.0
				color = PixelCanvas.blend(HeartLandmarkArt.BRASS, tone, at.x, at.y)
			elif far <= FACE_RADIUS - 21.0:
				var tone: float = 0.66 - far / FACE_RADIUS * 0.5
				tone += 0.06 * sin(off.angle() * 24.0)
				if absf(far - 104.0) < 1.0 or absf(far - 60.0) < 0.8:
					tone += 0.22
				color = PixelCanvas.blend(GLASS, tone, at.x, at.y)
			canvas.dot(at.x, at.y, color)
	for hour: int in 12:
		var way: Vector2 = Vector2.UP.rotated(TAU * float(hour) / 12.0)
		var large: bool = hour % 3 == 0
		var mark: Vector2 = FACE + way * 132.0
		var half: Vector2 = Vector2(9, 9) if large else Vector2(5, 5)
		JourneyArt.ball(canvas, mark, half, HeartLandmarkArt.BRASS)
		for step: int in 16 if large else 9:
			var tip: Vector2 = mark + way * (half.x + float(step))
			canvas.disc(tip, maxf(3.0 - float(step) * 0.2, 0.6), HeartLandmarkArt.BRASS[3])


static func _gong() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(56, 56, 3)
	JourneyArt.ball(canvas, Vector2(28, 28), Vector2(25, 25), HeartLandmarkArt.BRASS)
	for ring: Vector2 in [Vector2(19.0, 0), Vector2(12.0, 1)]:
		for step: int in 120:
			var at: Vector2 = Vector2(28, 28) + Vector2.from_angle(TAU * step / 120.0) * ring.x
			canvas.dot(roundi(at.x), roundi(at.y), HeartLandmarkArt.BRASS[1])
	JourneyArt.ball(canvas, Vector2(28, 28), Vector2(7, 7), HeartLandmarkArt.BRASS)
	return canvas.image


## The great bob: a ball of brass with a band of iron and a point.
static func _ball() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(96, 130, 9)
	for step: int in 36:
		var wide: float = 22.0 * (1.0 - float(step) / 36.0)
		for x: int in range(-ceili(wide) - 1, ceili(wide) + 2):
			var tone: float = 0.5 - float(x) / maxf(wide, 1.0) * 0.34
			var rim: bool = absf(float(x)) > wide
			var color: Color = PixelCanvas.blend(HeartLandmarkArt.BRASS, tone, 48 + x, step)
			canvas.dot(48 + x, 90 + step, PixelCanvas.OUTLINE if rim else color)
	JourneyArt.ball(canvas, Vector2(48, 52), Vector2(45, 45), HeartLandmarkArt.BRASS)
	for y: int in range(47, 58):
		for x: int in range(3, 94):
			if canvas.image.get_pixel(x, y) != PixelCanvas.OUTLINE and canvas.filled(x, y):
				var tone: float = 0.75 - absf(float(x) - 34.0) / 70.0
				tone -= 0.4 if y == 47 or y == 57 else 0.0
				canvas.dot(x, y, PixelCanvas.blend(HeartLandmarkArt.IRON, tone, x, y))
	JourneyArt.ball(canvas, Vector2(48, 7), Vector2(7, 6), HeartLandmarkArt.IRON)
	return canvas.image


## Points up, turns round its lower end.
static func _hand() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(24, 150, 13)
	for y: int in range(1, 149):
		var wide: float = 2.0 + 3.0 * float(y) / 150.0
		if y < 34:
			wide = minf(float(y) * 0.45, 9.0 - absf(float(y) - 20.0) * 0.35)
		for x: int in range(-ceili(wide) - 1, ceili(wide) + 2):
			var rim: bool = absf(float(x)) > wide
			var tone: float = 0.72 - float(x) * 0.09
			var color: Color = PixelCanvas.blend(HeartLandmarkArt.BRASS, tone, 12 + x, y)
			canvas.dot(12 + x, y, PixelCanvas.OUTLINE if rim else color)
	return canvas.image


## Loose stones in the way: three rows of them, with more light between them after every hit.
static func _cracked(stage: int) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(28, 84, 17)
	canvas.rect(0, 0, 28, 84, PixelCanvas.OUTLINE)
	var y: int = 1
	var row: int = 0
	while y < 82:
		var high: int = 13 if row % 2 == 0 else 14
		var x: int = -5 if row % 2 == 0 else 1
		while x < 27:
			var wide: int = canvas.rng.randi_range(9, 15)
			var loose: int = canvas.rng.randi_range(0, stage)
			for dy: int in high - 1 - loose:
				for dx: int in wide - 1 - loose:
					var tone: float = 0.72 - float(dy) / float(high) * 0.45 - float(dx) * 0.012
					if x + dx > 0 and x + dx < 27:
						var at: Vector2i = Vector2i(x + dx, mini(y + dy, 82))
						canvas.dot(at.x, at.y, PixelCanvas.blend(RUBBLE, tone, at.x, at.y))
			x += wide
		y += high
		row += 1
	for crack: int in 2 + stage * 3:
		var at: Vector2 = Vector2(canvas.rng.randi_range(4, 24), canvas.rng.randi_range(4, 70))
		for step: int in 10 + stage * 6:
			var tone: Color = PixelCanvas.OUTLINE if stage < 2 else GLASS[4]
			canvas.dot(clampi(int(at.x), 1, 26), mini(int(at.y), 82), tone)
			at += Vector2(canvas.rng.randf_range(-1.3, 1.3), 1.0)
	return canvas.image


## What lies over a wall until a gong lifts it.
static func _plate() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(28, 84, 35)
	canvas.rect(0, 0, 28, 84, PixelCanvas.OUTLINE)
	for y: int in range(1, 83):
		for x: int in range(1, 27):
			var tone: float = 0.62 - absf(float(x) - 9.0) * 0.022
			if y % 14 < 2:
				tone -= 0.28
			elif y % 14 == 2:
				tone += 0.18
			canvas.dot(x, y, PixelCanvas.blend(HeartLandmarkArt.IRON, tone, x, y))
	for rivet: int in 6:
		for x: int in [5, 22]:
			canvas.disc(Vector2(x, 8 + rivet * 14), 2.0, HeartLandmarkArt.BRASS[3])
	return canvas.image


## Iron with rivets all round it, and the ring its chain hangs in.
static func _bob() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(84, 90, 37)
	JourneyArt.ball(canvas, Vector2(42, 8), Vector2(8, 7), HeartLandmarkArt.IRON)
	JourneyArt.ball(canvas, Vector2(42, 49), Vector2(38, 38), HeartLandmarkArt.IRON)
	for rivet: int in 12:
		var way: Vector2 = Vector2.from_angle(TAU * float(rivet) / 12.0)
		canvas.disc(Vector2(42, 49) + way * 27.0, 3.2, PixelCanvas.OUTLINE)
		canvas.disc(Vector2(42, 49) + way * 27.0 - Vector2(0.5, 0.5), 2.0, HeartLandmarkArt.IRON[4])
	return canvas.image
