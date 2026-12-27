class_name HeartArt
extends RefCounted
## The heart as pictures on the pixel grid of the tiles: round flesh lit from the upper
## left, the great vessels on top, thin vessels across it. One picture per moment of the
## beat, in two sizes: on the cable beside the miner, and large in its chamber and on the
## way up.

enum Size { SMALL, LARGE }

const BEATS: int = 4
const SCALES: PackedFloat32Array = [0.86, 1.36]
## Middle of the picture is the middle of the flesh.
const REACH: int = 25
const FLESH: PackedColorArray = [
	Color("3d0a22"),
	Color("6a0f2a"),
	Color("9c1a33"),
	Color("c92b3c"),
	Color("e64d48"),
	Color("f98262")
]
const ARTERY: PackedColorArray = [
	Color("5c1230"), Color("a5303f"), Color("d95a52"), Color("ffa182")
]
const VEIN: PackedColorArray = [Color("2c1838"), Color("553060"), Color("805083"), Color("b183a6")]
## Middle (x, y), half axes (z, w) of the lumps of the body.
const LUMPS: Array[Vector4] = [
	Vector4(-1.0, 1.0, 11.5, 11.0),
	Vector4(3.0, 7.0, 8.5, 10.5),
	Vector4(-8.5, -5.5, 5.6, 6.2),
	Vector4(8.5, -5.0, 5.8, 5.4)
]

static var _tubes: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-8, -8), Vector2(-9, -13), Vector2(-9, -19)]),
	PackedVector2Array([Vector2(4, -6), Vector2(1, -12), Vector2(-4, -15), Vector2(-4, -20)]),
	PackedVector2Array(
		[Vector2(-1, -6), Vector2(0, -13), Vector2(4, -17), Vector2(9, -16), Vector2(11, -11)]
	)
]
static var _vessels: Array[PackedVector2Array] = [
	PackedVector2Array(
		[Vector2(1, -6), Vector2(-1, -1), Vector2(1, 4), Vector2(0, 9), Vector2(3, 14)]
	),
	PackedVector2Array([Vector2(0, 1), Vector2(-5, 4), Vector2(-7, 8)]),
	PackedVector2Array([Vector2(1, 4), Vector2(6, 6), Vector2(8, 10)]),
	PackedVector2Array([Vector2(3, -5), Vector2(8, -1), Vector2(10, 4)])
]
static var _kept: Array[ImageTexture] = []
static var _painted: Array[Image] = []
static var _task: int = -1
## The heart of HeartTable these pictures are of.
static var _which: int = 0


## Paints the pictures in the background. They take 100 ms, so this happens when a mine
## opens and not when the heart comes into sight.
static func prepare(heart: int = 0) -> void:
	if heart != _which:
		finish()
		_kept.clear()
		_painted.clear()
		_which = heart
	if _task < 0 and _painted.is_empty() and _kept.is_empty():
		_task = WorkerThreadPool.add_task(_paint_all)


static func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func picture(size: Size, beat: float) -> ImageTexture:
	if _kept.is_empty():
		prepare(_which)
		finish()
		for image: Image in _painted:
			_kept.append(ImageTexture.create_from_image(image))
		_painted.clear()
	return _kept[size * BEATS + clampi(roundi(beat * float(BEATS - 1)), 0, BEATS - 1)]


static func _paint_all() -> void:
	var painted: Array[Image] = []
	for which: int in Size.size():
		for step: int in BEATS:
			painted.append(paint(SCALES[which], float(step) / float(BEATS - 1), _which))
	_painted = painted


static func paint(scale: float, beat: float, heart: int = 0) -> Image:
	var flesh: PackedColorArray = flesh_of(heart)
	var side: int = int(float(REACH * 2) * scale) + 4
	var canvas: PixelCanvas = PixelCanvas.new(side, side)
	var middle: Vector2 = Vector2(side, side) * 0.5
	for tube: int in _tubes.size():
		var ramp: PackedColorArray = ARTERY if tube == 2 else VEIN
		_tube(canvas, middle, _tubes[tube], (3.6 if tube == 2 else 2.9) * scale, scale, ramp)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(side * side)
	for y: int in side:
		for x: int in side:
			var at: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5) - middle) / scale
			heights[y * side + x] = _height(at, 1.0 + 0.13 * beat)
	for y: int in range(1, side - 1):
		for x: int in range(1, side - 1):
			var here: float = heights[y * side + x]
			if here <= 0.0:
				continue
			var slope: Vector2 = Vector2(
				heights[y * side + x + 1] - heights[y * side + x - 1],
				heights[(y + 1) * side + x] - heights[(y - 1) * side + x]
			)
			var normal: Vector3 = Vector3(-slope.x, -slope.y, 1.7 / scale).normalized()
			var light: float = normal.dot(Vector3(-0.50, -0.62, 0.60))
			var tone: float = 0.16 + 0.70 * maxf(light, 0.0) + 0.12 * beat
			# Light that bounces back from the rock on the dark side.
			tone += 0.16 * maxf(normal.dot(Vector3(0.75, 0.55, 0.3)), 0.0)
			canvas.dot(x, y, PixelCanvas.blend(flesh, tone, x, y))
	for vessel: PackedVector2Array in _vessels:
		_vessel(canvas, middle, vessel, scale, flesh)
	HeartMarks.paint(canvas, middle, scale, heart)
	# One wet glint, off the middle.
	var glint: Vector2i = Vector2i((middle + Vector2(-6.5, -3.5) * scale).round())
	canvas.rect(glint.x, glint.y, 4, 1, Color("ffd9c2"))
	canvas.rect(glint.x - 1, glint.y + 1, 3, 1, Color("ffc0a4"))
	canvas.outline(Color("1c0614"))
	return canvas.image


## The heavy heart is red flesh, every other one has the color of its mine.
static func flesh_of(heart: int) -> PackedColorArray:
	if heart == NatureTable.PLAIN:
		return FLESH
	var body: Color = HeartTable.COLORS[heart]
	return PackedColorArray(
		[
			body.darkened(0.78),
			body.darkened(0.62).lerp(FLESH[1], 0.25),
			body.darkened(0.42).lerp(FLESH[2], 0.2),
			body.darkened(0.2).lerp(FLESH[3], 0.12),
			body,
			body.lightened(0.35)
		]
	)


## How far the flesh bulges out at a place, 0 outside of it.
static func _height(at: Vector2, swell: float) -> float:
	var best: float = 0.0
	for lump: Vector4 in LUMPS:
		var off: Vector2 = (
			(at - Vector2(lump.x, lump.y) * swell) / (Vector2(lump.z, lump.w) * swell)
		)
		var inside: float = 1.0 - off.length_squared()
		if inside > 0.0:
			best = maxf(best, sqrt(inside) * minf(lump.z, lump.w))
	return best


static func _tube(
	canvas: PixelCanvas,
	middle: Vector2,
	line: PackedVector2Array,
	radius: float,
	scale: float,
	ramp: PackedColorArray
) -> void:
	for at: int in line.size() - 1:
		var steps: int = maxi(int(line[at].distance_to(line[at + 1]) * scale * 1.5), 1)
		var along: Vector2 = (line[at + 1] - line[at]).normalized()
		var across: Vector2 = along.orthogonal()
		for step: int in steps + 1:
			var center: Vector2 = line[at].lerp(line[at + 1], float(step) / float(steps)) * scale
			for side: int in range(-ceili(radius), ceili(radius) + 1):
				if absf(side) > radius:
					continue
				var spot: Vector2 = middle + center + across * float(side)
				var facing: Vector2 = across * float(side) / radius
				var tone: float = 0.5 + facing.dot(Vector2(-0.35, -0.4))
				var x: int = roundi(spot.x)
				var y: int = roundi(spot.y)
				canvas.dot(x, y, PixelCanvas.blend(ramp, tone, x, y))
	# The dark mouth of the vessel where it was torn off.
	var end: Vector2 = middle + line[line.size() - 1] * scale
	canvas.disc(end, radius * 0.55, ramp[0])


static func _vessel(
	canvas: PixelCanvas,
	middle: Vector2,
	line: PackedVector2Array,
	scale: float,
	flesh: PackedColorArray
) -> void:
	for at: int in line.size() - 1:
		var from: Vector2 = middle + line[at] * scale
		var to: Vector2 = middle + line[at + 1] * scale
		var steps: int = maxi(int(from.distance_to(to)), 1)
		for step: int in steps + 1:
			var spot: Vector2i = Vector2i(from.lerp(to, float(step) / float(steps)).round())
			if not canvas.filled(spot.x, spot.y):
				continue
			canvas.dot(spot.x, spot.y, flesh[1])
			canvas.dot(spot.x - 1, spot.y, flesh[5].lightened(0.12) if at == 0 else flesh[4])
