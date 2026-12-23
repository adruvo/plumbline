class_name ShelfBox
extends StyleBox
## The board a part of the shop hangs on. Every group of parts has its own: tarred planks
## with a cable round them, sheet iron with warning stripes, riveted blue enamel, stitched
## leather and a sheet of squared paper. A dark board waits for money, a lit one can be had.
## Painted once in code on the pixel grid of MaterialBox.

const PIXEL: int = MaterialBox.PIXEL
const SIDE: int = 48
const RIM: int = 9
## Of every group.
const BODIES: Array[Color] = [
	Color("1d4a44"), Color("5a2a22"), Color("1d3f68"), Color("5c3b1d"), Color("3f2f66")
]
const LIGHTS: Array[Color] = [
	Color("4fc3a4"), Color("f0824a"), Color("6cb6f0"), Color("e0a350"), Color("b296f4")
]
const DARKS: Array[Color] = [
	Color("0c2220"), Color("260f0e"), Color("0b1a30"), Color("29170b"), Color("1a1230")
]

static var _pictures: Dictionary[int, ImageTexture] = {}

@export var group: int = 0
@export var lit: bool = true
@export var tint: Color = Color.WHITE


static func create(of: int, bright: bool, tone: Color = Color.WHITE) -> ShelfBox:
	var box: ShelfBox = ShelfBox.new()
	box.group = of
	box.lit = bright
	box.tint = tone
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 10.0
	box.content_margin_bottom = 10.0
	return box


static func light_of(of: int) -> Color:
	return LIGHTS[of]


## Painted ahead with the other pictures of the menus.
static func prepare() -> void:
	for of: int in BODIES.size():
		for bright: bool in [false, true]:
			picture_of(of, bright)


func _draw(item: RID, rect: Rect2) -> void:
	var picture: ImageTexture = picture_of(group, lit)
	var rim: float = minf(float(RIM * PIXEL), minf(rect.size.x, rect.size.y) * 0.5)
	RenderingServer.canvas_item_add_nine_patch(
		item,
		rect,
		Rect2(Vector2.ZERO, picture.get_size()),
		picture.get_rid(),
		Vector2(rim, rim),
		Vector2(rim, rim),
		RenderingServer.NINE_PATCH_TILE,
		RenderingServer.NINE_PATCH_TILE,
		true,
		tint
	)


static func picture_of(of: int, bright: bool) -> ImageTexture:
	UiArt.finish()
	var key: int = of * 2 + int(bright)
	if not _pictures.has(key):
		var canvas: PixelCanvas = PixelCanvas.new(SIDE, SIDE, 90 + of)
		_paint(canvas, of, bright)
		var side: int = SIDE * PIXEL
		canvas.image.resize(side, side, Image.INTERPOLATE_NEAREST)
		_pictures[key] = canvas.texture()
	return _pictures[key]


static func _paint(canvas: PixelCanvas, of: int, bright: bool) -> void:
	var body: Color = BODIES[of]
	var light: Color = LIGHTS[of]
	var dark: Color = DARKS[of]
	if not bright:
		var ash: Color = Color("1c1716")
		body = body.lerp(ash, 0.68)
		light = light.lerp(ash, 0.66)
		dark = dark.lerp(Color("0e0b0a"), 0.6)
	canvas.rect(0, 0, SIDE, SIDE, Color("0b0808"))
	canvas.rect(1, 1, SIDE - 2, SIDE - 2, body)
	match of:
		0:
			_planks(canvas, body, dark)
			_cable_rim(canvas, light, dark)
		1:
			_iron(canvas, body, light, dark)
		2:
			_rivets(canvas, body, light, dark)
		3:
			_stitches(canvas, body, light, dark)
		4:
			_squares(canvas, body, light, dark)
	for x: int in [0, SIDE - 1]:
		for y: int in [0, SIDE - 1]:
			canvas.dot(x, y, Color.TRANSPARENT)


static func _line(canvas: PixelCanvas, inset: int, light: Color, dark: Color) -> void:
	var long: int = SIDE - 2 * inset
	canvas.rect(inset, inset, long, 1, light)
	canvas.rect(inset, inset, 1, long, light)
	canvas.rect(inset, SIDE - 1 - inset, long, 1, dark)
	canvas.rect(SIDE - 1 - inset, inset, 1, long, dark)


static func _planks(canvas: PixelCanvas, body: Color, dark: Color) -> void:
	for row: int in 3:
		canvas.rect(1, 13 + row * 10, SIDE - 2, 1, body.lerp(dark, 0.55))
		for streak: int in 4:
			var x: int = canvas.rng.randi_range(9, 28)
			canvas.rect(x, 6 + row * 10 + streak * 2, 9, 1, body.lerp(dark, 0.22))


## Strands that run round the edge.
static func _cable_rim(canvas: PixelCanvas, light: Color, dark: Color) -> void:
	for along: int in SIDE:
		for thick: int in 3:
			var twist: bool = posmod(along + thick, 4) < 2
			var tone: Color = light if twist else light.lerp(dark, 0.55)
			for spot: Vector2i in [
				Vector2i(along, thick),
				Vector2i(along, SIDE - 1 - thick),
				Vector2i(thick, along),
				Vector2i(SIDE - 1 - thick, along)
			]:
				canvas.dot(spot.x, spot.y, tone)
	_line(canvas, 3, dark, dark)


static func _iron(canvas: PixelCanvas, body: Color, light: Color, dark: Color) -> void:
	_line(canvas, 1, body.lerp(light, 0.45), dark)
	# Warning stripes along the head and the foot.
	for x: int in range(2, SIDE - 2):
		for y: int in 3:
			var on: bool = posmod(x + y, 8) < 4
			canvas.dot(x, 2 + y, light if on else dark)
			canvas.dot(x, SIDE - 5 + y, light.lerp(dark, 0.3) if on else dark)
	for scratch: int in 7:
		var at: Vector2i = Vector2i(canvas.rng.randi_range(9, 32), canvas.rng.randi_range(10, 36))
		canvas.rect(at.x, at.y, 5, 1, body.lerp(light, 0.1))


static func _rivets(canvas: PixelCanvas, body: Color, light: Color, dark: Color) -> void:
	_line(canvas, 1, light, dark)
	_line(canvas, 5, body.lerp(light, 0.3), body.lerp(dark, 0.5))
	for along: int in range(3, SIDE - 2, 6):
		for spot: Vector2i in [
			Vector2i(along, 3),
			Vector2i(along, SIDE - 4),
			Vector2i(3, along),
			Vector2i(SIDE - 4, along)
		]:
			canvas.dot(spot.x, spot.y, light)
			canvas.dot(spot.x, spot.y + 1, dark)
	# The shine of enamel.
	for step: int in 9:
		canvas.rect(26 - step, 9 + step * 3, 5, 2, body.lerp(light, 0.09))


static func _stitches(canvas: PixelCanvas, body: Color, light: Color, dark: Color) -> void:
	for y: int in range(2, SIDE - 2):
		for x: int in range(2, SIDE - 2):
			if canvas.rng.randf() < 0.12:
				canvas.dot(x, y, body.lerp(dark, 0.25))
	_line(canvas, 1, body.lerp(light, 0.4), dark)
	for along: int in range(4, SIDE - 4, 5):
		canvas.rect(along, 4, 3, 1, light)
		canvas.rect(along, SIDE - 5, 3, 1, light)
		canvas.rect(4, along, 1, 3, light)
		canvas.rect(SIDE - 5, along, 1, 3, light)


static func _squares(canvas: PixelCanvas, body: Color, light: Color, dark: Color) -> void:
	for along: int in range(6, SIDE - 3, 6):
		canvas.rect(3, along, SIDE - 6, 1, body.lerp(light, 0.13))
		canvas.rect(along, 3, 1, SIDE - 6, body.lerp(light, 0.13))
	_line(canvas, 1, body.lerp(light, 0.5), dark)
	_line(canvas, 2, light.lerp(body, 0.35), light.lerp(body, 0.6))
	for corner: Vector2i in [
		Vector2i(1, 1), Vector2i(SIDE - 6, 1), Vector2i(1, SIDE - 6), Vector2i(SIDE - 6, SIDE - 6)
	]:
		canvas.rect(corner.x, corner.y, 5, 5, light)
		canvas.rect(corner.x + 1, corner.y + 1, 3, 3, dark)
