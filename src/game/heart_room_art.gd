class_name HeartRoomArt
extends RefCounted
## The pictures of the chamber of the heart, painted once in the background when a miner comes
## to the Living Rock: the wall of flesh with ribs, vessels, broken cables and lost helmets, and
## the heart at the size it has in here.

const SIZE: Vector2i = Vector2i(252, 168)
## The middle of the heart in the picture, and how much larger it is than on the cable.
const HEART: Vector2 = Vector2(126, 114)
const HEART_SCALE: float = 3.0
const BONE: PackedColorArray = [
	Color("2c1a26"), Color("5a3c42"), Color("937064"), Color("cfae8e"), Color("f0dcb8")
]
const RIBS: int = 4
## How clear the thing that stands in the chamber is, 1 as clear as the heart.
const BEHIND: float = 0.72
## Ends of the cables that broke down here: x, length, and the color of the cable type.
const ENDS: Array[Vector3i] = [
	Vector3i(47, 46, 0), Vector3i(76, 70, 2), Vector3i(178, 58, 3), Vector3i(209, 38, 1)
]
const CORDS: PackedColorArray = [Color("7fae98"), Color("a89878"), Color("9aa0a8"), Color("b0824e")]
## Helmets on the floor, and the lamps of them that still burn.
const HELMETS: Array[Vector2i] = [
	Vector2i(38, 163), Vector2i(66, 165), Vector2i(186, 165), Vector2i(204, 162), Vector2i(219, 134)
]
const LAMPS: Array[Vector2] = [Vector2(70, 161), Vector2(208, 158)]

## From the walls to the heart, in pixels of the picture.
static var vessels: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(18, 28), Vector2(42, 44), Vector2(74, 62), Vector2(104, 84)]),
	PackedVector2Array([Vector2(66, 0), Vector2(74, 26), Vector2(94, 44), Vector2(108, 72)]),
	PackedVector2Array([Vector2(118, 0), Vector2(112, 22), Vector2(122, 40), Vector2(119, 66)]),
	PackedVector2Array([Vector2(168, 0), Vector2(158, 24), Vector2(148, 46), Vector2(140, 72)]),
	PackedVector2Array([Vector2(238, 34), Vector2(206, 46), Vector2(178, 70), Vector2(150, 86)]),
	PackedVector2Array([Vector2(0, 88), Vector2(30, 96), Vector2(62, 92), Vector2(94, 106)]),
	PackedVector2Array([Vector2(252, 96), Vector2(222, 90), Vector2(190, 104), Vector2(158, 108)]),
	PackedVector2Array([Vector2(24, 144), Vector2(52, 132), Vector2(76, 142), Vector2(104, 134)]),
	PackedVector2Array([Vector2(232, 146), Vector2(200, 132), Vector2(176, 142), Vector2(150, 132)])
]

static var _room: ImageTexture
static var _hearts: Array[ImageTexture] = []
static var _painted: Array[Image] = []
static var _task: int = -1
## The heart of HeartTable in this chamber.
static var _which: int = 0
## The nature of the mine: the chamber is made of it, whatever heart lies there.
static var _nature: int = 0


static func prepare(heart: int = 0, nature: int = 0) -> void:
	if heart != _which or nature != _nature:
		finish()
		_painted.clear()
		_hearts.clear()
		_room = null
		_which = heart
		_nature = nature
	if _task < 0 and _painted.is_empty() and _room == null:
		_task = WorkerThreadPool.add_task(_paint_all)


static func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## False while the pictures are still painted: the room stays dark that long.
static func is_ready() -> bool:
	if _room != null or not _painted.is_empty():
		return true
	return _task >= 0 and WorkerThreadPool.is_task_completed(_task)


static func room() -> ImageTexture:
	_take()
	return _room


static func heart(beat: float) -> ImageTexture:
	_take()
	var last: int = HeartArt.BEATS - 1
	return _hearts[clampi(roundi(beat * float(last)), 0, last)]


static func _take() -> void:
	if _room != null:
		return
	prepare(_which, _nature)
	finish()
	_room = ImageTexture.create_from_image(_painted[0])
	for step: int in HeartArt.BEATS:
		_hearts.append(ImageTexture.create_from_image(_painted[step + 1]))
	_painted.clear()


## A place on a vessel, 0 at the wall .. 1 at the heart.
static func along(line: PackedVector2Array, share: float) -> Vector2:
	var place: float = clampf(share, 0.0, 1.0) * float(line.size() - 1)
	var part: int = mini(int(place), line.size() - 2)
	return line[part].cubic_interpolate(
		line[part + 1],
		line[maxi(part - 1, 0)],
		line[mini(part + 2, line.size() - 1)],
		place - float(part)
	)


static func _paint_all() -> void:
	var painted: Array[Image] = [paint_room(_nature)]
	for step: int in HeartArt.BEATS:
		painted.append(HeartArt.paint(HEART_SCALE, float(step) / float(HeartArt.BEATS - 1), _which))
	_painted = painted


## The vessels the chamber of this nature has.
static func vessels_of(nature: int) -> Array[PackedVector2Array]:
	var tied: Array[PackedVector2Array] = []
	for number: int in ChamberLook.TIED[nature]:
		tied.append(vessels[number])
	return tied


static func paint_room(nature: int) -> Image:
	var wall: PackedColorArray = ChamberLook.ramp(ChamberLook.WALLS[nature])
	var vein: PackedColorArray = ChamberLook.ramp(ChamberLook.VESSELS[nature])
	var canvas: PixelCanvas = PixelCanvas.new(SIZE.x, SIZE.y, 41)
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var off: Vector2 = (Vector2(x, y) - HEART) / Vector2(150.0, 120.0)
			var fold: float = sin(float(y) * 0.26 + sin(float(x) * 0.07) * 2.6 + float(x) * 0.05)
			var tone: float = 0.72 - off.length() * 0.62 + fold * 0.075
			canvas.dot(x, y, PixelCanvas.blend(wall, tone, x, y))
	if nature == NatureTable.PLAIN:
		_ribs(canvas)
	_stand_behind(canvas, nature)
	for vessel: PackedVector2Array in vessels_of(nature):
		_tube(canvas, vessel, Vector2(3.0, 6.4), vein, 1.0)
		_branches(canvas, vessel, vein)
	for end: Vector3i in ENDS:
		_cord(canvas, end)
	_floor(canvas, wall)
	for helmet: int in HELMETS.size():
		_helmet(canvas, HELMETS[helmet], helmet)
	return canvas.image


## The great thing of this chamber, paler than what is in front of it.
static func _stand_behind(canvas: PixelCanvas, nature: int) -> void:
	var before: Image = canvas.image.duplicate()
	HeartLandmarkArt.paint(canvas, nature)
	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var bare: Color = before.get_pixel(x, y)
			canvas.image.set_pixel(x, y, bare.lerp(canvas.image.get_pixel(x, y), BEHIND))


## Pairs of ribs from the spine over the heart down to the floor.
static func _ribs(canvas: PixelCanvas) -> void:
	for rib: int in RIBS:
		for side: float in [-1.0, 1.0]:
			var wide: float = 44.0 + float(rib) * 24.0
			var line: PackedVector2Array = PackedVector2Array(
				[
					Vector2(126.0 + side * 5.0, 6.0 + float(rib) * 2.0),
					Vector2(126.0 + side * wide * 0.66, 12.0 + float(rib) * 3.0),
					Vector2(126.0 + side * wide, 58.0 + float(rib) * 6.0),
					Vector2(126.0 + side * wide * 0.94, 118.0),
					Vector2(126.0 + side * wide * 0.68, 164.0)
				]
			)
			_tube(canvas, line, Vector2(4.4, 2.2), BONE, 0.78 - 0.1 * float(rib))
	for bone: int in 9:
		var x: int = 126 - 45 + bone * 11
		canvas.disc(Vector2(x, 4), 5.0, BONE[1])
		canvas.disc(Vector2(x - 1, 3), 3.4, BONE[2])
		canvas.rect(x - 3, 1, 3, 1, BONE[3])


## A round tube lit from the upper left. wide: its radius at the first and at the last point.
static func _tube(
	canvas: PixelCanvas,
	line: PackedVector2Array,
	wide: Vector2,
	ramp: PackedColorArray,
	light: float
) -> void:
	var steps: int = line.size() * 34
	var before: Vector2 = along(line, 0.0)
	for step: int in range(1, steps + 1):
		var share: float = float(step) / float(steps)
		var center: Vector2 = along(line, share)
		var way: Vector2 = (center - before).normalized()
		before = center
		if way.is_zero_approx():
			continue
		var across: Vector2 = way.orthogonal()
		var radius: float = lerpf(wide.x, wide.y, share)
		for spot: int in range(-ceili(radius) - 1, ceili(radius) + 2):
			var at: Vector2i = Vector2i((center + across * float(spot)).round())
			if absf(spot) > radius:
				canvas.dot(at.x, at.y, PixelCanvas.OUTLINE)
				continue
			var facing: Vector2 = across * float(spot) / radius
			var tone: float = (0.5 + facing.dot(Vector2(-0.34, -0.42))) * light
			canvas.dot(at.x, at.y, PixelCanvas.blend(ramp, tone, at.x, at.y))


## Thin vessels that leave a thick one for the wall.
static func _branches(
	canvas: PixelCanvas, vessel: PackedVector2Array, vein: PackedColorArray
) -> void:
	for branch: int in 3:
		var from: Vector2 = along(vessel, 0.2 + 0.2 * float(branch))
		var side: float = 1.0 if branch % 2 == 0 else -1.0
		var way: Vector2 = (along(vessel, 0.0) - HEART).normalized().rotated(side * 0.9)
		var line: PackedVector2Array = PackedVector2Array(
			[from + way * 30.0, from + way * 17.0 + way.orthogonal() * 5.0 * side, from]
		)
		_tube(canvas, line, Vector2(0.6, 1.8), vein, 0.8)


## A cable that broke: it hangs from the ceiling and its strands stand apart at the end.
static func _cord(canvas: PixelCanvas, end: Vector3i) -> void:
	var cord: Color = CORDS[end.z].darkened(0.25)
	for y: int in end.y:
		var x: int = end.x + roundi(sin(float(y) * 0.05 + float(end.x)) * 2.0)
		canvas.rect(x - 1, y, 4, 1, PixelCanvas.OUTLINE)
		canvas.rect(x, y, 2, 1, cord if y % 4 < 3 else cord.darkened(0.4))
		canvas.dot(x, y, cord.lightened(0.25))
	for strand: int in 3:
		for step: int in 5:
			var x: int = end.x + roundi((float(strand) - 1.0) * float(step) * 0.8)
			canvas.dot(x, end.y + step, cord.lightened(0.1))


## Ichor stands in the folds of the floor.
static func _floor(canvas: PixelCanvas, wall: PackedColorArray) -> void:
	for x: int in SIZE.x:
		var high: int = 3 + roundi(sin(float(x) * 0.11) * 1.4 + sin(float(x) * 0.031) * 1.6)
		for y: int in high:
			canvas.dot(x, SIZE.y - 1 - y, wall[1] if y < high - 1 else wall[4])
		if (x / 9) % 3 == 0:
			canvas.dot(x, SIZE.y - high, Color("ffb06a"))


static func _helmet(canvas: PixelCanvas, at: Vector2i, number: int) -> void:
	var shell: Color = [Color("c79a3c"), Color("8a8f94"), Color("a8543c")][number % 3]
	canvas.rect(at.x - 6, at.y - 1, 14, 3, PixelCanvas.OUTLINE)
	canvas.rect(at.x - 5, at.y - 7, 11, 7, PixelCanvas.OUTLINE)
	canvas.rect(at.x - 4, at.y - 6, 9, 6, shell.darkened(0.2))
	canvas.rect(at.x - 3, at.y - 6, 5, 2, shell.lightened(0.25))
	canvas.rect(at.x - 5, at.y, 12, 1, shell.darkened(0.35))
	canvas.rect(at.x + 2, at.y - 5, 4, 4, PixelCanvas.OUTLINE)
	canvas.rect(at.x + 3, at.y - 4, 2, 2, Color("ffe6a8") if number in [1, 3] else Color("4a4650"))
