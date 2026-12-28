class_name PixelSign
extends RefCounted
## The signs of the mines, painted in the pixels everything else is painted in: arrows, wings that
## wander, rings that fill up, frames, dashes. No turned lines: each points four ways from one
## drawing, and wherever one moves it moves by whole pixels. Painted once in white, drawn in color.

enum Way { RIGHT, DOWN, LEFT, UP }
enum Kind { ARROW, WINGS, RING, DISC, PLUS, STAR, PAUSE }

const ART: float = MinerPainter.ART
const LIGHT: Color = Color.WHITE
const BODY: Color = Color(0.86, 0.86, 0.86)
const SHADE: Color = Color(0.64, 0.64, 0.64)
const EMPTY: Color = Color(PixelCanvas.OUTLINE, 0.6)
## Half the height of the head of an arrow, the large one and the small one, and of the wings.
const HEAD: int = 5
const SMALL: int = 2
const WINGS: int = 15
## A ring fills up in so many steps.
const STEPS: int = 48

static var _made: Dictionary[Vector4i, ImageTexture] = {}
static var _bands: Dictionary[int, Array] = {}


## Points along x: a shaft of so many pixels, and a head that ends in one.
static func arrow_image(long: int, head: int = HEAD, way: Way = Way.RIGHT) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(long + head + 3, head * 2 + 3)
	var middle: int = head + 1
	var half: int = 1 if head > SMALL else 0
	for x: int in long:
		_column(canvas, x + 1, middle, half)
	for step: int in head + 1:
		_column(canvas, long + 1 + step, middle, head - step)
	canvas.outline()
	return turned(canvas.image, way)


static func _column(canvas: PixelCanvas, x: int, middle: int, half: int) -> void:
	canvas.rect(x, middle - half, 1, half * 2 + 1, BODY)
	if half > 0:
		canvas.dot(x, middle - half, LIGHT)
		canvas.dot(x, middle + half, SHADE)


## Two wings that meet in a point.
static func wings_image(half: int = WINGS, way: Way = Way.RIGHT) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(half + 5, half * 2 + 3)
	for off: int in range(-half, half + 1):
		var x: int = 1 + half - absi(off)
		canvas.dot(x, half + 1 + off, SHADE)
		canvas.dot(x + 1, half + 1 + off, BODY)
		canvas.dot(x + 2, half + 1 + off, LIGHT)
	canvas.outline()
	return turned(canvas.image, way)


## The same drawing, pointing another way.
static func turned(image: Image, way: Way) -> Image:
	if way == Way.DOWN or way == Way.UP:
		image.rotate_90(CLOCKWISE)
	if way == Way.LEFT:
		image.flip_x()
	elif way == Way.UP:
		image.flip_y()
	return image


## A spot on the grid of the painted pixels.
static func snapped_to(spot: Vector2) -> Vector2:
	return (spot / ART).round() * ART


## Pixels in a length of the mine.
static func pixels(long: float) -> int:
	return roundi(long / ART)


## tip: where its point is.
static func arrow(
	on: CanvasItem, tip: Vector2, way: Way, long: int, color: Color, head: int = HEAD
) -> void:
	var texture: ImageTexture = _texture(Vector4i(Kind.ARROW, long, head, way))
	var size: Vector2 = texture.get_size() * ART
	var back: Vector2 = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN][way]
	_draw(on, texture, tip + back * maxf(size.x, size.y) * 0.5, color)


static func wings(on: CanvasItem, spot: Vector2, way: Way, color: Color) -> void:
	_draw(on, _texture(Vector4i(Kind.WINGS, WINGS, 0, way)), spot, color)


## A ring that fills up or runs out round something, wide in the lengths of the mine.
static func ring(on: CanvasItem, spot: Vector2, wide: float, share: float, color: Color) -> void:
	var step: int = roundi(clampf(share, 0.0, 1.0) * float(STEPS))
	_draw(on, _texture(Vector4i(Kind.RING, pixels(wide), step, 0)), spot, color)


## A ball, or with a dark color a hole.
static func disc(on: CanvasItem, spot: Vector2, wide: float, color: Color) -> void:
	_draw(on, _texture(Vector4i(Kind.DISC, pixels(wide), 0, 0)), spot, color)


## One of the small signs: PLUS, STAR or PAUSE.
static func small(on: CanvasItem, kind: Kind, spot: Vector2, color: Color) -> void:
	_draw(on, _texture(Vector4i(kind, 0, 0, 0)), spot, color)


## A bar on the grid with a dark edge, so many pixels thick.
static func bar(on: CanvasItem, from: Vector2, long: float, thick: int, color: Color) -> void:
	var corner: Vector2 = snapped_to(from)
	var size: Vector2 = Vector2(float(pixels(long)), float(thick)) * ART
	on.draw_rect(Rect2(corner, size).grow(ART), PixelCanvas.OUTLINE)
	on.draw_rect(Rect2(corner, size), color)
	on.draw_rect(Rect2(corner, Vector2(size.x, ART)), color.lightened(0.3))


## An empty box with a dark edge inside and outside.
static func frame(on: CanvasItem, box: Rect2, color: Color) -> void:
	var from: Vector2 = snapped_to(box.position)
	var to: Vector2 = snapped_to(box.end)
	_edges(on, Rect2(from, to - from).grow(ART), 4.0 * ART, PixelCanvas.OUTLINE)
	_edges(on, Rect2(from, to - from), 2.0 * ART, Color(color * SHADE, color.a))
	on.draw_rect(Rect2(from, Vector2(to.x - from.x, ART)), color)
	on.draw_rect(Rect2(from, Vector2(ART, to.y - from.y)), color)


static func _edges(on: CanvasItem, box: Rect2, thick: float, color: Color) -> void:
	var side: Vector2 = Vector2(thick, box.size.y - thick * 2.0)
	on.draw_rect(Rect2(box.position, Vector2(box.size.x, thick)), color)
	on.draw_rect(
		Rect2(box.position + Vector2(0.0, box.size.y - thick), Vector2(box.size.x, thick)), color
	)
	on.draw_rect(Rect2(box.position + Vector2(0.0, thick), side), color)
	on.draw_rect(Rect2(box.position + Vector2(box.size.x - thick, thick), side), color)


## Dashes along one side of the grid, on a dark band.
static func dashes(on: CanvasItem, from: Vector2, to: Vector2, color: Color) -> void:
	var start: Vector2 = snapped_to(from.min(to))
	var long: Vector2 = snapped_to(from.max(to)) - start
	var down: bool = long.y > long.x
	var along: Vector2 = Vector2.DOWN if down else Vector2.RIGHT
	var band: Vector2 = along * maxf(long.x, long.y) + (Vector2.ONE - along) * 4.0 * ART
	on.draw_rect(Rect2(start - (Vector2.ONE - along) * 2.0 * ART, band), PixelCanvas.OUTLINE)
	var many: int = int(maxf(long.x, long.y) / ART / 8.0)
	for dash: int in many:
		var at: Vector2 = start + along * (float(dash) * 8.0 + 2.0) * ART
		var size: Vector2 = along * 5.0 * ART + (Vector2.ONE - along) * 2.0 * ART
		on.draw_rect(Rect2(at - (Vector2.ONE - along) * ART, size), color)


## A row of square dots from one thing to another, whatever the angle.
static func dots(on: CanvasItem, from: Vector2, to: Vector2, color: Color) -> void:
	var many: int = int(from.distance_to(to) / ART / 9.0)
	for dot: int in range(1, many):
		var spot: Vector2 = snapped_to(from.lerp(to, float(dot) / float(many)))
		on.draw_rect(Rect2(spot - Vector2.ONE * 2.0 * ART, Vector2.ONE * 4.0 * ART), EMPTY)
		on.draw_rect(Rect2(spot - Vector2.ONE * ART, Vector2.ONE * 2.0 * ART), color)


## A thin circle of sound or of a bubble that grows.
static func wave(on: CanvasItem, spot: Vector2, wide: float, color: Color) -> void:
	var around: int = maxi(pixels(wide), 1)
	var middle: Vector2 = snapped_to(spot)
	for y: int in around + 1:
		var x: int = roundi(sqrt(float(around * around - y * y)))
		var next: int = around + 1 - y
		if y < around:
			next = roundi(sqrt(float(around * around - (y + 1) * (y + 1)))) + 1
		var from: int = mini(next, x)
		var size: Vector2 = Vector2(float(x - from + 1), 1.0) * ART
		for side: int in 2:
			var row: float = float(y if side == 0 else -y)
			if side == 1 and y == 0:
				continue
			on.draw_rect(Rect2(middle + Vector2(float(from), row) * ART, size), color)
			on.draw_rect(Rect2(middle + Vector2(float(-x), row) * ART, size), color)


static func _draw(on: CanvasItem, texture: ImageTexture, spot: Vector2, color: Color) -> void:
	var size: Vector2 = texture.get_size()
	var corner: Vector2 = snapped_to(spot) - (size * 0.5).floor() * ART
	on.draw_texture_rect(texture, Rect2(corner, size * ART), false, color)


static func _texture(what: Vector4i) -> ImageTexture:
	if not _made.has(what):
		_made[what] = ImageTexture.create_from_image(_paint(what))
	return _made[what]


static func _paint(what: Vector4i) -> Image:
	match what.x:
		Kind.ARROW:
			return arrow_image(what.y, what.z, what.w as Way)
		Kind.WINGS:
			return wings_image(what.y, what.w as Way)
		Kind.RING:
			return ring_image(what.y, what.z)
		Kind.DISC:
			return _disc_image(what.y)
		Kind.PLUS:
			return _plus_image()
		Kind.STAR:
			return _star_image()
	return _pause_image()


## Three pixels thick with a dark edge, filled from the top on to the right.
static func ring_image(around: int, step: int) -> Image:
	var size: int = around * 2 + 7
	var canvas: PixelCanvas = PixelCanvas.new(size, size)
	for at: Vector3i in _band(around):
		var color: Color = PixelCanvas.OUTLINE
		if at.z % 4 > 0:
			color = [EMPTY, SHADE, BODY, LIGHT][at.z % 4] if at.z / 4 < step else EMPTY
		canvas.dot(at.x, at.y, color)
	return canvas.image


## The pixels of a ring: x, y, and the step it is filled at times 4 plus 1 to 3 from inside to
## outside, 0 for the edge.
static func _band(around: int) -> Array:
	if _bands.has(around):
		return _bands[around]
	var middle: int = around + 3
	var found: Array[Vector3i] = []
	for y: int in middle * 2 + 1:
		for x: int in middle * 2 + 1:
			var off: Vector2 = Vector2(float(x - middle), float(y - middle))
			var gap: float = off.length() - float(around)
			if absf(gap) > 2.5:
				continue
			var turn: float = fposmod(off.angle() + PI * 0.5, TAU) / TAU
			var shade: int = 0 if absf(gap) > 1.5 else roundi(gap) + 2
			found.append(Vector3i(x, y, mini(int(turn * STEPS), STEPS - 1) * 4 + shade))
	_bands[around] = found
	return found


static func _disc_image(around: int) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(around * 2 + 3, around * 2 + 3)
	var middle: Vector2 = Vector2.ONE * float(around + 1)
	for y: int in around * 2 + 3:
		for x: int in around * 2 + 3:
			var off: Vector2 = Vector2(float(x), float(y)) - middle
			if off.length() <= float(around) + 0.3:
				canvas.dot(x, y, LIGHT if off.x + off.y < -float(around) * 0.7 else BODY)
	canvas.outline()
	return canvas.image


static func _plus_image() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(13, 13)
	canvas.rect(1, 5, 11, 3, BODY)
	canvas.rect(5, 1, 3, 11, BODY)
	canvas.rect(1, 5, 11, 1, LIGHT)
	canvas.rect(5, 1, 3, 1, LIGHT)
	canvas.outline()
	return canvas.image


static func _star_image() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(21, 21)
	for off: int in range(-9, 10):
		var half: int = 2 if absi(off) < 3 else (1 if absi(off) < 6 else 0)
		canvas.rect(10 + off, 10 - half, 1, half * 2 + 1, BODY)
		canvas.rect(10 - half, 10 + off, half * 2 + 1, 1, BODY)
	for off: int in range(-4, 5):
		canvas.dot(10 + off, 10 + off, BODY)
		canvas.dot(10 + off, 10 - off, BODY)
	canvas.rect(8, 8, 5, 5, LIGHT)
	canvas.outline()
	return canvas.image


static func _pause_image() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(13, 14)
	for x: int in [1, 8]:
		canvas.rect(x, 1, 4, 12, BODY)
		canvas.rect(x, 1, 1, 12, LIGHT)
		canvas.rect(x + 3, 1, 1, 12, SHADE)
	canvas.outline()
	return canvas.image
