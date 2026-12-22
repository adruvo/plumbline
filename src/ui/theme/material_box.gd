class_name MaterialBox
extends StyleBox
## A box made of something: a plank, an enamel sign, an iron plate, a crate board, old paper.
## The pictures are painted once in code, on the pixel grid of the mine, and stretched by
## tiling their middle, so every button and page of the UI is a thing from the winch house.

enum Kind { PLANK, ENAMEL, PLATE, BOARD, BOARD_LIT, PAPER, PAPER_LIT, NOTE, BRASS }

## Screen units per painted pixel.
const PIXEL: int = 3
const SIDE: int = 48
const RUST: Color = Color("5a2f1c")
const WOOD: PackedColorArray = [Color("22150f"), Color("49301f"), Color("7a5537")]
const CRATE: PackedColorArray = [Color("17110e"), Color("2c211b"), Color("463528")]
const IRON: PackedColorArray = [Color("14161a"), Color("3d434c"), Color("7d8791")]
const BRASS: PackedColorArray = [Color("3d2310"), Color("99652a"), Color("f0c566")]
## The dark enamel of the instruments.
const BOTTLE: Color = Color("12221f")
const SOOT: Color = Color("1d1815")
const PAPER: Color = Color("cdb68b")
const NOTE: Color = Color("e2d2ae")
## Ink of the words on paper, and the quieter ones.
const INK: Color = Color("2b1b12")
const INK_RED: Color = Color("7c2413")
const INK_GREEN: Color = Color("124a3d")

static var _pictures: Dictionary[int, ImageTexture] = {}

@export var kind: Kind = Kind.PLANK
@export var tint: Color = Color.WHITE


static func create(of: Kind, sides: float, ends: float, tone: Color = Color.WHITE) -> MaterialBox:
	var box: MaterialBox = MaterialBox.new()
	box.kind = of
	box.tint = tone
	box.content_margin_left = sides
	box.content_margin_right = sides
	box.content_margin_top = ends
	box.content_margin_bottom = ends
	return box


## Width of the part of the picture that is never tiled, in painted pixels.
static func edge(of: Kind) -> int:
	match of:
		Kind.PLANK, Kind.ENAMEL:
			return 7
		Kind.PLATE:
			return 9
		Kind.BRASS:
			return 5
	return 8


func _draw(item: RID, rect: Rect2) -> void:
	var picture: ImageTexture = picture_of(kind)
	var rim: float = minf(float(edge(kind) * PIXEL), minf(rect.size.x, rect.size.y) * 0.5)
	var corner: Vector2 = Vector2(rim, rim)
	RenderingServer.canvas_item_add_nine_patch(
		item,
		rect,
		Rect2(Vector2.ZERO, picture.get_size()),
		picture.get_rid(),
		corner,
		corner,
		RenderingServer.NINE_PATCH_TILE,
		RenderingServer.NINE_PATCH_TILE,
		true,
		tint
	)


static func picture_of(of: Kind) -> ImageTexture:
	UiArt.finish()
	if not _pictures.has(of):
		var canvas: PixelCanvas = PixelCanvas.new(SIDE, SIDE, 40 + of)
		match of:
			Kind.PLANK:
				_plank(canvas)
			Kind.ENAMEL:
				_enamel(canvas)
			Kind.PLATE:
				_plate(canvas)
			Kind.BOARD, Kind.BOARD_LIT:
				_board(canvas, of == Kind.BOARD_LIT)
			Kind.BRASS:
				_brass(canvas)
			_:
				_paper(canvas, of)
		var side: int = SIDE * PIXEL
		canvas.image.resize(side, side, Image.INTERPOLATE_NEAREST)
		_pictures[of] = canvas.texture()
	return _pictures[of]


## Long streaks of grain that end before the tiled middle does.
static func _grain(canvas: PixelCanvas, body: Color, dark: Color, count: int, rim: int) -> void:
	for streak: int in count:
		var long: int = canvas.rng.randi_range(5, 16)
		var x: int = canvas.rng.randi_range(rim, SIDE - rim - long)
		var y: int = canvas.rng.randi_range(3, SIDE - 5)
		var tone: Color = body.lerp(dark, canvas.rng.randf_range(0.2, 0.55))
		canvas.rect(x, y, long, 1, tone)


## Clears the pixels outside of rounded corners.
static func _round(canvas: PixelCanvas) -> void:
	var last: int = SIDE - 1
	for spot: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		for x: int in [spot.x, last - spot.x]:
			for y: int in [spot.y, last - spot.y]:
				canvas.dot(x, y, Color.TRANSPARENT)


static func _frame(canvas: PixelCanvas, inset: int, light: Color, dark: Color) -> void:
	var long: int = SIDE - 2 * inset
	canvas.rect(inset, inset, long, 1, light)
	canvas.rect(inset, inset, 1, long, light)
	canvas.rect(inset, SIDE - 1 - inset, long, 1, dark)
	canvas.rect(SIDE - 1 - inset, inset, 1, long, dark)


static func _nails(canvas: PixelCanvas, inset: int, light: Color, dark: Color) -> void:
	for x: int in [inset, SIDE - inset - 2]:
		for y: int in [inset, SIDE - inset - 2]:
			canvas.rect(x, y, 2, 2, dark)
			canvas.dot(x, y, light)


static func _plank(canvas: PixelCanvas) -> void:
	canvas.rect(0, 0, SIDE, SIDE, WOOD[0])
	canvas.rect(1, 1, SIDE - 2, SIDE - 3, WOOD[1])
	_grain(canvas, WOOD[1], WOOD[0], 26, 7)
	canvas.rect(1, 1, SIDE - 2, 1, WOOD[2])
	canvas.rect(1, SIDE - 4, SIDE - 2, 2, WOOD[1].lerp(WOOD[0], 0.6))
	# Sawn ends, a little lighter.
	canvas.rect(1, 2, 1, SIDE - 6, WOOD[2].lerp(WOOD[1], 0.5))
	canvas.rect(SIDE - 2, 2, 1, SIDE - 6, WOOD[0].lerp(WOOD[1], 0.4))
	_nails(canvas, 4, IRON[2], WOOD[0])
	_round(canvas)


## A street sign: enamel over iron, a pale line inside the rim, chipped at the screws.
static func _enamel(canvas: PixelCanvas) -> void:
	var body: Color = Palette.ACCENT
	canvas.rect(0, 0, SIDE, SIDE, Color("0c2a24"))
	canvas.rect(1, 1, SIDE - 2, SIDE - 3, body)
	canvas.rect(1, 1, SIDE - 2, 1, Color("d6fff2"))
	canvas.rect(1, SIDE - 5, SIDE - 2, 3, body.darkened(0.28))
	_frame(canvas, 3, Color("eafff8"), Color("bdeedd"))
	for x: int in [1, SIDE - 4]:
		for y: int in [1, SIDE - 5]:
			canvas.rect(x, y, 3, 3, RUST)
			canvas.dot(x + 1, y + 1, IRON[2])
	canvas.dot(4, 1, RUST)
	canvas.dot(1, 4, RUST)
	canvas.dot(SIDE - 2, SIDE - 6, RUST)
	_round(canvas)


## A plate of the instruments: dark enamel in a brass rim with a screw in every corner.
static func _brass(canvas: PixelCanvas) -> void:
	canvas.rect(0, 0, SIDE, SIDE, Color("0b0706"))
	canvas.rect(1, 1, SIDE - 2, SIDE - 2, BRASS[1])
	_frame(canvas, 1, BRASS[2], BRASS[1].darkened(0.3))
	_frame(canvas, 2, BRASS[1], BRASS[0])
	canvas.rect(3, 3, SIDE - 6, SIDE - 6, BOTTLE.darkened(0.55))
	canvas.rect(4, 4, SIDE - 7, SIDE - 7, BOTTLE)
	canvas.rect(4, 4, SIDE - 8, 1, BOTTLE.lightened(0.1))
	for x: int in [2, SIDE - 4]:
		for y: int in [2, SIDE - 4]:
			canvas.rect(x, y, 2, 2, BRASS[1])
			canvas.dot(x, y, Color("fff0b8"))
			canvas.dot(x + 1, y + 1, BRASS[0])
	_round(canvas)


## The page itself: a blackened board in an iron frame with rivets.
static func _plate(canvas: PixelCanvas) -> void:
	canvas.rect(0, 0, SIDE, SIDE, IRON[0])
	canvas.rect(1, 1, SIDE - 2, SIDE - 2, IRON[1])
	_frame(canvas, 1, IRON[2], IRON[1].lerp(IRON[0], 0.6))
	canvas.rect(5, 5, SIDE - 10, SIDE - 10, IRON[0])
	canvas.rect(6, 6, SIDE - 12, SIDE - 12, SOOT)
	for row: int in 3:
		canvas.rect(6, 15 + row * 10, SIDE - 12, 1, SOOT.darkened(0.28))
	_grain(canvas, SOOT, SOOT.darkened(0.5), 9, 9)
	canvas.rect(6, 6, SIDE - 12, 2, SOOT.darkened(0.4))
	_nails(canvas, 2, Color("c3ccd6"), IRON[0])
	_round(canvas)


## A crate board with iron corners.
static func _board(canvas: PixelCanvas, lit: bool) -> void:
	var body: Color = CRATE[2].lerp(CRATE[1], 0.45) if lit else CRATE[1]
	canvas.rect(0, 0, SIDE, SIDE, CRATE[0])
	canvas.rect(1, 1, SIDE - 2, SIDE - 2, body)
	_grain(canvas, body, CRATE[0], 16, 8)
	_frame(canvas, 1, CRATE[2].lightened(0.08), CRATE[0])
	if lit:
		_frame(canvas, 1, Palette.ACCENT, Palette.ACCENT.darkened(0.3))
	var iron: Color = Palette.ACCENT if lit else IRON[1]
	for along: int in 7:
		var thick: int = 3 if along < 3 else 2
		for x: int in [along, SIDE - 1 - along]:
			canvas.rect(x, 0, 1, thick, iron)
			canvas.rect(x, SIDE - thick, 1, thick, iron.darkened(0.35))
		for y: int in [along, SIDE - 1 - along]:
			canvas.rect(0, y, thick, 1, iron)
			canvas.rect(SIDE - thick, y, thick, 1, iron.darkened(0.35))
	_nails(canvas, 1, Color("dfe6ec"), IRON[0])
	_round(canvas)


## Old paper: stained, darker towards torn edges. A lit sheet has an ink line around it.
static func _paper(canvas: PixelCanvas, of: Kind) -> void:
	var body: Color = NOTE if of == Kind.NOTE else PAPER
	for y: int in SIDE:
		for x: int in SIDE:
			var rim: int = mini(mini(x, SIDE - 1 - x), mini(y, SIDE - 1 - y))
			var tone: Color = body
			if canvas.rng.randf() < 0.05:
				tone = body.darkened(0.06)
			if 1.0 - float(rim) / 7.0 > PixelCanvas.threshold(x, y):
				tone = body.lerp(Color("8d6a3f"), 0.4)
			canvas.dot(x, y, tone)
	for along: int in SIDE:
		for side: int in 4:
			if canvas.rng.randf() > 0.3:
				continue
			var spot: Vector2i = Vector2i(along, 0)
			match side:
				1:
					spot = Vector2i(along, SIDE - 1)
				2:
					spot = Vector2i(0, along)
				3:
					spot = Vector2i(SIDE - 1, along)
			canvas.dot(spot.x, spot.y, Color.TRANSPARENT)
	if of == Kind.PAPER_LIT:
		for inset: int in [2, 3]:
			_frame(canvas, inset, INK_GREEN, INK_GREEN)
	elif of == Kind.PAPER:
		_frame(canvas, 3, body.darkened(0.35), body.darkened(0.35))
	_round(canvas)
