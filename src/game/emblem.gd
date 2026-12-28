class_name Emblem
extends TextureRect
## The picture of one relic, one cable or one part of the shop, no two alike. Each is a short
## recipe of shapes on a grid of 24 pixels; light from the upper left and the dark outline are
## put on by the painter, so all of them look made by one hand.
##
## A recipe is a row of shapes, painted in order, the last letter is the color:
##   r x,y,width,height   a block        o x,y,radius   a disc       p x,y   a pixel
##   l x1,y1,x2,y2,width  a line         t x,y,width,height   a wedge that points down

const GRID: int = 24
const CUT: String = "x"
const INKS: Dictionary[String, Color] = {
	"s": Color("a3afbd"),
	"i": Color("566170"),
	"k": Color("241d2b"),
	"b": Color("c98a34"),
	"g": Color("ffcf55"),
	"w": Color("93623a"),
	"d": Color("5b3a27"),
	"r": Color("d9463c"),
	"o": Color("ff8a35"),
	"y": Color("ffe07a"),
	"t": Color("55cdb0"),
	"n": Color("7fc24c"),
	"u": Color("5aa7e8"),
	"v": Color("a58cf5"),
	"c": Color("f3e3c0"),
	"m": Color("ee8fa8"),
	"h": Color("fffbe6"),
	"e": Color("c79a5b"),
	"a": Color("a9ecff"),
}
const RELICS: PackedStringArray = [
	"o12,11,9r o12,11,4x r2,12,20,11x r3,11,6,6r r15,11,6,6r r3,17,6,4s r15,17,6,4s o12,17,2g",
	"r5,2,14,4w r5,18,14,4w r8,6,8,12v l8,10,15,7,1c l8,14,15,11,1c l8,17,15,15,1c",
	"r11,1,3,8i o7,14,5s o17,14,5s r3,10,7,8s r14,10,7,8s r3,13,7,1i r14,13,7,1i p6,11h p17,11h",
	"r8,1,8,5i t5,7,14,16s l7,12,16,9,1k l9,16,14,13,1k p9,3r p14,3r",
	"o10,13,6g o16,8,4g r20,8,3,2o p17,7k l2,9,6,13,3b r9,19,1,3k r12,19,1,3k o9,13,3b",
	"r3,2,3,20w r18,2,3,20w r6,4,12,3w r5,18,14,2s p7,20s p10,20s p13,20s p16,20s p8,17y",
	"l9,14,18,4,4s l11,15,19,6,1h l3,20,8,15,4w p5,18g p7,16g l14,20,21,20,2t l18,17,18,22,1t",
	"o12,15,7s o12,14,4x r2,6,10,9x r14,5,3,9s o15,4,3b o15,4,1x l5,12,5,16,2s p4,11h",
	"r2,3,11,3s r6,6,3,15s p7,21s o17,9,4u o17,9,2h o19,17,3u o19,17,1h o14,15,1u",
	"r9,2,6,4i r11,3,2,2k r7,7,10,4i r5,11,14,5i r3,16,18,6i r9,14,6,4g",
	"o12,12,10i o12,12,7v o12,12,4m l7,15,12,8,2a l12,8,16,14,2a p12,12h p9,11h",
	"r10,1,4,3b o12,9,6g r6,9,13,8g r3,17,18,3g o12,21,2b r8,8,2,7h",
	"r10,1,4,22i l4,6,19,3,3o l4,11,19,8,3r l4,16,19,13,3o l4,21,19,18,3r p7,5y p12,9y p9,14y",
	"r6,4,4,11r r11,4,4,11r r5,8,11,2c l15,3,20,1,1c p21,1y r9,16,4,2o t5,18,12,6o",
	"r11,1,2,7c r8,8,8,3b t7,11,10,12b r9,12,2,4y",
	"r11,1,3,9w o7,14,5n o17,14,5n r3,10,7,8n r14,10,7,8n l4,17,9,11,1c l20,17,15,11,1c",
	"o12,11,10i o12,10,5x r8,11,9,13x p4,8g p4,13g p20,8g p20,13g p8,3g p16,3g r3,18,5,3r r16,18,5,3u",
	"r1,9,21,10g r4,9,1,6k r7,9,1,4k r10,9,1,6k r13,9,1,4k r16,9,1,6k r19,3,3,18r",
	"o12,12,11u o12,12,9x o12,12,7t o12,12,5x o12,12,3s p11,11h",
	(
		"r2,3,5,18n r17,3,5,18n p7,5h p7,10h p7,15h "
		+ "p16,7h p16,12h p16,17h l14,2,9,11,3y l9,12,14,12,2y l14,12,9,21,3y"
	),
	"r10,1,4,4i r3,9,2,14t r19,9,2,14t o12,10,8b o12,10,5w o12,10,2s",
	(
		"o12,8,7b r11,0,3,16b r4,7,16,3b o12,8,3k "
		+ "r2,17,20,5s l5,17,7,21,1k l10,17,12,21,1k l15,17,17,21,1k"
	),
	(
		"r0,2,24,2t r5,4,1,6i r18,4,1,6i o8,10,3o o13,9,3g "
		+ "o17,10,2u r3,11,18,7i r4,13,16,1s o8,20,2k o16,20,2k"
	),
	"l4,3,10,9,5s l14,14,20,20,5s l3,5,6,2,2i p13,9y p15,7y p9,14y p7,16y p12,12h",
	"o11,12,10u o11,12,7x o11,12,5u o11,12,2x r12,2,9,3u r20,1,3,6s",
	(
		"l2,4,8,11,1c l8,11,15,11,1c l15,11,22,4,1c o4,6,3r "
		+ "o10,11,3g o16,10,3v o21,4,2t l12,14,12,22,1c r11,19,3,4r"
	),
	"o8,16,7i o6,14,2s r11,8,4,4k l14,7,18,3,1c l18,3,21,6,1c l21,6,19,11,1c o19,12,2o p19,12h",
	"o11,10,9s o13,12,8x r12,12,12,12x l3,21,7,15,4w o15,15,4o p14,14h p17,17y",
	(
		"r1,9,10,13i r14,9,9,13i r1,9,10,1s r14,9,9,1s "
		+ "l12,1,12,22,3o l12,2,12,21,1h p10,15y p15,12y p9,19y"
	),
	(
		"o12,13,9u o12,13,4x r2,1,20,11x r3,7,6,6u r15,7,6,6u "
		+ "r3,3,6,4s r15,3,6,4s r11,5,2,6y l9,7,12,4,1y l15,7,12,4,1y"
	)
]
const CABLES: PackedStringArray = [
	(
		"o11,10,9t o11,10,4x l3,7,6,9,1h l8,2,9,5,1h "
		+ "l15,2,13,5,1h l19,8,16,9,1h l14,18,21,22,3t r19,20,4,3b"
	),
	"l4,3,20,6,3v l20,6,4,11,3v l4,11,20,15,3v l20,15,4,20,3v r2,1,5,3i r2,20,5,3i",
	"o7,7,6s o7,7,3x o17,17,6s o17,17,3x l9,9,15,15,4s l10,10,14,14,1k",
	(
		"o11,10,9e o11,10,4x l3,6,7,9,1d l9,1,9,5,1d "
		+ "l16,3,13,6,1d l19,12,15,12,1d l5,17,8,14,1d l15,17,20,23,4e o16,17,3b"
	),
	(
		"l11,1,12,12,4w l12,12,5,22,3w l12,12,19,21,3w l12,8,19,7,2w "
		+ "o5,7,3n o20,5,3n o20,14,2n p4,6y p19,4y"
	),
	(
		"l18,2,6,21,5a l18,2,6,21,1h r3,19,5,4s r16,1,5,4s "
		+ "l3,4,3,10,1h l1,7,5,7,1h l20,14,20,18,1h l18,16,22,16,1h"
	)
]
const PARTS: Dictionary[StringName, String] = {
	UpgradeTable.CABLE:
	"r2,2,4,20w r18,2,4,20w r6,4,12,16t l6,8,17,5,1k l6,12,17,9,1k l6,16,17,13,1k l6,19,17,17,1k",
	UpgradeTable.DRILL: "r7,1,10,6r r3,3,4,3i r8,7,8,3i t6,10,12,13s l8,14,15,11,1k l9,18,14,15,1k",
	UpgradeTable.TANK: "r10,1,5,3i r15,2,4,2r o12,7,5u r7,7,11,15u r7,12,11,3c r8,7,2,4h",
	UpgradeTable.BAG: "r7,2,2,7d r15,2,2,7d r8,2,8,2d o12,15,8w r5,8,15,3d r10,13,5,4g r12,14,1,2k",
	UpgradeTable.LAMP: "o11,13,9g r1,14,22,10x r1,13,21,3b r8,4,4,8y r14,6,6,6s o17,9,2h",
	UpgradeTable.WINCH:
	(
		"r2,7,12,11i r2,7,12,2s l4,11,11,11,1k l4,14,11,14,1k "
		+ "o17,12,6b o17,12,3w o17,12,1h r3,19,18,3d r5,3,3,4s"
	),
	UpgradeTable.PITONS: "r1,3,10,3s r5,6,2,16s r13,3,10,3s r17,6,2,16s p5,22s p17,22s",
	UpgradeTable.DYNAMITE:
	"r4,8,5,14r r10,7,5,15r r16,8,4,14r r3,13,18,3c l12,6,16,2,1c l16,2,20,3,1c o21,3,1y",
	UpgradeTable.RUNNER:
	(
		"l1,8,22,2,2t o8,5,3s o8,5,1k o16,3,3s o16,3,1k r11,6,2,5i "
		+ "r5,11,14,11w r5,11,14,3d r7,9,3,2g r11,8,3,3o r15,9,3,2g r10,15,4,4g r11,16,2,2k"
	),
	UpgradeTable.FORK:
	(
		"r6,1,3,11s r15,1,3,11s r6,11,12,3s r10,13,4,10w r10,20,4,3d "
		+ "l2,3,2,9,1a l0,1,0,11,1a l21,3,21,9,1a l23,1,23,11,1a p7,2h p16,2h"
	)
}

const BOOK: String = "r4,2,16,20r r4,2,3,20d r9,5,9,3c r9,10,7,1c r9,13,8,1c r17,3,2,18c p18,20s"
const MAP: String = (
	"r2,4,20,17c r8,4,1,17e r15,4,1,17e l4,8,11,12,2n "
	+ "l11,12,17,17,2r l15,14,19,18,1r l19,14,15,18,1r l4,16,7,17,1u"
)
## The machines in the halls, in the order of PatentTable.
const PATENTS: PackedStringArray = [
	(
		"r1,4,3,17w r20,4,3,17w r4,6,16,13t l4,9,19,6,1k l4,13,19,10,1k l4,17,19,14,1k "
		+ "l19,16,23,22,2t r2,11,1,3h r21,11,1,3h"
	),
	(
		"r9,0,6,4i r11,3,2,5s l12,8,5,8,2s l12,8,19,8,2s r4,8,2,7s r18,8,2,7s "
		+ "o7,16,4s o7,15,2x r3,11,2,4x o17,16,4s o17,15,2x r19,11,2,4x r8,19,1,3b r15,19,1,3b"
	),
	(
		"r2,6,15,6i r2,6,15,2s r17,7,5,3s r22,8,2,1y l7,12,5,20,4w r9,12,3,4k r5,2,8,4b "
		+ "p6,3h p8,3h p10,3h r14,15,1,6s r13,15,3,1s r18,15,1,6s r17,15,3,1s"
	),
	(
		"r11,0,2,6c r7,5,10,5b r8,10,8,3i t8,13,8,10s l9,15,14,13,1k l9,18,13,16,1k "
		+ "r2,2,1,20r r21,2,1,20r p2,1h p21,1h"
	),
	(
		"o7,9,6i o7,9,4c o7,9,1r l12,12,16,16,3t l16,16,12,21,3t l12,21,22,21,3t "
		+ "r18,3,5,10u r19,1,3,2s r19,4,1,7h"
	),
	(
		"l1,4,22,4,2t r3,6,3,7r r10,6,3,7r r17,6,3,7r r3,8,3,1c r10,8,3,1c r17,8,3,1c "
		+ "r4,13,1,3s r11,13,1,3s r18,13,1,3s o4,19,2o o11,19,3y o18,19,2o p11,19h"
	),
]

## What is different in a round of the endless mine, in the order of TwistTable.
## What is bought for one mine, see OutfitTable: a second coil, three lamps, a digger, a guide.
const OUTFITS: PackedStringArray = [
	"o9,11,8e o9,11,5w o9,11,2x o15,14,8t o15,14,5n o15,14,2x l2,3,8,5,2e l16,21,22,22,2t",
	(
		"r1,9,6,11i r9,4,6,16i r17,9,6,11i r2,11,4,7y r10,6,4,12y r18,11,4,7y "
		+ "l3,8,5,8,1s l11,2,13,2,1s l19,8,21,8,1s p3,13h p11,9h p19,13h r1,20,22,2w"
	),
	(
		"r3,3,18,9b r3,3,18,2g r5,6,5,4k r6,7,3,2a r13,6,6,1k r13,8,6,1k r8,12,8,3i "
		+ "t6,15,12,9s l8,17,15,16,1k l9,20,14,19,1k r1,10,3,5i r20,10,3,5i"
	),
	(
		"o12,8,5m r6,3,12,4b r5,6,14,2b o12,3,2y p10,8k p14,8k r9,10,6,2d "
		+ "r6,13,12,10u r11,13,2,10c l17,15,21,20,2u r19,18,4,4i r20,19,2,2y"
	),
]
const TWISTS: PackedStringArray = [
	(
		"l12,2,12,12,3a t6,11,13,8a r3,20,18,3w l6,5,6,12,1a l18,5,18,12,1a "
		+ "p4,8h p20,9h p9,3h p15,4h"
	),
	(
		"o12,5,5i o12,5,2k l7,5,7,14,1c l17,5,17,10,1c r3,14,9,8s r5,16,5,1h "
		+ "r14,10,7,5b r15,11,3,1g"
	),
	(
		"o7,8,5r o17,14,5v o5,7,1h o9,7,1h o15,13,1h o19,13,1h l3,13,5,17,1r l11,13,9,17,1r "
		+ "l13,19,15,22,1v l21,19,19,22,1v"
	),
	(
		"r1,1,22,22k o12,8,5i o12,8,3k l4,18,4,22,2s l12,16,12,22,2s l20,18,20,22,2s "
		+ "o4,17,2y o12,15,2y o20,17,2y"
	),
	"l5,1,5,8,1t l5,8,18,11,1t l18,11,7,16,1t l7,16,19,22,1t o18,11,2r r15,20,7,3s",
	"r5,8,4,13r r10,6,4,15r r15,8,4,13r r4,12,16,3w l12,6,15,2,1c o16,2,2o p16,1y " + "l3,3,8,6,2i",
	"r1,1,22,4d r1,4,22,2w t2,7,7,8s t10,9,6,7i t17,7,6,8s r3,20,4,3i r15,21,6,2s p9,18s p20,18i",
]

static var _painted: Dictionary[String, ImageTexture] = {}


static func create(picture: ImageTexture, side: float) -> Emblem:
	var made: Emblem = Emblem.new()
	made.texture = picture
	made.custom_minimum_size = Vector2(side, side)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return made


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED


static func relic(id: int) -> ImageTexture:
	if PatentTable.is_valid(id):
		return _picture(PATENTS[id - PatentTable.FIRST])
	if TwistTable.is_valid(id):
		return _picture(TWISTS[id - TwistTable.FIRST])
	return _picture(RELICS[id])


static func cable(id: int) -> ImageTexture:
	return _picture(CABLES[id])


static func outfit(id: int) -> ImageTexture:
	return _picture(OUTFITS[id])


static func part(id: StringName) -> ImageTexture:
	return _picture(PARTS[id])


## The contracts of the menu.
static func map() -> ImageTexture:
	return _picture(MAP)


## The ledger of the menu.
static func book() -> ImageTexture:
	return _picture(BOOK)


## A recipe of somebody else, painted once like the others.
static func painted(recipe: String) -> ImageTexture:
	return _picture(recipe)


## The same picture drawn larger, for the icon of a button.
static func enlarged(picture: ImageTexture, times: int) -> ImageTexture:
	var image: Image = picture.get_image().duplicate()
	var size_now: Vector2i = image.get_size() * times
	image.resize(size_now.x, size_now.y, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


static func _picture(recipe: String) -> ImageTexture:
	UiArt.finish()
	if not _painted.has(recipe):
		_painted[recipe] = paint(recipe)
	return _painted[recipe]


static func paint(recipe: String) -> ImageTexture:
	return draft(recipe).texture()


## The picture before it goes to the graphics card: a thread that paints ahead may read this
## one, but never a texture, which would wait for the main thread.
static func draft(recipe: String) -> PixelCanvas:
	# One pixel more on every side holds the outline.
	var canvas: PixelCanvas = PixelCanvas.new(GRID + 2, GRID + 2)
	for shape: String in recipe.split(" ", false):
		var ink: String = shape.right(1)
		var color: Color = Color.TRANSPARENT if ink == CUT else INKS[ink]
		var at: PackedInt32Array = PackedInt32Array()
		for number: String in shape.substr(1, shape.length() - 2).split(","):
			at.append(int(number))
		_shape(canvas, shape.left(1), at, color)
	_shade(canvas)
	canvas.outline()
	return canvas


static func _shape(canvas: PixelCanvas, form: String, at: PackedInt32Array, color: Color) -> void:
	var x: int = at[0] + 1
	var y: int = at[1] + 1
	match form:
		"p":
			canvas.dot(x, y, color)
		"r":
			for row: int in at[3]:
				for column: int in at[2]:
					canvas.dot(x + column, y + row, color)
		"o":
			canvas.disc(Vector2(x, y), float(at[2]) + 0.35, color)
		"t":
			for row: int in at[3]:
				var wide: int = maxi(roundi(float(at[2]) * (1.0 - float(row) / float(at[3]))), 1)
				for column: int in wide:
					canvas.dot(x + (at[2] - wide) / 2 + column, y + row, color)
		"l":
			_line(canvas, Vector2(x, y), Vector2(at[2] + 1, at[3] + 1), at[4], color)


static func _line(canvas: PixelCanvas, from: Vector2, to: Vector2, wide: int, color: Color) -> void:
	var steps: int = maxi(ceili(maxf(absf(to.x - from.x), absf(to.y - from.y))), 1)
	for step: int in steps + 1:
		var spot: Vector2 = from.lerp(to, float(step) / float(steps)).round()
		var corner: Vector2i = Vector2i(spot) - Vector2i(wide / 2, wide / 2)
		for y: int in wide:
			for x: int in wide:
				canvas.dot(corner.x + x, corner.y + y, color)


## Every patch of one color gets a lit edge up and left and a dark one down and right.
static func _shade(canvas: PixelCanvas) -> void:
	var flat: Image = canvas.image.duplicate()
	var last: int = GRID + 1
	for y: int in range(1, last):
		for x: int in range(1, last):
			var color: Color = flat.get_pixel(x, y)
			if color.a < 0.5:
				continue
			var above: bool = flat.get_pixel(x, y - 1) != color
			var left: bool = flat.get_pixel(x - 1, y) != color
			var below: bool = flat.get_pixel(x, y + 1) != color
			var right: bool = flat.get_pixel(x + 1, y) != color
			if (above and below) or (left and right):
				continue
			if above or left:
				canvas.dot(x, y, color.lightened(0.38 if above else 0.2))
			elif below or right:
				canvas.dot(x, y, color.darkened(0.36 if below else 0.22).lerp(Color("3a2050"), 0.1))
