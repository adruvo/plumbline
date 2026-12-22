extends RefCounted
## The picture on the app icon: the miner of the game looks out over the rock, on his cable,
## with his lamp lit. The splash shows him whole, hanging on it. Both are painted by the same
## code as in the game (MinerRig, MinerFrames), so they can never differ from him.
## tools/build_icon.gd turns it into files. Keep the subject inside the middle 60 percent
## of the layer: launchers cut the rest away.

## Pixels of the layer per painted pixel, and the middle of the layer in painted pixels.
const PIXEL: int = 40
const SIDE: int = 39
const MIDDLE: Vector2i = Vector2i(19, 19)
## The row where the rock in front of him begins.
const LEDGE: int = 27
## The first screen shows more of the cable and him smaller.
const SPLASH_PIXEL: int = 24
const SPLASH_SIDE: int = 65
const ROCK: Array[Color] = [
	Color("17302f"), Color("1f4a48"), Color("2f7a72"), Color("55b8a5"), Color("a8e8cf")
]
const WALL: Array[Color] = [Color("1a1220"), Color("2a1c2c"), Color("402838"), Color("6b4038")]


func background(size: int) -> Node:
	var image: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y: int in SIDE:
		for x: int in SIDE:
			# The light of his lamp on the wall behind him, in steps.
			var far: float = Vector2(x - MIDDLE.x - 3, y - MIDDLE.y + 3).length()
			var tone: int = 3 if far < 9.5 else (2 if far < 13.5 else (1 if far < 17.0 else 0))
			# Bricks of the shale, a shade darker in the joints.
			var shift: int = 4 if (y / 5) % 2 == 0 else 0
			if y % 5 == 0 or (x + shift) % 9 == 0:
				tone = maxi(tone - 1, 0)
			image.set_pixel(x, y, WALL[tone])
	return _shown(image, size, PIXEL)


func foreground(size: int) -> Node:
	var image: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	MinerRig.prepare()
	var rig: MinerRig = MinerRig.new()
	rig.torso(Vector2(0.0, 1.0), Vector2(0.0, 9.0))
	rig.collar(Vector2(0.0, 1.0))
	rig.head(Vector2i(0, 2), MinerRig.Face.CALM, Vector2i.LEFT, true, 0, false)
	rig.glove(Vector2(-9.0, 6.5))
	rig.glove(Vector2(9.0, 6.5))
	var miner: Image = rig.finish(false)
	_cable(image, MIDDLE.x - 7, 0, MIDDLE.y - 1)
	var corner: Vector2i = MIDDLE - MinerRig.MIDDLE + Vector2i(0, 1)
	image.blend_rect(miner, Rect2i(Vector2i.ZERO, miner.get_size()), corner)
	_ledge(image)
	# His hands lie on the rock.
	for side: int in [-1, 1]:
		var hand: Rect2i = Rect2i(MinerRig.MIDDLE + Vector2i(side * 9 - 3, 3), Vector2i(7, 7))
		image.blend_rect(miner, hand, corner + hand.position)
	return _shown(image, size, PIXEL)


## He alone, on his cable: there is no rock on the first screen, it is all dark there.
func splash(size: int) -> Node:
	var image: Image = Image.create_empty(SPLASH_SIDE, SPLASH_SIDE, false, Image.FORMAT_RGBA8)
	MinerRig.prepare()
	var frame: MinerFrames = MinerFrames.new()
	frame.pose = MinerPainter.Pose.HANG
	frame.settle()
	var miner: Image = frame.paint()
	var middle: Vector2i = Vector2i.ONE * (SPLASH_SIDE / 2) + Vector2i(0, 4)
	_cable(image, middle.x + roundi(frame.hook.x), 0, middle.y + roundi(frame.hook.y))
	for y: int in 14:
		# It comes out of the dark.
		for x: int in SPLASH_SIDE:
			var tone: Color = image.get_pixel(x, y)
			image.set_pixel(x, y, Color(tone, tone.a * float(y) / 14.0))
	image.blend_rect(miner, Rect2i(Vector2i.ZERO, miner.get_size()), middle - MinerRig.MIDDLE)
	return _shown(image, size, SPLASH_PIXEL)


## The cable of the game: two strands, light and dark, that wind around each other.
static func _cable(image: Image, x: int, from: int, to: int) -> void:
	for y: int in range(from, to):
		image.set_pixel(x - 1, y, Color("0c1416"))
		image.set_pixel(x, y, Color("b9f5dc") if y % 4 < 2 else Color("6fd3b4"))
		image.set_pixel(x + 1, y, Color("6fd3b4") if y % 4 < 2 else Color("3b8f7c"))
		image.set_pixel(x + 2, y, Color("0c1416"))


## Teal shale with a lit edge, and a gem on each side of it.
static func _ledge(image: Image) -> void:
	for x: int in SIDE:
		var top: int = LEDGE + [0, 0, 1, 0, 0, 0, 1, 1, 0][x % 9]
		image.set_pixel(x, top - 1, Color("0c1416"))
		for y: int in range(top, SIDE):
			var deep: int = y - top
			var tone: int = 4 if deep == 0 else (3 if deep == 1 else (2 if deep < 5 else 1))
			var shift: int = 4 if (deep / 4) % 2 == 0 else 0
			if deep > 1 and (deep % 4 == 1 or (x + shift) % 8 == 0):
				tone -= 1
			image.set_pixel(x, y, ROCK[tone])


static func _shown(image: Image, size: int, pixel: int) -> TextureRect:
	var side: int = image.get_width()
	image.resize(side * pixel, side * pixel, Image.INTERPOLATE_NEAREST)
	var rect: TextureRect = TextureRect.new()
	rect.texture = ImageTexture.create_from_image(image)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The middle of the middle pixel lies in the middle of the layer.
	rect.position = Vector2.ONE * float(size - side * pixel) * 0.5
	return rect
