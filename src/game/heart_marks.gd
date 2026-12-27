class_name HeartMarks
extends RefCounted
## What tells the seven hearts apart by shape and not by color alone: rings, a crack, bubbles,
## plates of iron, glowing seams, moss. Painted onto the flesh of HeartArt.

const RINGS: PackedFloat32Array = [-6.0, 2.0, 10.0]
const BUBBLES: Array[Vector3] = [
	Vector3(-7, 3, 2.6), Vector3(5, -3, 2.0), Vector3(2, 9, 2.8), Vector3(9, 6, 1.6)
]
const PLATES: Array[Rect2] = [Rect2(-10, -4, 9, 7), Rect2(1, 3, 9, 7)]

static var _crack: PackedVector2Array = [
	Vector2(0, -12), Vector2(-3, -6), Vector2(2, -1), Vector2(-2, 5), Vector2(3, 10), Vector2(1, 19)
]
static var _seams: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-9, -8), Vector2(-4, -2), Vector2(-8, 5)]),
	PackedVector2Array([Vector2(4, -4), Vector2(1, 3), Vector2(5, 9), Vector2(2, 16)]),
	PackedVector2Array([Vector2(1, 3), Vector2(-4, 8)])
]


static func paint(canvas: PixelCanvas, middle: Vector2, scale: float, heart: int) -> void:
	match heart:
		NatureTable.HOLLOW:
			for low: float in RINGS:
				_ring(canvas, middle, low * scale, maxf(scale, 1.0))
		NatureTable.FAULTED:
			_line(canvas, middle, _crack, scale, maxf(2.2 * scale, 2.0), Color("1a0d10"))
			_line(canvas, middle, _crack, scale, maxf(0.7 * scale, 0.6), Color("ffe0a8"))
		NatureTable.DROWNED:
			for bubble: Vector3 in BUBBLES:
				var at: Vector2 = middle + Vector2(bubble.x, bubble.y) * scale
				_spot(canvas, at, bubble.z * scale, Color("1c5f6a"))
				_spot(canvas, at, bubble.z * scale - 1.0, Color("a9f4ee"))
				_spot(
					canvas, at + Vector2(0.6, 0.6) * scale, bubble.z * scale - 1.6, Color("54c6c4")
				)
		NatureTable.IRON:
			for plate: Rect2 in PLATES:
				_plate(canvas, Rect2(middle + plate.position * scale, plate.size * scale))
		NatureTable.BURNING:
			for seam: PackedVector2Array in _seams:
				_line(canvas, middle, seam, scale, maxf(1.8 * scale, 1.6), Color("5a1a0c"))
				_line(canvas, middle, seam, scale, maxf(0.9 * scale, 0.7), Color("fff0a0"))
		NatureTable.LIVING:
			for at: int in 26:
				var spot: Vector2 = Vector2(
					float((at * 7) % 23) - 11.0, float((at * 5) % 11) - 10.0
				)
				var leaf: Color = Color("d6f59a") if at % 3 == 0 else Color("2f6b35")
				_spot(canvas, middle + spot * scale, maxf(scale * 0.9, 0.7), leaf)


static func _ring(canvas: PixelCanvas, middle: Vector2, low: float, thick: float) -> void:
	for x: int in canvas.image.get_width():
		var off: float = (float(x) - middle.x) / float(canvas.image.get_width()) * 2.0
		var y: float = middle.y + low + (1.0 - off * off) * 3.0 * thick
		for row: int in ceili(thick * 2.0):
			var tone: Color = Color("dff4ff") if row == 0 else Color("3c6f96")
			_touch(canvas, x, int(y) + row, tone)


static func _plate(canvas: PixelCanvas, area: Rect2) -> void:
	for y: int in range(int(area.position.y), int(area.end.y)):
		for x: int in range(int(area.position.x), int(area.end.x)):
			var edge: bool = y == int(area.position.y) or x == int(area.position.x)
			_touch(canvas, x, y, Color("c9cfe6") if edge else Color("666f92"))
	var rivet: float = maxf(area.size.x * 0.1, 0.8)
	for corner: Vector2 in [
		Vector2(0.2, 0.25), Vector2(0.8, 0.25), Vector2(0.2, 0.8), Vector2(0.8, 0.8)
	]:
		_spot(canvas, area.position + area.size * corner, rivet, Color("2b2f45"))


static func _line(
	canvas: PixelCanvas,
	middle: Vector2,
	line: PackedVector2Array,
	scale: float,
	thick: float,
	tone: Color
) -> void:
	for part: int in line.size() - 1:
		var from: Vector2 = middle + line[part] * scale
		var to: Vector2 = middle + line[part + 1] * scale
		var steps: int = maxi(int(from.distance_to(to)), 1)
		for step: int in steps + 1:
			_spot(canvas, from.lerp(to, float(step) / float(steps)), thick * 0.5, tone)


static func _spot(canvas: PixelCanvas, at: Vector2, radius: float, tone: Color) -> void:
	if radius <= 0.0:
		return
	for y: int in range(floori(at.y - radius), ceili(at.y + radius) + 1):
		for x: int in range(floori(at.x - radius), ceili(at.x + radius) + 1):
			if Vector2(x, y).distance_to(at) <= radius:
				_touch(canvas, x, y, tone)


## Only on the flesh, never beside it.
static func _touch(canvas: PixelCanvas, x: int, y: int, tone: Color) -> void:
	if canvas.filled(x, y):
		canvas.dot(x, y, tone)
