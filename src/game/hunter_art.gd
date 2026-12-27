class_name HunterArt
extends RefCounted
## The five creatures that hear the drill, painted once in code, see MineHunter. Each looks to
## the right and has five pictures: two of its walk, one with everything open that bites, and two
## at the cable: the mole leans back and hauls, the eel lies in coils, the salamander runs head
## down, the crab closes both claws round the bend and the warden holds a needle.

const SIZE: Vector2i = Vector2i(66, 52)
## The middle of the body, which stands on the middle of a tile.
const MIDDLE: Vector2 = Vector2(30.0, 25.0)
## They are drawn on a grid of 48 by 34 and painted this much larger: bigger than the miner.
const GROWN: float = 1.36
const WALKS: int = 2
const STRIKE: int = 2
## The first of the pictures at the cable, and how many there are.
const HOLD: int = 3
const HOLDS: int = 2
const FRAMES: int = 5
const COUNT: int = 5

## The light each of them carries, by layer.
const GLOW: PackedColorArray = [
	Color("ffb27a"), Color("7fd8ff"), Color("ff8a2e"), Color("b79bff"), Color("ffd6dc")
]
const PELT: PackedColorArray = [
	Color("3a2630"), Color("6a4444"), Color("9a6a56"), Color("c8966e"), Color("f0c894")
]
const PINK: PackedColorArray = [Color("8e3c48"), Color("d9737a"), Color("ffb3a8")]
const SLATE: PackedColorArray = [
	Color("1a2646"), Color("2c4c7a"), Color("3f7aa8"), Color("6cb4cc"), Color("c0f0f0")
]
const COAL: PackedColorArray = [
	Color("2a161c"), Color("54242a"), Color("86342e"), Color("b8502e"), Color("ec8440")
]
const FIRE: PackedColorArray = [Color("c23a16"), Color("ff7a1e"), Color("ffd45c")]
const IRON: PackedColorArray = [
	Color("28264a"), Color("48468a"), Color("6e70bc"), Color("a0a4e4"), Color("e2e6ff")
]
const PALE: PackedColorArray = [
	Color("7a4452"), Color("b87a80"), Color("e0b4ae"), Color("f6dfd2"), Color("fffaf0")
]
const TOOTH: Color = Color("fff3d6")
const VOID: Color = Color("180a12")

static var _kept: Dictionary[int, ImageTexture] = {}
static var _task: int = -1


## kind: 1 to 5, the layer it lives in.
static func picture(kind: int, frame: int) -> ImageTexture:
	prepare()
	finish()
	return _kept[clampi(kind, 1, COUNT) * FRAMES + clampi(frame, 0, FRAMES - 1)]


## Painted in the background before anybody meets one. Nothing waits for it but picture():
## the menu, which comes first, shows none of them.
static func prepare() -> void:
	if _task < 0 and _kept.is_empty():
		_task = WorkerThreadPool.add_task(_paint_all)


static func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _paint_all() -> void:
	var made: Dictionary[int, ImageTexture] = {}
	for kind: int in range(1, COUNT + 1):
		for frame: int in FRAMES:
			made[kind * FRAMES + frame] = _paint(kind, frame)
	_kept = made


## A canvas that takes the places of the small grid and paints them grown.
class Brush:
	extends PixelCanvas

	func spot(x: int, y: int, color: Color) -> void:
		dot(roundi(float(x) * GROWN), roundi(float(y) * GROWN), color)

	func block(x: int, y: int, width: int, height: int, color: Color) -> void:
		var from: Vector2i = Vector2i((Vector2(x, y) * GROWN).round())
		var to: Vector2i = Vector2i((Vector2(x + width, y + height) * GROWN).round())
		rect(from.x, from.y, maxi(to.x - from.x, 1), maxi(to.y - from.y, 1), color)

	func ball(center: Vector2, radius: float, color: Color) -> void:
		disc(center * GROWN, radius * GROWN, color)

	func bar(from: Vector2i, to: Vector2i, width: int, ramp: PackedColorArray) -> void:
		var a: Vector2i = Vector2i((Vector2(from) * GROWN).round())
		var b: Vector2i = Vector2i((Vector2(to) * GROWN).round())
		beam(a, b, roundi(float(width) * GROWN), ramp)

	func has(x: int, y: int) -> bool:
		return filled(roundi(float(x) * GROWN), roundi(float(y) * GROWN))


static func _paint(kind: int, frame: int) -> ImageTexture:
	var canvas: Brush = Brush.new(SIZE.x, SIZE.y, 40 + kind)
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
	canvas: Brush, center: Vector2, size: Vector2, ramp: PackedColorArray, lift: float = 0.0
) -> void:
	var middle: Vector2 = center * GROWN
	var half: Vector2 = size * GROWN
	for y: int in range(floori(middle.y - half.y), ceili(middle.y + half.y) + 1):
		for x: int in range(floori(middle.x - half.x), ceili(middle.x + half.x) + 1):
			var way: Vector2 = (Vector2(x, y) - middle) / half
			if way.length_squared() > 1.0:
				continue
			var light: float = 0.56 - way.y * 0.46 + way.x * 0.12 - way.length_squared() * 0.14
			canvas.dot(x, y, PixelCanvas.blend(ramp, light + lift, x, y))


## Fur: short strokes that run back along the body.
static func _fur(canvas: Brush, area: Rect2i, tone: Color, strokes: int) -> void:
	for stroke: int in strokes:
		var x: int = area.position.x + canvas.rng.randi_range(0, area.size.x - 1)
		var y: int = area.position.y + canvas.rng.randi_range(0, area.size.y - 1)
		if canvas.has(x, y) and canvas.has(x - 2, y):
			canvas.block(x - 2, y, 3, 1, tone)


## Velvet, a star of pink fingers for a nose and hands like shovels. It has no eyes, only two
## tufts where they should be, and a grin.
static func _mole(canvas: Brush, frame: int) -> void:
	var open: bool = frame == STRIKE
	var step: int = 2 if frame == 1 else 0
	var hauls: bool = frame >= HOLD
	canvas.bar(Vector2i(3, 20), Vector2i(9, 18), 2, PINK)
	_blob(canvas, Vector2(18.0, 17.0), Vector2(13.0, 11.0), PELT)
	_blob(canvas, Vector2(28.0, 19.0), Vector2(9.0, 8.0), PELT, 0.06)
	_fur(canvas, Rect2i(6, 8, 26, 16), PELT[1], 16)
	_fur(canvas, Rect2i(10, 7, 20, 7), PELT[4], 9)
	# The far hand, then the near one with its white claws.
	for hand: int in 2:
		var x: int = 24 + hand * 5 + (step if hand == 0 else -step)
		var y: int = 25 - (9 if open and hand == 1 else 0)
		if hauls:
			# Both hands round the cable, one over the other, in turns.
			x = 36 + (hand + frame) % 2 * 3
			y = 11 + hand * 13
			canvas.bar(Vector2i(26, 16 + hand * 5), Vector2i(x, y), 4, PELT)
		_blob(canvas, Vector2(x, y), Vector2(5.0, 4.0), PINK, -0.1 if hand == 0 else 0.2)
		for claw: int in 4:
			canvas.block(x + 1 + claw / 2, y - 3 + claw * 2, 4 - claw / 2, 1, TOOTH)
	canvas.block(10 + step, 27, 5, 2, PINK[1])
	var nose: Vector2 = Vector2(37.0, 19.0)
	if open:
		canvas.ball(Vector2(33.0, 23.0), 4.0, VOID)
		for tooth: int in 3:
			canvas.block(31 + tooth * 2, 20, 1, 2, TOOTH)
			canvas.block(31 + tooth * 2, 25, 1, 2, TOOTH)
	for finger: int in 9:
		var way: Vector2 = Vector2.from_angle(float(finger) * TAU / 9.0 + (0.2 if open else 0.0))
		var far: float = 6.0 if open else 4.6
		canvas.spot(roundi(nose.x + way.x * far), roundi(nose.y + way.y * far), PINK[2])
		canvas.spot(roundi(nose.x + way.x * 3.0), roundi(nose.y + way.y * 3.0), PINK[1])
		canvas.spot(roundi(nose.x + way.x * 4.0), roundi(nose.y + way.y * 4.0), PINK[1])
	canvas.ball(nose, 2.4, PINK[2])
	if not open:
		canvas.block(28, 24, 7, 1, VOID)
		canvas.block(29, 24, 1, 2, TOOTH)
		canvas.block(32, 24, 1, 2, TOOTH)
	for tuft: int in 2:
		canvas.block(27 + tuft * 5, 13 - tuft, 3, 1, PELT[0])
		canvas.block(28 + tuft * 5, 12 - tuft, 3, 1, PELT[4])
	canvas.spot(37, 18, PINK[2])


## A slab of slate that bends, with a round mouth full of teeth where a face should be.
static func _eel(canvas: Brush, frame: int) -> void:
	if frame >= HOLD:
		_eel_in_coils(canvas, frame - HOLD)
		return
	var open: bool = frame == STRIKE
	var phase: float = [0.0, 1.6, 0.8][frame]
	for link: int in 11:
		var share: float = float(link) / 10.0
		var x: float = 4.0 + share * 27.0
		var y: float = 18.0 + sin(share * 5.2 + phase) * 4.5 * (1.0 - share * 0.5)
		var thick: float = lerpf(2.4, 8.0, share)
		_blob(canvas, Vector2(x, y), Vector2(4.0, thick), SLATE, -0.1 if link % 2 == 0 else 0.08)
		canvas.block(roundi(x) - 1, roundi(y - thick), 2, 2, SLATE[4])
		canvas.spot(roundi(x), roundi(y + thick * 0.45), Color("7fd8ff"))
	# A sail along its back, and two feelers that feel for the cable.
	for ray: int in 7:
		var x: int = 9 + ray * 3
		canvas.block(x, 6 + absi(ray - 4), 1, 6, SLATE[4])
		canvas.block(x + 1, 8 + absi(ray - 4), 2, 5, Color("4fc8d8"))
	for feeler: int in 2:
		var lift: int = roundi(sin(phase + float(feeler)) * 2.0)
		canvas.bar(
			Vector2i(36, 11 if feeler == 0 else 25),
			Vector2i(44, (6 if feeler == 0 else 30) + lift),
			1,
			SLATE
		)
		canvas.ball(Vector2(44.0, float((6 if feeler == 0 else 30) + lift)), 1.3, Color("d8fbff"))
	var mouth: Vector2 = Vector2(35.0, 18.0)
	var wide: float = 9.0 if open else 7.0
	_blob(canvas, mouth, Vector2(wide, wide + 1.0), SLATE, 0.15)
	canvas.ball(mouth + Vector2(1.0, 0.0), wide - 2.5, Color("8a3048"))
	canvas.ball(mouth + Vector2(1.0, 0.0), wide - 4.2, VOID)
	for tooth: int in 10:
		var way: Vector2 = Vector2.from_angle(float(tooth) * TAU / 10.0)
		var root: Vector2 = mouth + Vector2(1.0, 0.0) + way * (wide - 2.8)
		canvas.spot(roundi(root.x), roundi(root.y), TOOTH)
		var tip: Vector2 = root - way * 1.4
		canvas.spot(roundi(tip.x), roundi(tip.y), TOOTH)


## Wound up on itself like the drum of a winch, its head on the coils.
static func _eel_in_coils(canvas: Brush, turn: int) -> void:
	var middle: Vector2 = Vector2(20.0, 19.0)
	for ring: int in 2:
		var radius: Vector2 = Vector2(15.0, 11.5) if ring == 0 else Vector2(8.0, 5.5)
		# The outer turn, a dark line, then the turn that lies in it.
		for link: int in 26:
			var angle: float = float(link) * TAU / 26.0 + float(turn) * 0.12
			var at: Vector2 = middle + Vector2(cos(angle), sin(angle)) * radius
			var thick: float = 3.6 if ring == 0 else 2.6
			_blob(canvas, at, Vector2(thick, thick), SLATE, 0.12 if link % 2 == 0 else -0.04)
		for link: int in 9:
			var angle: float = float(link) * TAU / 9.0 + float(turn) * 0.35
			var at: Vector2 = middle + Vector2(cos(angle), sin(angle)) * radius
			canvas.block(roundi(at.x) - 1, roundi(at.y) - 2, 2, 2, SLATE[4])
			canvas.spot(roundi(at.x), roundi(at.y) + 1, Color("7fd8ff"))
		if ring == 0:
			_blob(canvas, middle, Vector2(11.4, 8.4), [VOID, VOID, SLATE[0], SLATE[0]])
	_blob(canvas, middle, Vector2(4.4, 2.6), [VOID, VOID, SLATE[0], SLATE[0]])
	var head: Vector2 = Vector2(33.0, 12.0)
	_blob(canvas, head, Vector2(7.0, 7.0), SLATE, 0.18)
	canvas.ball(head + Vector2(2.0, 1.0), 3.6, VOID)
	for tooth: int in 7:
		var way: Vector2 = Vector2.from_angle(float(tooth) * TAU / 7.0)
		var root: Vector2 = head + Vector2(2.0, 1.0) + way * 3.4
		canvas.spot(roundi(root.x), roundi(root.y), TOOTH)
	for ray: int in 4:
		canvas.block(27 + ray * 3, 3 + absi(ray - 2), 1, 4, SLATE[4])
		canvas.block(28 + ray * 3, 4 + absi(ray - 2), 1, 3, Color("4fc8d8"))


## Black coal with fire in the cracks. Its throat glows when it is about to lick the cable.
static func _salamander(canvas: Brush, frame: int) -> void:
	var open: bool = frame == STRIKE
	var step: int = 2 if frame == 1 else 0
	for link: int in 9:
		var share: float = float(link) / 8.0
		var at: Vector2 = Vector2(2.0 + share * 12.0, 13.0 + sin(share * 3.4 + float(step)) * 4.0)
		_blob(canvas, at + Vector2(0.0, share * 4.0), Vector2(2.6, 1.2 + share * 3.2), COAL)
	for leg: int in 4:
		var x: int = [13, 17, 27, 31][leg] + (step if leg % 2 == 0 else -step)
		var tone: Color = COAL[1] if leg % 2 == 0 else COAL[3]
		canvas.block(x, 22, 3, 6, tone)
		canvas.block(x - 1, 27, 6, 2, COAL[4] if leg % 2 == 1 else COAL[2])
	_blob(canvas, Vector2(21.0, 19.0), Vector2(12.0, 6.5), COAL)
	_blob(canvas, Vector2(34.0, 17.0), Vector2(8.0, 6.0), COAL, 0.08)
	for spot: Vector2i in [
		Vector2i(12, 16), Vector2i(16, 14), Vector2i(20, 17), Vector2i(24, 14), Vector2i(28, 17)
	]:
		canvas.block(spot.x, spot.y, 3, 2, FIRE[1])
		canvas.block(spot.x, spot.y, 2, 1, FIRE[2])
		canvas.spot(spot.x + 3, spot.y + 1, FIRE[0])
	canvas.block(29, 21, 9, 2, FIRE[1] if open else FIRE[0])
	if open:
		canvas.block(36, 17, 7, 6, VOID)
		canvas.block(37, 18, 5, 4, FIRE[1])
		canvas.block(38, 19, 6, 2, FIRE[2])
	else:
		canvas.block(35, 20, 7, 1, VOID)
	# Flames along the neck, and an eye with a slit.
	for flame: int in 5:
		var tall: int = [3, 5, 6, 4, 3][flame] + (1 if (flame + frame) % 2 == 0 else 0)
		canvas.block(17 + flame * 3, 13 - tall, 2, tall, FIRE[1])
		canvas.block(17 + flame * 3, 14 - tall / 2, 2, tall / 2, FIRE[2])
	canvas.ball(Vector2(36.0, 13.5), 3.0, Color("fff2b0"))
	canvas.block(36, 11, 1, 5, VOID)
	canvas.block(33, 10, 6, 1, COAL[0])


## Plates of magnetic iron on six legs, and two claws that hold whatever they close on.
static func _crab(canvas: Brush, frame: int) -> void:
	var open: bool = frame == STRIKE
	var step: int = 1 if frame == 1 else 0
	var sits: bool = frame >= HOLD
	for leg: int in 6:
		var left: bool = leg < 3
		var base: int = (12 + leg * 3) if left else (24 + (leg - 3) * 3)
		var foot: int = base + ((-6 + leg) if left else (1 + (leg - 3) * 2))
		var up: int = step if leg % 2 == 0 else 1 - step
		canvas.bar(Vector2i(base, 21), Vector2i(foot, 25 - up), 2, IRON)
		canvas.block(foot, 25 - up, 2, 5, IRON[1])
	_blob(canvas, Vector2(21.0, 17.0), Vector2(14.0, 8.5), IRON)
	# The plates of its back, each with a lit edge.
	for plate: int in 4:
		var x: int = 9 + plate * 6
		canvas.block(x, 9 + absi(plate - 1), 1, 13, IRON[1])
		canvas.block(x + 1, 10 + absi(plate - 1), 1, 6, IRON[4])
	canvas.block(8, 20, 27, 1, IRON[0])
	for lamp: int in 3:
		canvas.block(13 + lamp * 7, 17, 3, 2, Color("b79bff"))
		canvas.spot(13 + lamp * 7, 17, Color.WHITE)
	for eye: int in 2:
		canvas.block(28 + eye * 5, 8, 1, 4, IRON[3])
		canvas.ball(Vector2(28.5 + float(eye) * 5.0, 6.0), 2.4, Color("fff8e0"))
		canvas.block(29 + eye * 5, 5, 1, 2, VOID)
	if sits:
		_closed_claws(canvas, frame - HOLD)
		return
	var claw: Vector2i = Vector2i(38, 15 if open else 18)
	canvas.bar(Vector2i(32, 19), claw + Vector2i(-1, 2), 3, IRON)
	var gap: int = 4 if open else 1
	_blob(canvas, Vector2(claw.x + 3, claw.y - gap), Vector2(6.0, 3.0), IRON, 0.12)
	_blob(canvas, Vector2(claw.x + 3, claw.y + gap + 2), Vector2(5.0, 2.6), IRON, -0.05)
	for tooth: int in 3:
		canvas.spot(claw.x + 2 + tooth * 2, claw.y - gap + 3, TOOTH)
		canvas.spot(claw.x + 2 + tooth * 2, claw.y + gap, TOOTH)


## Both claws under the body, shut round whatever bends there.
static func _closed_claws(canvas: Brush, turn: int) -> void:
	for side: int in 2:
		var x: int = 14 if side == 0 else 29
		var inward: int = 1 if side == 0 else -1
		canvas.bar(Vector2i(x - inward * 5, 20), Vector2i(x, 28 - turn), 4, IRON)
		_blob(canvas, Vector2(x + inward * 3, 29 - turn), Vector2(5.0, 3.6), IRON, 0.16)
		for tooth: int in 3:
			canvas.block(x + inward * (5 + tooth % 2), 27 - turn + tooth * 2, 2, 1, TOOTH)


## What the rock sends after a splinter: soft, white, with a mask of bone and too many arms.
static func _warden(canvas: Brush, frame: int) -> void:
	var open: bool = frame == STRIKE
	var phase: float = [0.0, 1.4, 0.5, 2.0, 2.5][frame]
	for arm: int in 9:
		var angle: float = 0.6 + float(arm) * 0.62
		var way: Vector2 = Vector2.from_angle(angle)
		var far: float = 15.0 + sin(float(arm) * 2.1 + phase) * 2.5
		for bit: int in 8:
			var share: float = float(bit) / 7.0
			var bend: Vector2 = way.orthogonal() * sin(share * 3.0 + phase + float(arm)) * 2.4
			var at: Vector2 = Vector2(20.0, 17.0) + way * far * share + bend
			canvas.ball(at, lerpf(3.0, 0.9, share), PALE[2] if arm % 2 == 0 else PALE[1])
		var tip: Vector2 = Vector2(20.0, 17.0) + way * far
		canvas.spot(roundi(tip.x), roundi(tip.y), PALE[4])
	_blob(canvas, Vector2(20.0, 17.0), Vector2(11.0, 10.0), PALE, 0.12)
	canvas.ball(Vector2(15.0, 19.0), 3.4, Color("c4505e"))
	canvas.ball(Vector2(14.5, 18.5), 1.8, Color("ff9a90"))
	# The mask.
	_blob(canvas, Vector2(30.0, 16.0), Vector2(7.0, 8.0), PALE, 0.35)
	for eye: int in 2:
		canvas.block(28 + eye * 5, 12, 3, 4, VOID)
		canvas.spot(29 + eye * 5, 13, Color("ff5a5a"))
	if open:
		canvas.block(28, 19, 8, 6, VOID)
		for tooth: int in 4:
			canvas.block(28 + tooth * 2, 19, 1, 2, TOOTH)
			canvas.block(29 + tooth * 2, 23, 1, 2, TOOTH)
	else:
		canvas.block(29, 20, 7, 1, VOID)
		for stitch: int in 3:
			canvas.block(30 + stitch * 2, 19, 1, 3, PALE[0])
	if frame >= HOLD:
		# A needle of bone as long as an arm, and the thread through its eye.
		var lift: int = (frame - HOLD) * 3
		canvas.bar(Vector2i(24, 22), Vector2i(37, 27 - lift), 3, PALE)
		canvas.bar(Vector2i(36, 28 - lift), Vector2i(46, 18 - lift), 1, IRON)
		canvas.block(45, 17 - lift, 2, 2, Color.WHITE)
		for loop: int in 9:
			canvas.spot(35 - loop * 2, 28 - lift + roundi(sin(float(loop) * 0.8) * 2.0), TOOTH)
