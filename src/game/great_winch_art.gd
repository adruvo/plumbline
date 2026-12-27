class_name GreatWinchArt
extends RefCounted
## The Great Winch as pictures: a wheel with a hook for each of the seven hearts, the small hearts
## that hang in it and the frame it stands in. The yard, the main menu and its own page draw the
## same wheel. Painted once in code; the place of a hook is counted from the middle of the wheel.

const IRON: PackedColorArray = SurfaceArt.IRON
const BRASS: PackedColorArray = YardArt.BRASS
const WHEEL: int = 49
const HOOKS_AT: float = 25.0
const RIM: float = 19.0
const STAND: Vector2i = Vector2i(58, 38)
## The middle of the wheel over the ground of the yard.
const HIGH: float = 36.0
const DARK: Color = Color("140c14")
const HEART: PackedStringArray = [
	"..aa...aa..",
	".abba.abbc.",
	"abwbbabbbbc",
	"abbbbbbbbbc",
	"abbbbbbbbcc",
	".abbbbbbbc.",
	"..abbbbbc..",
	"...abbbc...",
	"....abc....",
	".....c....."
]
const HOOK: PackedStringArray = [
	"..aa..",
	"..ab..",
	"..ab..",
	"...ab.",
	"....ab",
	"a...ab",
	"ab..ab",
	".abbb.",
	"..bb..",
]

static var _wheel: ImageTexture
static var _stand: ImageTexture
static var _hook: ImageTexture
## The Old Drum on the axle, once it is up.
static var _drum: ImageTexture
static var _hearts: Array[ImageTexture] = []
## The hearts as they lie in their chambers, for the page.
static var _large: Array[Image] = []
static var _shown: Array[ImageTexture] = []


static func paint_all() -> void:
	if _wheel != null:
		return
	for heart: int in HeartTable.COUNT:
		_hearts.append(_paint_heart(HeartTable.COLORS[heart]))
	var hook: PixelCanvas = PixelCanvas.new(8, 11)
	YardArt.stamp(hook, HOOK, {"a": IRON[2], "b": IRON[1]}, Vector2i.ONE)
	_hook = YardArt.done(hook)
	_stand = _paint_stand()
	_wheel = _paint_wheel()
	_drum = _paint_drum()


## Where a hook is, counted from the middle of the wheel. The first is on top.
static func place(heart: int) -> Vector2:
	return Vector2.UP.rotated(TAU * float(heart) / float(HeartTable.COUNT)) * HOOKS_AT


## Paints the hearts of the page. They take a while, so a thread does it.
static func paint_large() -> void:
	if not _large.is_empty():
		return
	var painted: Array[Image] = []
	for heart: int in HeartTable.COUNT:
		painted.append(HeartArt.paint(1.0, 0.0, heart))
	_large = painted


static func large_heart(heart: int) -> ImageTexture:
	paint_large()
	if _shown.is_empty():
		for picture: Image in _large:
			_shown.append(ImageTexture.create_from_image(picture))
	return _shown[heart]


## The wheel with what hangs in it. unit: size of an art pixel.
static func draw(
	on: CanvasItem, middle: Vector2, unit: float, gifts: PackedInt32Array, tone: Color = Color.WHITE
) -> void:
	paint_all()
	_put(on, _wheel, middle, unit, tone)
	if gifts.has(HeartTable.COUNT):
		LampGlow.draw(on, middle, 24.0 * unit, Color(1.0, 0.78, 0.36, 0.5))
		_put(on, _drum, middle, unit, Color.WHITE)
	for heart: int in HeartTable.COUNT:
		var at: Vector2 = middle + place(heart).round() * unit
		if not gifts.has(heart):
			_put(on, _hook, at, unit, tone)
			continue
		LampGlow.draw(on, at, 11.0 * unit, Color(HeartTable.COLORS[heart], 0.34))
		_put(on, _hearts[heart], at, unit, tone.lerp(Color.WHITE, 0.6))


## The frame under the wheel, its feet on the ground at middle.x.
static func draw_stand(on: CanvasItem, ground: Vector2, unit: float, tone: Color) -> void:
	paint_all()
	var size: Vector2 = Vector2(STAND) * unit
	on.draw_texture_rect(
		_stand, Rect2(ground - Vector2(size.x * 0.5, size.y - unit), size), false, tone
	)


static func _put(
	on: CanvasItem, picture: ImageTexture, middle: Vector2, unit: float, tone: Color
) -> void:
	var size: Vector2 = picture.get_size() * unit
	var corner: Vector2 = middle - (picture.get_size() * 0.5).floor() * unit
	on.draw_texture_rect(picture, Rect2(corner, size), false, tone)


static func _paint_heart(body: Color) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(13, 12)
	var inks: Dictionary[String, Color] = {
		"a": body.lightened(0.25), "b": body, "c": body.darkened(0.42), "w": Color("fff1e2")
	}
	YardArt.stamp(canvas, HEART, inks, Vector2i.ONE)
	canvas.outline(DARK)
	return canvas.texture()


static func _paint_wheel() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(WHEEL, WHEEL)
	var middle: Vector2 = Vector2(WHEEL / 2, WHEEL / 2)
	for y: int in WHEEL:
		for x: int in WHEEL:
			var off: Vector2 = Vector2(x, y) - middle
			var far: float = off.length()
			var sunny: bool = off.x + off.y < 0.0
			if far <= RIM + 1.5 and far > RIM - 2.5:
				canvas.dot(x, y, BRASS[1] if sunny else BRASS[0])
				if far > RIM + 0.4 and sunny:
					canvas.dot(x, y, BRASS[2])
			elif far <= RIM - 2.5:
				var share: float = fposmod(off.angle() + PI / 2.0, TAU / float(HeartTable.COUNT))
				var aside: float = minf(share, TAU / float(HeartTable.COUNT) - share)
				if aside * far < 1.3:
					canvas.dot(x, y, IRON[2] if sunny else IRON[1])
			if far <= 7.0:
				# The cable wound around the hub.
				canvas.dot(x, y, Color("c9a57a") if int(far) % 2 == 0 else Color("7d5a3c"))
			if far <= 3.2:
				canvas.dot(x, y, BRASS[2] if sunny else BRASS[1])
	canvas.outline(DARK)
	return canvas.texture()


static func _paint_drum() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(27, 27)
	for y: int in 27:
		for x: int in 27:
			var off: Vector2 = Vector2(x - 13, y - 13)
			var far: float = off.length()
			var sunny: bool = off.x + off.y < 0.0
			if far <= 12.0:
				canvas.dot(x, y, Color("ffe3a0") if int(far) % 3 == 0 else Color("c9862e"))
			if far > 10.2 and far <= 12.0:
				canvas.dot(x, y, BRASS[2] if sunny else BRASS[0])
			if far <= 3.4:
				canvas.dot(x, y, BRASS[2] if sunny else BRASS[1])
	canvas.outline(DARK)
	return canvas.texture()


static func _paint_stand() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(STAND.x, STAND.y, 61)
	var middle: int = STAND.x / 2
	canvas.beam(Vector2i(middle, 2), Vector2i(8, STAND.y - 5), 4, SurfaceArt.WOOD)
	canvas.beam(Vector2i(middle, 2), Vector2i(STAND.x - 9, STAND.y - 5), 4, SurfaceArt.WOOD)
	canvas.beam(Vector2i(17, 22), Vector2i(STAND.x - 18, 22), 3, SurfaceArt.WOOD_OLD)
	canvas.rect(2, STAND.y - 6, STAND.x - 4, 5, SurfaceArt.STONE[1])
	canvas.rect(2, STAND.y - 6, STAND.x - 4, 1, SurfaceArt.STONE[2])
	canvas.rect(2, STAND.y - 2, STAND.x - 4, 1, SurfaceArt.STONE[0])
	return YardArt.done(canvas)
