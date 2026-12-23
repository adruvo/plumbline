class_name HunterArt
extends RefCounted
## The five creatures that hear the drill, painted once in code, see MineHunter. Each looks to
## the right and has three pictures: two of its walk and one with everything open that bites.

const SIZE: Vector2i = Vector2i(48, 34)
## The middle of the body, which stands on the middle of a tile.
const MIDDLE: Vector2 = Vector2(22.0, 18.0)
const WALKS: int = 2
const STRIKE: int = 2
const FRAMES: int = 3
const COUNT: int = 5

## The light each of them carries, by layer.
const GLOW: PackedColorArray = [
	Color("ffb27a"), Color("7fd8ff"), Color("ff8a2e"), Color("b79bff"), Color("ffd6dc")
]
const PELT: PackedColorArray = [
	Color("241820"), Color("4a3038"), Color("6e4a4a"), Color("96705e"), Color("c29a7a")
]
const PINK: PackedColorArray = [Color("8e3c48"), Color("d9737a"), Color("ffb3a8")]
const SLATE: PackedColorArray = [
	Color("141a2c"), Color("24344e"), Color("3a5878"), Color("5f8ba6"), Color("a5d0dc")
]
const COAL: PackedColorArray = [
	Color("140e14"), Color("28191e"), Color("402428"), Color("6a3430"), Color("99503a")
]
const FIRE: PackedColorArray = [Color("c23a16"), Color("ff7a1e"), Color("ffd45c")]
const IRON: PackedColorArray = [
	Color("1c1a30"), Color("34325a"), Color("565890"), Color("8488c0"), Color("c4c8ee")
]
const PALE: PackedColorArray = [
	Color("7a4452"), Color("b87a80"), Color("e0b4ae"), Color("f6dfd2"), Color("fffaf0")
]
const TOOTH: Color = Color("fff3d6")
const VOID: Color = Color("180a12")

static var _kept: Dictionary[int, ImageTexture] = {}


## kind: 1 to 5, the layer it lives in.
static func picture(kind: int, frame: int) -> ImageTexture:
	var key: int = clampi(kind, 1, COUNT) * FRAMES + clampi(frame, 0, FRAMES - 1)
	if not _kept.has(key):
		_kept[key] = _paint(clampi(kind, 1, COUNT), clampi(frame, 0, FRAMES - 1))
	return _kept[key]


## Painted before anybody meets one: the first picture would cost a frame.
static func prepare() -> void:
	for kind: int in range(1, COUNT + 1):
		for frame: int in FRAMES:
			picture(kind, frame)


static func _paint(kind: int, frame: int) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(SIZE.x, SIZE.y, 40 + kind)
	match kind:
		1:
			_mole(canvas, frame)
		2:
			_eel(canvas, frame)
		3:
			_salamander(canvas, frame)
		4:
			_crab(canvas, frame)
		5:
			_warden(canvas, frame)
	canvas.outline()
	return canvas.texture()


## A round body lit from above, dithered between the colors of its ramp.
static func _blob(
	canvas: PixelCanvas, middle: Vector2, half: Vector2, ramp: PackedColorArray, lift: float = 0.0
) -> void:
	for y: int in range(floori(middle.y - half.y), ceili(middle.y + half.y) + 1):
		for x: int in range(floori(middle.x - half.x), ceili(middle.x + half.x) + 1):
			var way: Vector2 = (Vector2(x, y) - middle) / half
			if way.length_squared() > 1.0:
				continue
			var light: float = 0.52 - way.y * 0.42 + way.x * 0.12 - way.length_squared() * 0.16
			canvas.dot(x, y, PixelCanvas.blend(ramp, light + lift, x, y))


## Fur: short strokes that run back along the body.
static func _fur(canvas: PixelCanvas, area: Rect2i, tone: Color, strokes: int) -> void:
	for stroke: int in strokes:
		var x: int = area.position.x + canvas.rng.randi_range(0, area.size.x - 1)
		var y: int = area.position.y + canvas.rng.randi_range(0, area.size.y - 1)
		if canvas.filled(x, y) and canvas.filled(x - 2, y):
			canvas.rect(x - 2, y, 3, 1, tone)


## Velvet, a star of pink fingers for a nose and hands like shovels. It has no eyes at all.
static func _mole(canvas: PixelCanvas, frame: int) -> void:
	var open: bool = frame == STRIKE
	var step: int = 2 if frame == 1 else 0
	canvas.beam(Vector2i(3, 20), Vector2i(9, 18), 2, PINK)
	_blob(canvas, Vector2(18.0, 17.0), Vector2(13.0, 11.0), PELT)
	_blob(canvas, Vector2(28.0, 19.0), Vector2(9.0, 8.0), PELT, 0.06)
	_fur(canvas, Rect2i(6, 8, 26, 16), PELT[1], 16)
	_fur(canvas, Rect2i(10, 7, 20, 7), PELT[4], 9)
	# The far hand, then the near one with its white claws.
	for hand: int in 2:
		var x: int = 24 + hand * 5 + (step if hand == 0 else -step)
		var y: int = 25 - (9 if open and hand == 1 else 0)
		_blob(canvas, Vector2(x, y), Vector2(5.0, 4.0), PINK, -0.1 if hand == 0 else 0.2)
		for claw: int in 4:
			canvas.rect(x + 1 + claw / 2, y - 3 + claw * 2, 4 - claw / 2, 1, TOOTH)
	canvas.rect(10 + step, 27, 5, 2, PINK[1])
	var nose: Vector2 = Vector2(37.0, 19.0)
	if open:
		canvas.disc(Vector2(33.0, 23.0), 4.0, VOID)
		for tooth: int in 3:
			canvas.rect(31 + tooth * 2, 20, 1, 2, TOOTH)
			canvas.rect(31 + tooth * 2, 25, 1, 2, TOOTH)
	for finger: int in 9:
		var way: Vector2 = Vector2.from_angle(float(finger) * TAU / 9.0 + (0.2 if open else 0.0))
		var far: float = 6.0 if open else 4.6
		canvas.dot(roundi(nose.x + way.x * far), roundi(nose.y + way.y * far), PINK[2])
		canvas.dot(roundi(nose.x + way.x * 3.0), roundi(nose.y + way.y * 3.0), PINK[1])
		canvas.dot(roundi(nose.x + way.x * 4.0), roundi(nose.y + way.y * 4.0), PINK[1])
	canvas.disc(nose, 2.0, PINK[1])
	canvas.dot(37, 18, PINK[2])


## A slab of slate that bends, with a round mouth full of teeth where a face should be.
static func _eel(canvas: PixelCanvas, frame: int) -> void:
	var open: bool = frame == STRIKE
	var phase: float = [0.0, 1.6, 0.8][frame]
	for link: int in 11:
		var share: float = float(link) / 10.0
		var x: float = 4.0 + share * 27.0
		var y: float = 18.0 + sin(share * 5.2 + phase) * 4.5 * (1.0 - share * 0.5)
		var thick: float = lerpf(2.4, 8.0, share)
		_blob(canvas, Vector2(x, y), Vector2(4.0, thick), SLATE, -0.1 if link % 2 == 0 else 0.08)
		canvas.rect(roundi(x) - 1, roundi(y - thick), 2, 2, SLATE[4])
		canvas.dot(roundi(x), roundi(y + thick * 0.45), Color("7fd8ff"))
	var mouth: Vector2 = Vector2(35.0, 18.0)
	var wide: float = 9.0 if open else 7.0
	_blob(canvas, mouth, Vector2(wide, wide + 1.0), SLATE, 0.15)
	canvas.disc(mouth + Vector2(1.0, 0.0), wide - 2.5, Color("8a3048"))
	canvas.disc(mouth + Vector2(1.0, 0.0), wide - 4.2, VOID)
	for tooth: int in 10:
		var way: Vector2 = Vector2.from_angle(float(tooth) * TAU / 10.0)
		var root: Vector2 = mouth + Vector2(1.0, 0.0) + way * (wide - 2.8)
		canvas.dot(roundi(root.x), roundi(root.y), TOOTH)
		var tip: Vector2 = root - way * 1.4
		canvas.dot(roundi(tip.x), roundi(tip.y), TOOTH)


## Black coal with fire in the cracks. Its throat glows when it is about to lick the cable.
static func _salamander(canvas: PixelCanvas, frame: int) -> void:
	var open: bool = frame == STRIKE
	var step: int = 2 if frame == 1 else 0
	for link: int in 9:
		var share: float = float(link) / 8.0
		var at: Vector2 = Vector2(2.0 + share * 12.0, 13.0 + sin(share * 3.4 + float(step)) * 4.0)
		_blob(canvas, at + Vector2(0.0, share * 4.0), Vector2(2.6, 1.2 + share * 3.2), COAL)
	for leg: int in 4:
		var x: int = [13, 17, 27, 31][leg] + (step if leg % 2 == 0 else -step)
		var tone: Color = COAL[1] if leg % 2 == 0 else COAL[3]
		canvas.rect(x, 22, 3, 6, tone)
		canvas.rect(x - 1, 27, 6, 2, COAL[4] if leg % 2 == 1 else COAL[2])
	_blob(canvas, Vector2(21.0, 19.0), Vector2(12.0, 6.5), COAL)
	_blob(canvas, Vector2(34.0, 17.0), Vector2(8.0, 6.0), COAL, 0.08)
	for spot: Vector2i in [
		Vector2i(12, 16), Vector2i(16, 14), Vector2i(20, 17), Vector2i(24, 14), Vector2i(28, 17)
	]:
		canvas.rect(spot.x, spot.y, 3, 2, FIRE[1])
		canvas.rect(spot.x, spot.y, 2, 1, FIRE[2])
		canvas.dot(spot.x + 3, spot.y + 1, FIRE[0])
	canvas.rect(29, 21, 9, 2, FIRE[1] if open else FIRE[0])
	if open:
		canvas.rect(36, 17, 7, 6, VOID)
		canvas.rect(37, 18, 5, 4, FIRE[1])
		canvas.rect(38, 19, 6, 2, FIRE[2])
	else:
		canvas.rect(35, 20, 7, 1, VOID)
	canvas.disc(Vector2(36.0, 13.5), 2.4, FIRE[2])
	canvas.rect(36, 12, 1, 4, VOID)


## Plates of magnetic iron on six legs, and two claws that hold whatever they close on.
static func _crab(canvas: PixelCanvas, frame: int) -> void:
	var open: bool = frame == STRIKE
	var step: int = 1 if frame == 1 else 0
	for leg: int in 6:
		var left: bool = leg < 3
		var base: int = (12 + leg * 3) if left else (24 + (leg - 3) * 3)
		var foot: int = base + ((-6 + leg) if left else (1 + (leg - 3) * 2))
		var up: int = step if leg % 2 == 0 else 1 - step
		canvas.beam(Vector2i(base, 21), Vector2i(foot, 25 - up), 2, IRON)
		canvas.rect(foot, 25 - up, 2, 5, IRON[1])
	_blob(canvas, Vector2(21.0, 17.0), Vector2(14.0, 8.5), IRON)
	# The plates of its back, each with a lit edge.
	for plate: int in 4:
		var x: int = 9 + plate * 6
		canvas.rect(x, 9 + absi(plate - 1), 1, 13, IRON[1])
		canvas.rect(x + 1, 10 + absi(plate - 1), 1, 6, IRON[4])
	canvas.rect(8, 20, 27, 1, IRON[0])
	for lamp: int in 3:
		canvas.rect(13 + lamp * 7, 17, 3, 2, Color("b79bff"))
		canvas.dot(13 + lamp * 7, 17, Color.WHITE)
	for eye: int in 2:
		canvas.rect(28 + eye * 5, 8, 1, 4, IRON[3])
		canvas.disc(Vector2(28.5 + float(eye) * 5.0, 7.0), 1.6, Color("e8dcff"))
		canvas.dot(29 + eye * 5, 7, VOID)
	var claw: Vector2i = Vector2i(38, 15 if open else 18)
	canvas.beam(Vector2i(32, 19), claw + Vector2i(-1, 2), 3, IRON)
	var gap: int = 4 if open else 1
	_blob(canvas, Vector2(claw.x + 3, claw.y - gap), Vector2(6.0, 3.0), IRON, 0.12)
	_blob(canvas, Vector2(claw.x + 3, claw.y + gap + 2), Vector2(5.0, 2.6), IRON, -0.05)
	for tooth: int in 3:
		canvas.dot(claw.x + 2 + tooth * 2, claw.y - gap + 3, TOOTH)
		canvas.dot(claw.x + 2 + tooth * 2, claw.y + gap, TOOTH)


## What the rock sends after a splinter: soft, white, with a mask of bone and too many arms.
static func _warden(canvas: PixelCanvas, frame: int) -> void:
	var open: bool = frame == STRIKE
	var phase: float = [0.0, 1.4, 0.5][frame]
	for arm: int in 9:
		var angle: float = 0.6 + float(arm) * 0.62
		var way: Vector2 = Vector2.from_angle(angle)
		var far: float = 15.0 + sin(float(arm) * 2.1 + phase) * 2.5
		for bit: int in 8:
			var share: float = float(bit) / 7.0
			var bend: Vector2 = way.orthogonal() * sin(share * 3.0 + phase + float(arm)) * 2.4
			var at: Vector2 = Vector2(20.0, 17.0) + way * far * share + bend
			canvas.disc(at, lerpf(3.0, 0.9, share), PALE[2] if arm % 2 == 0 else PALE[1])
		var tip: Vector2 = Vector2(20.0, 17.0) + way * far
		canvas.dot(roundi(tip.x), roundi(tip.y), PALE[4])
	_blob(canvas, Vector2(20.0, 17.0), Vector2(11.0, 10.0), PALE, 0.12)
	canvas.disc(Vector2(15.0, 19.0), 3.4, Color("c4505e"))
	canvas.disc(Vector2(14.5, 18.5), 1.8, Color("ff9a90"))
	# The mask.
	_blob(canvas, Vector2(30.0, 16.0), Vector2(7.0, 8.0), PALE, 0.35)
	for eye: int in 2:
		canvas.rect(28 + eye * 5, 12, 3, 4, VOID)
		canvas.dot(29 + eye * 5, 13, Color("ff5a5a"))
	if open:
		canvas.rect(28, 19, 8, 6, VOID)
		for tooth: int in 4:
			canvas.rect(28 + tooth * 2, 19, 1, 2, TOOTH)
			canvas.rect(29 + tooth * 2, 23, 1, 2, TOOTH)
	else:
		canvas.rect(29, 20, 7, 1, VOID)
		for stitch: int in 3:
			canvas.rect(30 + stitch * 2, 19, 1, 3, PALE[0])
