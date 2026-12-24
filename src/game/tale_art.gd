class_name TaleArt
extends RefCounted
## What stands in the rooms of the later trips: one picture for a whole room, painted once in
## code on the grid of the tiles. People, fire and everything that moves is drawn over it by
## TaleView.

const TILE: int = 28
const WOOD: PackedColorArray = SurfaceArt.WOOD
const OLD: PackedColorArray = SurfaceArt.WOOD_OLD
const IRON: PackedColorArray = SurfaceArt.IRON
const STONE: PackedColorArray = SurfaceArt.STONE
const BRASS: PackedColorArray = YardArt.BRASS
const PAPER: PackedColorArray = [Color("a08a5c"), Color("d8c490"), Color("f4e8c0")]
const CLOTH: PackedColorArray = [Color("7a2f34"), Color("b5523f"), Color("e08a5e")]
const LEAD: PackedColorArray = [Color("1e1c26"), Color("3a3846"), Color("66647a")]
const VOID: Color = Color("1a0f0a")
const STAR_SIDE: int = 19
const MACHINE: Vector2i = Vector2i(44, 46)

static var _rooms: Dictionary[int, ImageTexture] = {}
static var _star: Array[ImageTexture] = []
static var _machine: ImageTexture
static var _bird: Array[ImageTexture] = []
static var _tube: ImageTexture


## Painted before the first one is met.
static func prepare() -> void:
	for kind: int in range(RoomTable.SMITHY, RoomTable.COUNT):
		room(kind)
	star(0)
	machine()
	bird(0)
	tube()
	GroundArt.curio(0)


static func room(kind: int) -> ImageTexture:
	if not _rooms.has(kind):
		var size: Vector2i = RoomTable.size(kind) * TILE
		var canvas: PixelCanvas = PixelCanvas.new(size.x, size.y, 60 + kind)
		_furnish(canvas, kind)
		canvas.outline()
		_rooms[kind] = canvas.texture()
	return _rooms[kind]


static func _furnish(canvas: PixelCanvas, kind: int) -> void:
	match kind:
		RoomTable.SMITHY:
			_smithy(canvas)
		RoomTable.LAMPROOM:
			_lamp_room(canvas)
		RoomTable.CRATER:
			_crater(canvas)
		RoomTable.STUDY:
			_study(canvas)
		RoomTable.RAILS:
			_rails(canvas)
		RoomTable.SHED:
			_shed(canvas)
		RoomTable.GRAVE:
			_grave(canvas)
		RoomTable.CELLAR:
			_cellar(canvas)
		RoomTable.STOKEHOLE:
			_stokehole(canvas)
		RoomTable.FOUNDRY:
			_foundry(canvas)
		RoomTable.HERMITAGE:
			_hermitage(canvas)
		RoomTable.CLOCKWORK:
			_clockwork(canvas)
		RoomTable.ARBOR:
			_arbor(canvas)
		RoomTable.GALLERY:
			_gallery(canvas)
		RoomTable.TRAP, RoomTable.WHEEL:
			JobArt.furnish(canvas, kind)
		_:
			GroundArt.furnish(canvas, kind)


## An anvil on its block, a hood over the fire and tools on the wall.
static func _smithy(canvas: PixelCanvas) -> void:
	var ground: int = TILE * 3 - 1
	canvas.rect(100, ground - 14, 32, 14, STONE[1])
	canvas.rect(100, ground - 14, 32, 1, STONE[2])
	for brick: int in 8:
		canvas.rect(100 + (brick % 4) * 8 + (4 if brick > 3 else 0), ground - 7, 1, 6, STONE[0])
	canvas.rect(104, ground - 16, 24, 3, Color("ff8a2e"))
	canvas.rect(108, ground - 17, 14, 2, Color("ffd45c"))
	for row: int in 12:
		canvas.rect(102 + row, ground - 32 - row, 28 - row * 2, 1, IRON[1] if row > 1 else IRON[2])
	canvas.rect(112, ground - 55, 8, 13, IRON[0])
	canvas.post(76, ground - 9, 9, 9, WOOD)
	canvas.rect(71, ground - 14, 20, 4, IRON[1])
	canvas.rect(71, ground - 14, 20, 1, IRON[2])
	canvas.rect(68, ground - 14, 4, 2, IRON[1])
	canvas.rect(76, ground - 10, 9, 2, IRON[0])
	canvas.board(32, 36, 28, 2, OLD)
	for tool: int in 4:
		var x: int = 34 + tool * 7
		canvas.rect(x, 38, 1, 9 + (tool % 2) * 3, WOOD[2])
		canvas.rect(x - 1, 45 + (tool % 2) * 3, 4, 3, IRON[1 + tool % 2])


## A shelf of dead lamps and a hook for the cage.
static func _lamp_room(canvas: PixelCanvas) -> void:
	canvas.board(34, 40, 20, 2, OLD)
	canvas.board(88, 40, 22, 2, OLD)
	for lamp: int in 5:
		var x: int = [36, 45, 90, 98, 105][lamp]
		canvas.rect(x, 33, 5, 7, IRON[0])
		canvas.rect(x + 1, 34, 3, 4, Color("4a4038"))
		canvas.rect(x + 1, 31, 3, 2, IRON[1])
	canvas.rect(66, 28, 1, 12, IRON[1])
	canvas.post(36, TILE * 3 - 12, 12, 11, WOOD)
	canvas.rect(36, TILE * 3 - 12, 12, 2, WOOD[2])


## Glassy rays where it struck.
static func _crater(canvas: PixelCanvas) -> void:
	var middle: Vector2 = Vector2(70.0, TILE * 3 - 4)
	for ray: int in 9:
		var way: Vector2 = Vector2.from_angle(PI + float(ray) * PI / 8.0)
		var far: float = 22.0 + float((ray * 5) % 4) * 5.0
		for step: int in range(8, int(far)):
			var at: Vector2 = middle + way * float(step)
			canvas.dot(roundi(at.x), roundi(at.y), Color("5a6a8c") if step % 3 else Color("a8c8e8"))


## A table with a candle, rolled maps and one large one on the wall.
static func _study(canvas: PixelCanvas) -> void:
	var ground: int = TILE * 3 - 1
	canvas.rect(84, 40, 26, 20, PAPER[1])
	canvas.rect(84, 40, 26, 1, PAPER[2])
	canvas.rect(84, 59, 26, 1, PAPER[0])
	for line: int in 5:
		canvas.beam(
			Vector2i(87 + line * 4, 44 + (line * 7) % 9), Vector2i(91 + line * 4, 50), 1, CLOTH
		)
	canvas.rect(101, 52, 4, 4, CLOTH[1])
	canvas.board(80, ground - 15, 30, 3, WOOD)
	canvas.post(83, ground - 12, 3, 12, WOOD)
	canvas.post(104, ground - 12, 3, 12, WOOD)
	canvas.rect(86, ground - 18, 10, 3, PAPER[2])
	canvas.rect(103, ground - 21, 2, 6, Color("f0e6d0"))
	for roll: int in 3:
		canvas.rect(32 + roll * 5, ground - 13 + roll, 4, 13 - roll, PAPER[roll])


## Rails on sleepers, and the cart that never came up.
static func _rails(canvas: PixelCanvas) -> void:
	var ground: int = TILE * 3 - 1
	for sleeper: int in 23:
		canvas.rect(2 + sleeper * 12, ground - 2, 7, 3, OLD[1])
		canvas.rect(2 + sleeper * 12, ground - 2, 7, 1, OLD[2])
	canvas.rect(0, ground - 4, canvas.image.get_width(), 2, IRON[1])
	canvas.rect(0, ground - 4, canvas.image.get_width(), 1, IRON[2])
	for row: int in 17:
		var inset: int = row / 4
		canvas.rect(
			140 + inset, ground - 25 + row, 40 - inset * 2, 1, IRON[1] if row > 1 else IRON[2]
		)
	for rib: int in 4:
		canvas.rect(146 + rib * 9, ground - 23, 1, 14, IRON[0])
	for wheel: int in 2:
		canvas.disc(Vector2(149.0 + float(wheel) * 21.0, ground - 6.0), 3.6, IRON[0])
		canvas.disc(Vector2(149.0 + float(wheel) * 21.0, ground - 6.0), 1.6, IRON[2])
	for piece: int in 9:
		var at: Vector2 = Vector2(
			145.0 + float(piece) * 3.8, ground - 26.0 - float((piece * 3) % 4)
		)
		canvas.disc(at, 3.0, Color("3a6fd0") if piece % 3 else Color("8a7a90"))
		canvas.dot(roundi(at.x) - 1, roundi(at.y) - 1, Color("b8d8ff"))


## A roof beam with a chain hoist over the place where the machine stood.
static func _shed(canvas: PixelCanvas) -> void:
	canvas.board(28, 30, 112, 3, OLD)
	for link: int in 7:
		canvas.rect(124, 33 + link * 4, 2, 3, IRON[1 + link % 2])
	canvas.rect(122, 61, 6, 2, IRON[2])
	canvas.rect(34, TILE * 3 - 13, 16, 12, CLOTH[0])
	canvas.rect(34, TILE * 3 - 13, 16, 2, CLOTH[1])


## A cross of two pit props with a helmet on it, and stones.
static func _grave(canvas: PixelCanvas) -> void:
	var ground: int = TILE * 3 - 1
	for stone: int in 9:
		canvas.disc(
			Vector2(40.0 + float(stone) * 7.0, ground - 2.0 - float((stone * 3) % 3)),
			3.6,
			STONE[1 + stone % 2]
		)
	canvas.post(84, ground - 38, 5, 38, WOOD)
	canvas.board(74, ground - 30, 25, 4, WOOD)
	canvas.rect(80, ground - 43, 13, 5, Color("e8a62e"))
	canvas.rect(82, ground - 45, 9, 2, Color("ffd45c"))
	canvas.rect(78, ground - 38, 17, 2, Color("b5761e"))
	canvas.rect(92, ground - 42, 3, 3, Color("cfd8dc"))


## Barrels, sausages on a line and shelves with jars.
static func _cellar(canvas: PixelCanvas) -> void:
	canvas.rect(30, 33, 60, 1, OLD[2])
	for sausage: int in 6:
		var x: int = 33 + sausage * 9
		canvas.rect(x, 34, 4, 8 + sausage % 3, CLOTH[1])
		canvas.rect(x, 34, 1, 8 + sausage % 3, CLOTH[2])
	for barrel: int in 2:
		var left: int = 116 + barrel * 20
		var ground: int = TILE * 4 - 1
		canvas.rect(left, ground - 20, 17, 20, WOOD[1])
		canvas.rect(left - 1, ground - 15, 19, 10, WOOD[1])
		canvas.rect(left + 2, ground - 19, 2, 18, WOOD[2])
		for hoop: int in [16, 5]:
			canvas.rect(left - 1, ground - hoop, 19, 2, IRON[1])


## A boiler with a red mouth and a heap of coal.
static func _stokehole(canvas: PixelCanvas) -> void:
	var ground: int = TILE * 3 - 1
	canvas.rect(98, ground - 40, 34, 40, IRON[0])
	canvas.rect(98, ground - 40, 34, 2, IRON[1])
	canvas.rect(98, ground - 40, 2, 40, IRON[1])
	for bolt: int in 8:
		canvas.rect(101 + bolt * 4, ground - 36, 1, 1, IRON[2])
	canvas.rect(105, ground - 26, 20, 15, Color("7c1e10"))
	canvas.rect(107, ground - 22, 16, 11, Color("ff7a1e"))
	canvas.rect(110, ground - 17, 10, 6, Color("ffd45c"))
	for bar: int in 4:
		canvas.rect(108 + bar * 4, ground - 26, 1, 15, IRON[0])
	canvas.disc(Vector2(115.0, ground - 33.0), 3.4, BRASS[1])
	canvas.disc(Vector2(115.0, ground - 33.0), 2.0, PAPER[2])
	for lump: int in 14:
		var at: Vector2 = Vector2(
			34.0 + float((lump * 7) % 22), ground - 2.0 - float(lump % 4) * 2.4
		)
		canvas.disc(at, 3.0, LEAD[lump % 3])


## A crucible on trunnions over a bed of bars.
static func _foundry(canvas: PixelCanvas) -> void:
	var ground: int = TILE * 4 - 1
	for side: int in [60, 128]:
		canvas.post(side, ground - 46, 7, 46, IRON)
		canvas.rect(side - 2, ground - 3, 11, 4, STONE[1])
	for row: int in 28:
		var inset: int = roundi(pow(float(row) / 28.0, 3.0) * 12.0)
		canvas.rect(70 + inset, ground - 52 + row, 56 - inset * 2, 1, LEAD[1])
		canvas.rect(70 + inset, ground - 52 + row, 3, 1, LEAD[2])
		canvas.rect(122 - inset, ground - 52 + row, 4, 1, LEAD[0])
	canvas.rect(68, ground - 53, 60, 3, LEAD[2])
	canvas.rect(72, ground - 52, 52, 3, Color("ffb52e"))
	canvas.rect(80, ground - 52, 30, 1, Color("fff0a0"))
	for bar: int in 6:
		var x: int = 80 + (bar % 3) * 12 + (6 if bar > 2 else 0)
		canvas.rect(x, ground - 4 - (5 if bar > 2 else 0), 11, 4, BRASS[1])
		canvas.rect(x, ground - 4 - (5 if bar > 2 else 0), 11, 1, BRASS[2])


## A stove, a bed of sacks, washing on a line of old cable.
static func _hermitage(canvas: PixelCanvas) -> void:
	var ground: int = TILE * 3 - 1
	canvas.rect(30, 34, 80, 1, Color("5fd0a8"))
	for piece: int in 4:
		var x: int = 38 + piece * 16
		var tone: Color = [CLOTH[1], PAPER[2], Color("5f7fa6"), CLOTH[2]][piece]
		canvas.rect(x, 35, 10, 11 - piece % 2 * 3, tone)
		canvas.rect(x, 35, 2, 11 - piece % 2 * 3, tone.lightened(0.2))
	canvas.rect(112, ground - 22, 18, 22, IRON[0])
	canvas.rect(112, ground - 22, 18, 2, IRON[1])
	canvas.rect(116, ground - 13, 10, 7, Color("ff8a2e"))
	canvas.rect(119, ground - 52, 4, 30, IRON[1])
	canvas.rect(30, ground - 7, 22, 7, PAPER[0])
	canvas.rect(30, ground - 7, 22, 2, PAPER[1])
	canvas.rect(30, ground - 11, 8, 5, PAPER[2])


## A clock as tall as the room, its wheels and three small ones that are all wrong.
static func _clockwork(canvas: PixelCanvas) -> void:
	var middle: Vector2 = Vector2(133.0, 48.0)
	for wheel: int in 2:
		var at: Vector2 = Vector2(108.0, 40.0 + float(wheel) * 24.0)
		canvas.disc(at, 8.0, BRASS[0])
		for tooth: int in 10:
			var way: Vector2 = Vector2.from_angle(float(tooth) * TAU / 10.0) * 9.0
			canvas.rect(roundi(at.x + way.x) - 1, roundi(at.y + way.y) - 1, 3, 3, BRASS[1])
		canvas.disc(at, 5.0, BRASS[1])
		canvas.disc(at, 2.0, IRON[0])
	canvas.disc(middle, 18.0, WOOD[1])
	canvas.disc(middle, 16.0, BRASS[1])
	canvas.disc(middle, 14.0, PAPER[2])
	for hour: int in 12:
		var way: Vector2 = Vector2.from_angle(float(hour) * TAU / 12.0) * 12.0
		canvas.rect(roundi(middle.x + way.x), roundi(middle.y + way.y), 1, 1, WOOD[0])
	for small: int in 3:
		var at: Vector2 = Vector2(38.0 + float(small) * 14.0, 40.0)
		canvas.disc(at, 5.0, WOOD[1])
		canvas.disc(at, 3.6, PAPER[1])
		canvas.rect(roundi(at.x), 37 + small, 1, 4, WOOD[0])
	canvas.board(30, 72, 24, 3, WOOD)
	canvas.post(32, 75, 3, 8, WOOD)
	canvas.post(48, 75, 3, 8, WOOD)
	canvas.rect(36, 69, 5, 3, BRASS[2])


## Pots, a vine with lamps for fruit and mushrooms that light up the bench.
static func _arbor(canvas: PixelCanvas) -> void:
	var ground: int = TILE * 3 - 1
	var green: PackedColorArray = [Color("1f5a44"), Color("3f9a68"), Color("8fe0a0")]
	for step: int in 84:
		var x: int = 34 + step
		var y: int = 33 + roundi(sin(float(step) * 0.16) * 3.0)
		canvas.rect(x, y, 2, 2, green[1])
		if step % 9 == 4:
			canvas.rect(x - 1, y + 2, 3, 4, green[2])
		if step % 18 == 10:
			canvas.rect(x, y + 2, 1, 4, green[0])
			canvas.disc(Vector2(float(x), float(y) + 8.0), 2.6, Color("ffd45c"))
			canvas.rect(x - 1, y + 7, 1, 1, Color("fff6d0"))
	for pot: int in 3:
		var x: int = 98 + pot * 13
		canvas.rect(x, ground - 8, 9, 8, CLOTH[1])
		canvas.rect(x - 1, ground - 9, 11, 2, CLOTH[2])
		for leaf: int in 4:
			var lean: int = [-3, -1, 1, 3][leaf]
			var root: Vector2i = Vector2i(x + 4, ground - 10)
			canvas.beam(root, root + Vector2i(lean * 2, -9 - pot * 2), 1, green)
		canvas.disc(Vector2(float(x) + 4.0, float(ground) - 22.0), 2.4, Color("ff8ab0"))
	for shroom: int in 3:
		var x: int = 34 + shroom * 8
		var tall: int = 7 + (shroom * 5) % 6
		canvas.rect(x, ground - tall, 2, tall, PAPER[2])
		canvas.rect(x - 3, ground - tall - 2, 8, 3, Color("7af0b0"))
		canvas.rect(x - 2, ground - tall - 3, 6, 1, Color("d8ffe8"))


## Somebody painted the wall: a tower, a cable, and a small man on it with a yellow helmet.
static func _gallery(canvas: PixelCanvas) -> void:
	var red: Color = Color("c4505e")
	var white: Color = Color("f6dfd2")
	for picture: int in 5:
		var x: int = 14 + picture * 42
		canvas.rect(x, 33, 1, 14 + picture * 5, red)
		canvas.beam(Vector2i(x - 6, 34), Vector2i(x, 30), 1, CLOTH)
		canvas.beam(Vector2i(x + 6, 34), Vector2i(x, 30), 1, CLOTH)
		var foot: int = 47 + picture * 5
		canvas.rect(x - 2, foot, 5, 3, Color("ffca3c"))
		canvas.rect(x - 2, foot + 3, 5, 5, white)
		canvas.rect(x - 4, foot + 4, 2, 1, white)
		canvas.rect(x + 3, foot + 4, 2, 1, white)
		canvas.rect(x - 2, foot + 8, 1, 3, white)
		canvas.rect(x + 2, foot + 8, 1, 3, white)
	# The last one has what he carries: it is beating.
	canvas.disc(Vector2(188.0, 78.0), 4.0, Color("ff5a5a"))
	canvas.rect(186, 76, 2, 2, Color("ffc8b8"))


## heat: 0 cold to 3 white hot.
static func star(heat: int) -> ImageTexture:
	if _star.is_empty():
		var tones: Array[PackedColorArray] = [
			PackedColorArray([Color("3a2c48"), Color("6a4c6a"), Color("a87a88")]),
			PackedColorArray([Color("7a2434"), Color("d0523a"), Color("ffa05c")]),
			PackedColorArray([Color("b5521e"), Color("ffb03c"), Color("fff0a8")]),
			PackedColorArray([Color("7ab0ff"), Color("d8ecff"), Color("ffffff")])
		]
		for tone: PackedColorArray in tones:
			_star.append(_paint_star(tone))
	return _star[clampi(heat, 0, _star.size() - 1)]


static func _paint_star(tone: PackedColorArray) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(STAR_SIDE, STAR_SIDE)
	var middle: Vector2 = Vector2(9.0, 9.0)
	for y: int in STAR_SIDE:
		for x: int in STAR_SIDE:
			var way: Vector2 = Vector2(x, y) - middle
			var point: float = 0.5 + 0.5 * cos(way.angle() * 5.0 + PI * 0.5)
			if way.length() > 4.2 + point * 4.0:
				continue
			var light: float = 0.62 - way.y * 0.05 - way.x * 0.03 - way.length() * 0.03
			canvas.dot(x, y, PixelCanvas.blend(tone, light, x, y))
	canvas.outline()
	return canvas.texture()


## A bell of iron over a drill as wide as a man, a lever and a lamp that still burns.
static func machine() -> ImageTexture:
	if _machine != null:
		return _machine
	var canvas: PixelCanvas = PixelCanvas.new(MACHINE.x, MACHINE.y, 71)
	canvas.rect(8, 6, 28, 20, IRON[1])
	canvas.rect(8, 6, 28, 2, IRON[2])
	canvas.rect(8, 6, 3, 20, IRON[2])
	canvas.rect(32, 8, 4, 18, IRON[0])
	canvas.rect(6, 22, 32, 4, BRASS[1])
	canvas.rect(6, 22, 32, 1, BRASS[2])
	for rust: int in 12:
		canvas.rect(
			12 + canvas.rng.randi_range(0, 18), 9 + canvas.rng.randi_range(0, 11), 2, 1, CLOTH[0]
		)
	canvas.disc(Vector2(18.0, 15.0), 4.6, BRASS[1])
	canvas.disc(Vector2(18.0, 15.0), 3.0, PAPER[2])
	canvas.rect(18, 12, 1, 4, CLOTH[1])
	canvas.rect(26, 12, 5, 6, Color("ffc862"))
	canvas.beam(Vector2i(38, 14), Vector2i(41, 4), 2, WOOD)
	canvas.disc(Vector2(41.5, 4.0), 2.0, CLOTH[1])
	canvas.rect(12, 2, 6, 5, IRON[0])
	for row: int in 18:
		var half: int = maxi(13 - row * 13 / 18, 1)
		for x: int in range(22 - half, 22 + half + 1):
			var turn: bool = posmod(x + row * 2, 7) < 3
			canvas.dot(x, 26 + row, IRON[2] if turn else IRON[1 if x < 22 else 0])
	canvas.outline()
	_machine = canvas.texture()
	return _machine


## The canary: it sits, and it sings.
static func bird(step: int) -> ImageTexture:
	if _bird.is_empty():
		var inks: Dictionary[String, Color] = {
			"y": Color("ffd23c"), "l": Color("fff0a0"), "o": Color("ff8a2e"), "d": Color("c98a1e")
		}
		inks["k"] = PixelCanvas.OUTLINE
		for beak: PackedStringArray in [
			PackedStringArray(["..yyylky....", "..yyyyyooo..", "..yyyyyy...."]),
			PackedStringArray(["..yyylkooo..", "..yyyyyy....", "..yyyyyooo.."])
		]:
			var rows: PackedStringArray = PackedStringArray(["...yyyy.....", "..yylyyy...."])
			rows.append_array(beak)
			for low: String in [
				".ddyyyyyl...", "dddyyyylll..", ".dddyyylll..", "...yyyyll...", "....o.o....."
			]:
				rows.append(low)
			var canvas: PixelCanvas = PixelCanvas.new(14, 12)
			YardArt.stamp(canvas, rows, inks, Vector2i.ONE)
			canvas.outline()
			_bird.append(canvas.texture())
	return _bird[posmod(step, 2)]


## The brass tube the keeper talks through, down in the halls: a pipe on the wall and a horn.
static func tube() -> ImageTexture:
	if _tube != null:
		return _tube
	var canvas: PixelCanvas = PixelCanvas.new(20, 60, 73)
	canvas.rect(12, 1, 4, 38, BRASS[1])
	canvas.rect(12, 1, 1, 38, BRASS[2])
	canvas.rect(15, 1, 1, 38, BRASS[0])
	for ring: int in 3:
		canvas.rect(11, 6 + ring * 13, 6, 2, IRON[1])
	for row: int in 9:
		canvas.rect(11 - row, 36 + row / 3, 1, 5 + row, BRASS[1])
		canvas.rect(11 - row, 36 + row / 3, 1, 1, BRASS[2])
	canvas.rect(2, 37, 2, 15, BRASS[2])
	canvas.rect(4, 41, 1, 8, VOID)
	canvas.outline()
	_tube = canvas.texture()
	return _tube
