class_name GroundArt
extends RefCounted
## What stands in the grottos and old workings of the first two layers and in the rooms made for
## the runner and the tuning fork: one picture for a whole room like TaleArt, which keeps them.
## And the small finds of CurioTable. Painted in code; what moves or shines is TaleView's.

const TILE: int = TaleArt.TILE
const WOOD: PackedColorArray = SurfaceArt.WOOD
const OLD: PackedColorArray = SurfaceArt.WOOD_OLD
const IRON: PackedColorArray = SurfaceArt.IRON
const STONE: PackedColorArray = SurfaceArt.STONE
const BRASS: PackedColorArray = YardArt.BRASS
const LEAF: PackedColorArray = [Color("1d4a2c"), Color("3f8a3f"), Color("9fdc62")]
const CAP: PackedColorArray = [Color("1d5a68"), Color("3fb0ac"), Color("c4fff0")]
const GEM: PackedColorArray = [Color("3d2a7a"), Color("7f6be8"), Color("c9d4ff")]
const BONE: PackedColorArray = [Color("6d6a78"), Color("b9b3b0"), Color("efe8d6")]
const FLESH: PackedColorArray = [Color("5c2430"), Color("a85060"), Color("f0a498")]
const CURIO_SIDE: int = 14
const STONE_MARK: Color = Color("cfc4b0")
const ACROSS: PackedColorArray = [Color("cfc4b0"), Color("cfc4b0"), Color("cfc4b0")]
const CORD: PackedColorArray = [Color("8a6a3c"), Color("d8b070")]

static var _curios: Array[ImageTexture] = []
static var _pack: ImageTexture
static var _irons: ImageTexture


static func furnish(canvas: PixelCanvas, kind: int) -> void:
	match kind:
		RoomTable.SPRING:
			_spring(canvas)
		RoomTable.HEADING:
			_heading(canvas)
		RoomTable.GEODE:
			_geode(canvas)
		RoomTable.MUSHROOMS:
			_mushrooms(canvas)
		RoomTable.WELL:
			_well(canvas)
		RoomTable.HULL:
			_hull(canvas)
		RoomTable.GLOWWORMS:
			_glowworms(canvas)
		RoomTable.WHALE:
			_whale(canvas)
		RoomTable.BUNKER:
			_bunker(canvas)
		RoomTable.DRUM:
			_drum(canvas)
		RoomTable.HOIST:
			_hoist(canvas)
		RoomTable.BELFRY:
			_belfry(canvas)
		RoomTable.LAST_LAMP:
			_last_lamp(canvas)
		RoomTable.OLD_LINE:
			_old_line(canvas)


## A frond that bends over, leaves on both sides.
static func _frond(canvas: PixelCanvas, foot: Vector2, way: float, tall: int) -> void:
	for step: int in tall:
		var share: float = float(step) / float(tall)
		var x: int = roundi(foot.x + way * float(step) * (0.4 + share * 0.8))
		var y: int = roundi(foot.y - float(step) + share * share * float(tall) * 0.45)
		canvas.dot(x, y, LEAF[1])
		canvas.dot(x + 1, y, LEAF[0])
		if step % 3 == 2:
			for reach: int in range(1, 5 - int(share * 3.0)):
				canvas.dot(x - reach, y + reach / 2, LEAF[1] if reach < 3 else LEAF[2])
				canvas.dot(x + reach + 1, y + reach / 2, LEAF[0] if reach < 3 else LEAF[1])


static func _vine(canvas: PixelCanvas, x: int, top: int, tall: int) -> void:
	for step: int in tall:
		var at: int = x + roundi(sin(float(step) * 0.21 + float(x)) * 2.2)
		canvas.rect(at, top + step, 2, 1, LEAF[0])
		if step % 5 == 3:
			var side: int = 2 if (step / 5) % 2 == 0 else -3
			canvas.rect(at + side, top + step - 1, 3, 2, LEAF[1])
			canvas.dot(at + side + 1, top + step - 1, LEAF[2])


static func _spring(canvas: PixelCanvas) -> void:
	var bank: int = TILE * 2 - 1
	for frond: int in 5:
		_frond(canvas, Vector2(6.0 + float(frond) * 4.0, bank), -0.3 + 0.3 * float(frond), 26)
		_frond(canvas, Vector2(172.0 + float(frond) * 4.0, bank), -0.9 + 0.3 * float(frond), 24)
	for vine: int in 6:
		_vine(canvas, 60 + vine * 14, 0, 14 + (vine * 11) % 25)
	for stone: int in 5:
		canvas.disc(Vector2(28.0 + float(stone) * 35.0, bank + 1.0), 4.0, STONE[1])
		canvas.rect(26 + stone * 35, bank - 3, 5, 1, STONE[2])
	for pad: int in 3:
		var x: int = 58 + pad * 34
		canvas.rect(x, bank + 5, 12, 2, LEAF[1])
		canvas.rect(x + 1, bank + 4, 9, 1, LEAF[2])
		if pad == 1:
			canvas.disc(Vector2(x + 6, bank + 1), 3.0, Color("ffd0e0"))
			canvas.dot(x + 6, bank, Color("fff6c0"))


## Props, rails on sleepers, a lantern and the tools somebody left.
static func _heading(canvas: PixelCanvas) -> void:
	var ground: int = TILE * 3 - 1
	for prop: int in 4:
		var x: int = 14 + prop * 71
		canvas.post(x, TILE, 6, ground - TILE, OLD)
		canvas.beam(Vector2i(x + 6, TILE + 12), Vector2i(x + 16, TILE), 3, OLD)
		canvas.beam(Vector2i(x - 1, TILE + 12), Vector2i(x - 11, TILE), 3, OLD)
	for sleeper: int in 21:
		canvas.rect(2 + sleeper * 12, ground - 2, 7, 3, OLD[1])
	canvas.rect(0, ground - 4, TILE * 9, 2, IRON[1])
	canvas.rect(0, ground - 4, TILE * 9, 1, IRON[2])
	for row: int in 15:
		var inset: int = row / 4
		canvas.rect(168 + inset, ground - 22 + row, 34 - inset * 2, 1, IRON[2 - mini(row, 1)])
	for wheel: int in 2:
		canvas.disc(Vector2(176.0 + float(wheel) * 18.0, ground - 6.0), 3.4, IRON[0])
		canvas.disc(Vector2(176.0 + float(wheel) * 18.0, ground - 6.0), 1.4, IRON[2])
	canvas.rect(48, TILE, 1, 9, IRON[1])
	canvas.rect(44, TILE + 9, 9, 10, IRON[0])
	canvas.rect(46, TILE + 11, 5, 6, Color("ffd980"))
	canvas.beam(Vector2i(112, ground - 6), Vector2i(124, ground - 30), 2, WOOD)
	canvas.beam(Vector2i(114, ground - 27), Vector2i(132, ground - 33), 3, IRON)
	canvas.rect(133, TILE + 6, 22, 14, WOOD[1])
	canvas.rect(133, TILE + 6, 22, 1, WOOD[2])
	for line: int in 3:
		canvas.rect(136, TILE + 9 + line * 3, 15 - line * 4, 1, Color("f0dcb0"))


static func _crystal(
	canvas: PixelCanvas, foot: Vector2, way: Vector2, long: int, wide: float
) -> void:
	var side: Vector2 = way.orthogonal()
	for step: int in long:
		var share: float = float(step) / float(long)
		var half: float = wide * minf((1.0 - share) * 2.4, 1.0)
		for across: int in range(-int(half), int(half) + 1):
			var at: Vector2 = foot + way * float(step) + side * float(across)
			var tone: Color = GEM[1]
			if across == -int(half):
				tone = GEM[2]
			elif across > int(half * 0.3):
				tone = GEM[0]
			canvas.dot(roundi(at.x), roundi(at.y), tone)
			canvas.dot(roundi(at.x) + 1, roundi(at.y), tone)


## Crystals from all sides toward the middle.
static func _geode(canvas: PixelCanvas) -> void:
	var middle: Vector2 = Vector2(84.0, 70.0)
	for spike: int in 22:
		var turn: float = float(spike) / 22.0 * TAU
		var way: Vector2 = Vector2.from_angle(turn)
		var rim: Vector2 = middle + Vector2(way.x * 58.0, way.y * 42.0)
		var lean: Vector2 = (-way).rotated(0.25 * sin(float(spike) * 2.7))
		_crystal(canvas, rim, lean, 15 + (spike * 7) % 15, 2.0 + float(spike % 3))


static func _mushroom(canvas: PixelCanvas, foot: Vector2i, tall: int, wide: int) -> void:
	for step: int in tall:
		var sway: int = roundi(sin(float(step) * 0.1 + float(foot.x)) * 2.0)
		var thick: int = 4 + (3 if step < 4 else 0)
		canvas.rect(foot.x + sway - thick / 2, foot.y - step, thick, 1, Color("a9ccc0"))
		canvas.rect(foot.x + sway - thick / 2, foot.y - step, 1, 1, Color("e4fff2"))
		canvas.rect(foot.x + sway + thick / 2 - 1, foot.y - step, 1, 1, Color("5c8c88"))
	var top: Vector2i = Vector2i(
		foot.x + roundi(sin(float(tall) * 0.1 + float(foot.x)) * 2.0), foot.y - tall
	)
	var high: int = wide * 3 / 5
	for row: int in high:
		var half: int = roundi(float(wide) * sqrt(1.0 - pow(float(row) / float(high), 2.0)))
		canvas.rect(top.x - half, top.y - row, half * 2, 1, CAP[1])
		canvas.rect(top.x - half, top.y - row, maxi(half / 3, 1), 1, CAP[2].lerp(CAP[1], 0.4))
		canvas.rect(top.x + half / 2, top.y - row, half - half / 2, 1, CAP[0])
	canvas.rect(top.x - wide + 1, top.y + 1, wide * 2 - 2, 2, CAP[0])
	for spot: int in 5:
		var at: Vector2 = Vector2(
			top.x - wide / 2 + spot * wide / 4, top.y - 3 - (spot * 5) % maxi(high - 3, 1)
		)
		canvas.disc(at, 1.6, CAP[2])


## They grow on a fallen trunk, so they still stand on something when the floor is dug away.
static func _mushrooms(canvas: PixelCanvas) -> void:
	var ground: int = TILE * 3 - 5
	for x: int in range(3, 219):
		var top: int = ground + 1 + (1 if x < 8 or x > 212 else 0)
		canvas.rect(x, top, 1, 5, Color("5a3d2c") if x / 7 % 3 else Color("6b4a33"))
		canvas.dot(x, top, Color("5fa06a") if (x * 7) % 11 < 7 else Color("8a6242"))
		canvas.dot(x, ground + 4, Color("2e2023"))
	_mushroom(canvas, Vector2i(58, ground), 40, 22)
	_mushroom(canvas, Vector2i(120, ground), 52, 27)
	_mushroom(canvas, Vector2i(164, ground), 27, 15)
	_mushroom(canvas, Vector2i(26, ground), 20, 11)
	for small: int in 7:
		_mushroom(canvas, Vector2i(12 + small * 32, ground), 6 + small % 3 * 2, 5)


## A shaft walled with stones, a bucket on its rope and iron rungs.
static func _well(canvas: PixelCanvas) -> void:
	for row: int in 22:
		for side: int in 2:
			var x: int = TILE if side == 0 else TILE * 4 - 9
			var tone: Color = STONE[1].lerp(STONE[0], float((row * 7 + side * 3) % 5) * 0.16)
			canvas.rect(x, 1 + row * 5, 9, 4, tone)
			canvas.rect(x, 1 + row * 5, 9, 1, STONE[2])
			if (row + side) % 2 == 0:
				canvas.rect(x + 4, 1 + row * 5, 1, 4, STONE[0])
	for rung: int in 9:
		canvas.rect(TILE + 11, 6 + rung * 11, 10, 2, IRON[1])
		canvas.rect(TILE + 11, 6 + rung * 11, 10, 1, IRON[2])
	canvas.rect(78, 0, 1, 62, Color("c8a870"))
	canvas.post(71, 64, 15, 13, WOOD)
	canvas.rect(70, 66, 17, 2, IRON[2])
	canvas.rect(70, 73, 17, 2, IRON[1])
	canvas.beam(Vector2i(72, 64), Vector2i(78, 58), 1, IRON)
	canvas.beam(Vector2i(85, 64), Vector2i(79, 58), 1, IRON)


## The inside of a boat: ribs, the stump of a mast with a lamp and a coil of rope.
static func _hull(canvas: PixelCanvas) -> void:
	var keel: int = TILE * 3 - 1
	for rib: int in 7:
		var x: int = 44 + rib * 27
		canvas.post(x, 14 + absi(rib - 3) * 4, 4, keel - 14 - absi(rib - 3) * 4, OLD)
	canvas.board(34, 26, 184, 3, OLD)
	canvas.board(40, 50, 172, 3, OLD)
	canvas.post(124, 0, 8, keel, WOOD)
	canvas.rect(122, 20, 12, 3, IRON[1])
	canvas.beam(Vector2i(132, 8), Vector2i(150, 2), 2, WOOD)
	canvas.rect(148, 5, 1, 6, IRON[1])
	canvas.rect(145, 11, 8, 9, IRON[0])
	canvas.rect(147, 13, 4, 5, Color("ffd980"))
	for coil: int in 3:
		canvas.rect(76, keel - 4 - coil * 3, 18, 2, Color("c8a870"))
		canvas.rect(76, keel - 3 - coil * 3, 18, 1, Color("7a6038"))
	canvas.disc(Vector2(178.0, 38.0), 7.0, BRASS[1])
	canvas.disc(Vector2(178.0, 38.0), 4.6, Color("20405c"))
	canvas.rect(175, 35, 3, 1, Color("8fd0f0"))


## Threads of silk from the ceiling. Their lights are drawn by TaleView.
static func _glowworms(canvas: PixelCanvas) -> void:
	for thread: Vector3i in worm_threads():
		for step: int in range(thread.y, thread.z):
			canvas.dot(thread.x, step, Color("4a8088") if step % 6 else Color("8dfff0"))
	for lump: int in 6:
		var x: int = 70 + lump * 22
		for row: int in 5 + (lump * 5) % 9:
			canvas.rect(x + row / 3, row, maxi(9 - row, 2), 1, Color("2c5a68"))
			canvas.rect(x + row / 3, row, 2, 1, Color("5c98a4"))


## Column, first and last row of every thread, in art pixels.
static func worm_threads() -> Array[Vector3i]:
	var threads: Array[Vector3i] = []
	for thread: int in 30:
		var x: int = 6 + thread * 8 + (thread * 5) % 4
		var top: int = 0 if x > TILE * 2 and x < TILE * 7 else TILE
		threads.append(Vector3i(x, top, top + 9 + (thread * 17) % 33))
	return threads


## A whale of an old sea lies in the wall.
static func _whale(canvas: PixelCanvas) -> void:
	for x: int in range(76, 262):
		var share: float = float(x - 76) / 186.0
		var y: int = roundi(52.0 + sin(share * PI * 1.1) * -14.0 + share * 22.0)
		var tall: int = 7 - int(share * 4.0)
		canvas.rect(x, y, 1, tall, BONE[1])
		canvas.dot(x, y, BONE[2])
		if x % 9 == 0:
			canvas.rect(x, y - 3, 3, tall + 5, BONE[1])
			canvas.rect(x, y - 3, 1, tall + 5, BONE[2])
	for rib: int in 9:
		var from: Vector2 = Vector2(84.0 + float(rib) * 12.0, 46.0 + absf(float(rib) - 4.0) * 1.2)
		var long: int = 50 - absi(rib - 3) * 5
		for step: int in long:
			var share: float = float(step) / float(long)
			var at: Vector2 = from + Vector2(sin(share * PI) * 9.0, float(step))
			canvas.rect(roundi(at.x), roundi(at.y), 3, 1, BONE[1])
			canvas.dot(roundi(at.x), roundi(at.y), BONE[2])
			canvas.dot(roundi(at.x) + 3, roundi(at.y), BONE[0])
	for row: int in 26:
		var wide: int = 62 - absi(row - 9) * 2
		canvas.rect(76 - wide, 36 + row, wide, 1, BONE[1] if row > 1 else BONE[2])
	canvas.disc(Vector2(52.0, 46.0), 5.5, Color("1a1c28"))
	for jaw: int in 64:
		var y: int = 70 + roundi(sin(float(jaw) / 64.0 * PI) * 9.0)
		canvas.rect(10 + jaw, y, 1, 5, BONE[1])
		canvas.dot(10 + jaw, y, BONE[2])
		if jaw % 6 == 2:
			canvas.rect(10 + jaw, y - 5, 2, 5, BONE[2])
	for fluke: int in 20:
		canvas.rect(258 + fluke, 66 - fluke, 2, 4, BONE[1])
		canvas.rect(258 + fluke, 70 + fluke, 2, 4, BONE[1])


## Shelves, and the sign of the runner painted on the wall: a bag with an arrow over it.
static func _bunker(canvas: PixelCanvas) -> void:
	canvas.board(TILE, TILE + 24, TILE * 6, 3, OLD)
	for prop: int in 3:
		canvas.post(TILE + 8 + prop * 66, TILE, 4, TILE * 2 - 1, OLD)
	_runner_sign(canvas, Vector2i(TILE * 5 + 6, TILE + 4))


static func _runner_sign(canvas: PixelCanvas, at: Vector2i) -> void:
	canvas.rect(at.x, at.y, 18, 18, Color("e8d8a8"))
	canvas.rect(at.x + 1, at.y + 1, 16, 16, Color("7a3a2c"))
	canvas.rect(at.x + 8, at.y + 2, 2, 14, Color("e8d8a8"))
	canvas.rect(at.x + 5, at.y + 9, 8, 6, Color("f6e6b8"))
	for row: int in 3:
		canvas.rect(at.x + 8 - row, at.y + 3 + row, 2 + row * 2, 1, Color("f6e6b8"))


## The hollow behind a drumskin: strings across it that ring along.
static func _drum(canvas: PixelCanvas) -> void:
	for string: int in 7:
		var x: int = TILE + 14 + string * 18
		canvas.rect(x, TILE + 2, 1, TILE * 3 - 4, FLESH[1])
		canvas.rect(x, TILE + 2 + (string * 13) % 40, 2, 4, FLESH[2])


## A drum with a crank on the wall and the runner on its nail: the first of its kind.
static func _hoist(canvas: PixelCanvas) -> void:
	canvas.board(TILE + 4, TILE + 22, 78, 3, OLD)
	canvas.post(TILE + 12, TILE + 4, 5, TILE * 2 - 6, OLD)
	_runner_sign(canvas, Vector2i(TILE + 26, TILE + 2))
	canvas.disc(Vector2(150.0, 46.0), 11.0, OLD[0])
	canvas.disc(Vector2(150.0, 46.0), 8.0, WOOD[1])
	for ring: int in 3:
		canvas.rect(144, 40 + ring * 4, 13, 2, Color("d8c07a"))
	canvas.disc(Vector2(150.0, 46.0), 2.0, BRASS[2])
	canvas.beam(Vector2i(150, 46), Vector2i(163, 38), 2, IRON)
	canvas.rect(162, 34, 3, 7, WOOD[2])


## Bones that hang from the ceiling like bells, each of another length.
static func _belfry(canvas: PixelCanvas) -> void:
	for bell: int in 6:
		var x: int = 38 + bell * 22
		var tall: int = 10 + (bell * 9) % 21
		canvas.rect(x + 2, TILE, 1, 8, FLESH[1])
		canvas.rect(x, TILE + 8, 5, tall, BONE[1])
		canvas.rect(x, TILE + 8, 1, tall, BONE[2])
		canvas.rect(x + 4, TILE + 8, 1, tall, BONE[0])
		canvas.disc(Vector2(x + 2, TILE + 8 + tall), 3.4, BONE[1])


## The rock that came down, a snapped cable, and marks for the days he waited.
static func _last_lamp(canvas: PixelCanvas) -> void:
	for mark: int in 7:
		canvas.rect(TILE + 8 + mark * 5, TILE + 10, 1, 9, STONE_MARK)
	canvas.beam(Vector2i(TILE + 4, TILE + 13), Vector2i(TILE + 40, TILE + 18), 1, ACROSS)
	for knot: int in 12:
		canvas.rect(TILE * 4 + 8 - (knot % 3), TILE + knot * 2, 2, 2, CORD[knot % 2])
	canvas.rect(TILE * 4 + 5, TILE + 24, 1, 5, CORD[1])
	canvas.rect(TILE * 4 + 9, TILE + 24, 1, 4, CORD[0])


## Props over the bends of the old line, a rung ladder nobody trusts, and chalk marks for the
## bags that went up here once.
static func _old_line(canvas: PixelCanvas) -> void:
	canvas.board(TILE + 2, TILE * 2 + 2, TILE * 4 + 8, 4, OLD)
	canvas.post(TILE + 5, TILE * 2 + 4, 4, TILE - 6, OLD)
	canvas.post(TILE * 5 + 2, TILE * 3, 3, TILE * 2, OLD)
	for rung: int in 6:
		canvas.board(TILE * 5 + 5, TILE * 3 + 4 + rung * 9, 18, 2, OLD)
	canvas.board(TILE + 2, TILE * 5 + 2, TILE * 5, 3, OLD)
	for mark: int in 9:
		var tall: int = 9 if mark % 5 != 4 else 11
		canvas.rect(TILE * 2 + 8 + mark * 5, TILE * 5 + 9, 1, tall, STONE_MARK)
	canvas.disc(Vector2(TILE + 12, TILE * 6 + 14), 6.0, OLD[0])
	canvas.disc(Vector2(TILE + 12, TILE * 6 + 14), 3.6, CORD[0])


## Two irons and a coil of twine on the floor.
static func irons() -> ImageTexture:
	if _irons == null:
		var canvas: PixelCanvas = PixelCanvas.new(24, 16, 337)
		canvas.beam(Vector2i(2, 13), Vector2i(12, 2), 2, IRON)
		canvas.beam(Vector2i(6, 14), Vector2i(17, 5), 2, IRON)
		canvas.rect(10, 1, 5, 2, IRON[2])
		canvas.rect(15, 4, 5, 2, IRON[2])
		canvas.disc(Vector2(18.0, 11.0), 4.6, Color("b8a888"))
		canvas.disc(Vector2(18.0, 11.0), 3.2, Color("f2e8cf"))
		canvas.disc(Vector2(18.0, 11.0), 1.4, Color("5a4a34"))
		canvas.outline()
		_irons = canvas.texture()
	return _irons


## A pack that leans against its helmet, the lamp on it alight.
static func pack() -> ImageTexture:
	if _pack == null:
		var canvas: PixelCanvas = PixelCanvas.new(26, 18, 331)
		canvas.rect(2, 5, 13, 13, Color("6a4526"))
		canvas.rect(3, 4, 11, 3, Color("8a5e34"))
		canvas.rect(3, 8, 11, 1, Color("a87844"))
		canvas.rect(7, 7, 3, 5, Color("d8b070"))
		canvas.rect(4, 13, 9, 3, Color("54361e"))
		canvas.disc(Vector2(20.0, 14.0), 5.0, Color("c98a34"))
		canvas.rect(14, 15, 12, 3, Color("8a5a22"))
		canvas.rect(18, 9, 5, 5, Color("6d6a78"))
		canvas.rect(19, 10, 3, 3, Color("fff0b8"))
		_pack = canvas.texture()
	return _pack


static func curio(number: int) -> ImageTexture:
	if _curios.is_empty():
		for at: int in CurioTable.COUNT:
			var canvas: PixelCanvas = PixelCanvas.new(CURIO_SIDE, CURIO_SIDE, 300 + at)
			_paint_curio(canvas, at)
			canvas.outline()
			_curios.append(canvas.texture())
	return _curios[clampi(number, 0, CurioTable.COUNT - 1)]


static func _paint_curio(canvas: PixelCanvas, number: int) -> void:
	match CurioTable.IDS[number]:
		"horseshoe":
			_arc(canvas, 4.6, 0.75, IRON)
		"marble":
			_ball(canvas, 4.0, [Color("3a2a7a"), Color("6f9af0"), Color("ffffff")])
		"pipe":
			canvas.beam(Vector2i(2, 4), Vector2i(9, 9), 2, BONE)
			canvas.rect(8, 5, 4, 6, BONE[1])
			canvas.rect(8, 5, 4, 1, Color("4a2a20"))
		"jug":
			canvas.rect(4, 5, 6, 7, Color("b05a38"))
			canvas.rect(5, 2, 4, 3, Color("d88858"))
			canvas.rect(4, 5, 1, 7, Color("f0b080"))
			canvas.rect(10, 5, 2, 4, Color("8a4028"))
			canvas.rect(5, 8, 4, 1, Color("30405c"))
		"bottle":
			canvas.rect(4, 6, 6, 6, Color("2f8a6a"))
			canvas.rect(6, 1, 2, 5, Color("58b890"))
			canvas.rect(5, 7, 1, 4, Color("c4ffe0"))
			canvas.rect(6, 7, 3, 3, Color("f0dcb0"))
			canvas.rect(6, 1, 2, 1, Color("c8a060"))
		"shell":
			for row: int in 8:
				canvas.rect(6 - row / 2 - 1, 3 + row, row + 3, 1, SoilDecor.SHELL[1 + row % 2])
		"ammonite":
			_ball(canvas, 5.0, SoilDecor.CHALK)
			_arc(canvas, 2.6, 0.8, [Color("4a5068"), Color("4a5068"), Color("4a5068")])
		"tooth":
			for row: int in 10:
				canvas.rect(3 + row / 2, 2 + row, maxi(8 - row, 1), 1, BONE[2 - mini(row / 4, 2)])
			canvas.rect(2, 1, 10, 2, Color("8a6a58"))
		"fern":
			canvas.rect(2, 3, 10, 8, Color("3a4050"))
			for step: int in 7:
				canvas.dot(3 + step, 9 - step * 2 / 3, Color("f0c070"))
				canvas.dot(4 + step, 10 - step * 2 / 3 - (step % 2) * 3, Color("c89048"))
		"tag":
			_ball(canvas, 4.6, BRASS)
			canvas.dot(6, 3, PixelCanvas.OUTLINE)
			canvas.rect(5, 6, 1, 3, PixelCanvas.OUTLINE)
			canvas.rect(7, 6, 2, 3, PixelCanvas.OUTLINE)
		"amber":
			_ball(canvas, 5.0, [Color("a04a08"), Color("ffa82a"), Color("fff0a0")])
			canvas.rect(6, 6, 3, 1, Color("3a1a08"))
			canvas.dot(7, 5, Color("3a1a08"))
			canvas.dot(7, 7, Color("3a1a08"))
		"key":
			_arc(canvas, 2.4, 1.0, BRASS, Vector2(4.0, 5.0))
			canvas.rect(6, 5, 7, 2, BRASS[1])
			canvas.rect(9, 7, 1, 3, BRASS[1])
			canvas.rect(12, 7, 1, 3, BRASS[1])
		"trilobite":
			for row: int in 9:
				var half: int = 4 - absi(row - 3) / 2
				canvas.rect(
					7 - half, 2 + row, half * 2, 1, Color("8a7a6a") if row % 2 else Color("c0ae98")
				)
			canvas.rect(6, 2, 2, 9, Color("5c5048"))
		"lodestone":
			canvas.rect(3, 4, 8, 7, Color("3a3a4c"))
			canvas.rect(3, 4, 8, 1, Color("7a7c98"))
			for needle: int in 5:
				canvas.rect(3 + needle * 2, 1 + needle % 2, 1, 3, Color("c0c8d8"))
		"ring":
			_arc(canvas, 4.2, 1.0, [Color("1f7a54"), Color("4fd098"), Color("c8ffe0")])
			canvas.rect(5, 1, 4, 3, Color("e84a5a"))
			canvas.dot(6, 1, Color("ffd0c8"))
		"tear":
			for row: int in 11:
				var half: int = mini(row / 2 + 1, 4) if row < 9 else 2
				canvas.rect(7 - half, 2 + row, half * 2, 1, GEM[1])
				canvas.dot(7 - half, 2 + row, GEM[2])
				canvas.dot(6 + half, 2 + row, GEM[0])


static func _ball(canvas: PixelCanvas, radius: float, ramp: PackedColorArray) -> void:
	canvas.disc(Vector2(6.5, 6.5), radius, ramp[1])
	canvas.disc(Vector2(7.5, 8.0), radius * 0.6, ramp[1].lerp(ramp[0], 0.5))
	canvas.disc(Vector2(5.0, 5.0), radius * 0.3, ramp[2])


## A ring, or a part of one that is open at the bottom.
static func _arc(
	canvas: PixelCanvas,
	radius: float,
	share: float,
	ramp: PackedColorArray,
	middle: Vector2 = Vector2(6.5, 6.5)
) -> void:
	for step: int in 40:
		var turn: float = -PI * 0.5 + (float(step) / 40.0 - 0.5) * TAU * share
		for thick: int in 2:
			var at: Vector2 = middle + Vector2.from_angle(turn) * (radius - float(thick))
			canvas.dot(roundi(at.x), roundi(at.y), ramp[2 - thick])
