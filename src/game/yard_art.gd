class_name YardArt
extends RefCounted
## The pictures of everything a player can earn for the yard, painted once in code on the grid
## of the tiles, in the evening light from the left like the rest of the surface. YardView
## decides what of it stands there.

const WOOD: PackedColorArray = SurfaceArt.WOOD
const OLD: PackedColorArray = SurfaceArt.WOOD_OLD
const IRON: PackedColorArray = SurfaceArt.IRON
const STONE: PackedColorArray = SurfaceArt.STONE
const GLASS: PackedColorArray = SurfaceArt.GLASS
const SLATE: PackedColorArray = [Color("17303a"), Color("2c5560"), Color("5b909a")]
const BRICK: PackedColorArray = [Color("3b1f26"), Color("713a38"), Color("a5604e")]
const BRASS: PackedColorArray = [Color("6b4316"), Color("c08a34"), Color("ffd980")]
## The case of the relics: columns and rows of shelves, the size of a place and of a picture.
const SHELF: Vector2i = Vector2i(6, 5)
const PLACE: Vector2i = Vector2i(8, 7)
const TOY: Vector2i = Vector2i(7, 6)
## The first place inside the picture of the hall.
const CASE_AT: Vector2i = Vector2i(10, 25)
const HALL: Vector2i = Vector2i(68, 68)
const SMITHY: Vector2i = Vector2i(56, 46)
const ENGINE: Vector2i = Vector2i(40, 78)
const FLYWHEEL: int = 23
const FLYWHEEL_FRAMES: int = 6
const LOADS: int = 5
const PLATE: Vector2i = Vector2i(26, 9)
## Three by five pixels each, from 0 to 9 and the m.
const DIGITS: PackedStringArray = [
	"111101101101111",
	"010110010010111",
	"111001111100111",
	"111001011001111",
	"101101111001001",
	"111100111001111",
	"111100111101111",
	"111001010010010",
	"111101111101111",
	"111101111001111"
]

static var _kept: YardArt
static var _task: int = -1

var hall: ImageTexture
## The relics as they lie on the shelves, one beside the other.
var toys: ImageTexture
var smithy: ImageTexture
var engine: ImageTexture
var flywheels: Array[ImageTexture] = []
var carts: Array[ImageTexture] = []
var crates: ImageTexture
var post: ImageTexture
var plates: Array[ImageTexture] = []
var digits: ImageTexture
var cage: ImageTexture
var hearts: Array[ImageTexture] = []
var spool: ImageTexture
var coil: ImageTexture
var tank: ImageTexture
var jacket: ImageTexture
var boots: ImageTexture
var spikes: ImageTexture
var barrel: ImageTexture
var powder: ImageTexture
var dish: ImageTexture
var tripod: ImageTexture
var beacon: ImageTexture
var bench: ImageTexture
var flowers: ImageTexture
var bird_cage: ImageTexture
var bag_rack: ImageTexture
var chimes: ImageTexture
## The winch house and what the player has had built.
var house: HouseArt
var homes: HomeArt
## The town, one size after the other.
var towns: Array[TownArt] = []


## Starts painting on another thread, while the first mine is dug.
static func prepare() -> void:
	if _kept == null and _task < 0:
		_task = WorkerThreadPool.add_task(_paint_ahead)


static func shared() -> YardArt:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _kept == null:
		_paint_ahead()
	return _kept


static func _paint_ahead() -> void:
	_kept = YardArt.new()


func _init() -> void:
	hall = _hall()
	toys = _toys()
	smithy = _smithy()
	engine = _engine()
	for step: int in FLYWHEEL_FRAMES:
		flywheels.append(_flywheel(float(step) / float(FLYWHEEL_FRAMES) * PI / 2.0))
	for load_step: int in LOADS:
		carts.append(YardTools.cart(load_step))
	crates = YardTools.crates()
	post = _post()
	for layer: int in 5:
		plates.append(_plate(layer))
	digits = _digits()
	cage = _cage()
	for beat: int in 3:
		hearts.append(_heart(beat))
	spool = YardTools.spool()
	coil = YardTools.coil()
	tank = YardTools.tank()
	jacket = YardTools.jacket()
	boots = YardTools.boots()
	spikes = YardTools.spikes()
	barrel = YardTools.barrel()
	powder = YardTools.powder()
	dish = YardTools.dish()
	tripod = YardTools.tripod()
	beacon = YardTools.beacon()
	bench = YardTools.bench()
	flowers = YardTools.flowers()
	bird_cage = YardTools.bird_cage()
	bag_rack = YardTools.bag_rack()
	chimes = YardTools.chimes()
	house = HouseArt.new()
	homes = HomeArt.new()
	for step: int in TownArt.STEPS:
		towns.append(TownArt.new(step))
	FolkArt.paint_all()
	GreatWinchArt.paint_all()


static func done(canvas: PixelCanvas) -> ImageTexture:
	canvas.outline()
	return canvas.texture()


## The house of the relics: a slate roof on brick pillars, and between them one big case
## behind glass with a place for every relic there is.
func _hall() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(HALL.x, HALL.y, 31)
	var floor_row: int = HALL.y - 1
	for row: int in 8:
		var inset: int = (7 - row) * 2 + 1
		var top: int = 3 + row * 2
		canvas.rect(inset, top, HALL.x - inset * 2, 2, SLATE[1])
		canvas.rect(inset, top, HALL.x - inset * 2, 1, SLATE[2] if row % 2 == 0 else SLATE[1])
		for tile: int in range(inset + (row % 2) * 3, HALL.x - inset, 6):
			canvas.rect(tile, top, 1, 2, SLATE[0])
	canvas.rect(14, 1, HALL.x - 28, 2, SLATE[2])
	canvas.rect(3, 19, HALL.x - 6, 5, WOOD[1])
	canvas.rect(3, 19, HALL.x - 6, 1, WOOD[2])
	canvas.rect(3, 23, HALL.x - 6, 1, WOOD[0])
	# A brass star over the case.
	canvas.disc(Vector2(33.5, 13.0), 4.2, BRASS[0])
	canvas.disc(Vector2(33.5, 13.0), 3.2, BRASS[1])
	canvas.rect(32, 11, 2, 3, BRASS[2])
	for side: int in [3, HALL.x - 9]:
		for row: int in 10:
			var tone: Color = BRICK[1].lerp(BRICK[canvas.rng.randi_range(0, 2)], 0.45)
			canvas.rect(side, 24 + row * 4, 6, 3, tone)
			canvas.rect(side, 27 + row * 4, 6, 1, BRICK[0])
	var case_size: Vector2i = SHELF * PLACE + Vector2i.ONE
	var corner: Vector2i = CASE_AT - Vector2i.ONE
	canvas.rect(corner.x, corner.y, case_size.x, case_size.y, WOOD[0])
	for row: int in SHELF.y:
		for column: int in SHELF.x:
			var at: Vector2i = CASE_AT + Vector2i(column, row) * PLACE
			for y: int in TOY.y:
				for x: int in TOY.x:
					var tone: Color = Color("2b1d2a") if y < 3 else Color("3a2830")
					canvas.dot(at.x + x, at.y + y, tone)
			canvas.rect(at.x, at.y + TOY.y, TOY.x, 1, WOOD[1])
	canvas.rect(0, floor_row - 5, HALL.x, 6, STONE[1])
	canvas.rect(0, floor_row - 5, HALL.x, 1, STONE[2])
	canvas.rect(0, floor_row - 2, HALL.x, 1, STONE[0])
	return done(canvas)


## Every relic as small as it lies in the case: its emblem, taken together to a few pixels.
func _toys() -> ImageTexture:
	var all: Image = Image.create_empty(TOY.x * RelicTable.COUNT, TOY.y, false, Image.FORMAT_RGBA8)
	for relic: int in RelicTable.COUNT:
		# Not from the kept ones: those belong to the painter of the menus on another thread.
		var picture: Image = Emblem.draft(Emblem.RELICS[relic]).image
		var share: Vector2 = Vector2(picture.get_size()) / Vector2(TOY)
		for y: int in TOY.y:
			for x: int in TOY.x:
				var tone: Color = _mean(picture, Vector2(x, y) * share, share)
				if tone.a > 0.42:
					var strong: Color = Color.from_hsv(
						tone.h, minf(tone.s * 1.25, 1.0), minf(tone.v * 1.3 + 0.08, 1.0)
					)
					all.set_pixel(relic * TOY.x + x, y, strong)
	return ImageTexture.create_from_image(all)


static func _mean(picture: Image, from: Vector2, size: Vector2) -> Color:
	var sum: Color = Color(0.0, 0.0, 0.0, 0.0)
	var count: int = 0
	for y: int in range(int(from.y), mini(ceili(from.y + size.y), picture.get_height())):
		for x: int in range(int(from.x), mini(ceili(from.x + size.x), picture.get_width())):
			var dot: Color = picture.get_pixel(x, y)
			sum += Color(dot.r * dot.a, dot.g * dot.a, dot.b * dot.a, dot.a)
			count += 1
	if sum.a <= 0.0:
		return Color.TRANSPARENT
	return Color(sum.r / sum.a, sum.g / sum.a, sum.b / sum.a, sum.a / float(count))


## An open shed over anvil and forge. The coals are painted dark, YardView lets them glow.
func _smithy() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(SMITHY.x, SMITHY.y, 33)
	var floor_row: int = SMITHY.y - 1
	for plank: int in 8:
		canvas.post(5 + plank * 6, 12, 6, floor_row - 12, OLD)
	for y: int in range(12, floor_row):
		for x: int in range(5, 53):
			var shade: float = 0.42 + 0.2 * float(y) / float(floor_row)
			var tone: Color = canvas.image.get_pixel(x, y)
			canvas.dot(x, y, Color(tone.r * shade, tone.g * shade, tone.b * shade))
	# Tongs and hammers on the wall.
	for tool: int in 4:
		canvas.rect(11 + tool * 6, 19, 1, 8, IRON[1])
		canvas.rect(10 + tool * 6, 18, 3, 2, IRON[2 if tool % 2 == 0 else 1])
	# The forge: brick, a hood and a mouth full of coals.
	canvas.rect(37, 9, 7, 9, BRICK[1])
	canvas.rect(37, 9, 1, 9, BRICK[2])
	for row: int in 5:
		canvas.rect(34 - row, 18 + row, 14 + row, 1, BRICK[1])
	for row: int in 6:
		for brick: int in 4:
			var tone: Color = BRICK[1].lerp(BRICK[canvas.rng.randi_range(0, 2)], 0.45)
			canvas.rect(32 + brick * 5 - (row % 2) * 2, floor_row - 18 + row * 3, 4, 2, tone)
	canvas.rect(35, 28, 10, 7, Color("1c0f10"))
	canvas.rect(35, 33, 10, 2, Color("6b2415"))
	# The anvil on its stump.
	canvas.rect(16, floor_row - 7, 8, 7, OLD[1])
	canvas.rect(16, floor_row - 7, 8, 1, OLD[2])
	canvas.rect(13, floor_row - 13, 14, 3, IRON[1])
	canvas.rect(11, floor_row - 13, 3, 2, IRON[1])
	canvas.rect(13, floor_row - 13, 14, 1, IRON[2])
	canvas.rect(17, floor_row - 10, 6, 3, IRON[0])
	canvas.post(3, 10, 4, floor_row - 10, WOOD)
	canvas.post(50, 13, 4, floor_row - 13, WOOD)
	for row: int in 5:
		canvas.board(0, 3 + row * 2, 56, 3, OLD)
	for x: int in range(0, 56):
		var drop: int = x / 14
		for y: int in range(13, 13 + drop):
			canvas.dot(x, y, OLD[1])
	canvas.rect(0, 3, 56, 1, OLD[2])
	return done(canvas)


## The house of the steam winch: brick with an arch for the flywheel, a tall iron stack.
func _engine() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(ENGINE.x, ENGINE.y, 35)
	var floor_row: int = ENGINE.y - 1
	canvas.rect(27, 6, 7, 40, IRON[0])
	canvas.rect(27, 6, 2, 40, IRON[1])
	canvas.rect(28, 6, 1, 40, IRON[2])
	canvas.rect(25, 3, 11, 4, IRON[1])
	canvas.rect(25, 3, 11, 1, IRON[2])
	for band: int in [18, 30]:
		canvas.rect(26, band, 9, 2, IRON[1])
	for row: int in 9:
		for brick: int in 8:
			var tone: Color = BRICK[1].lerp(BRICK[canvas.rng.randi_range(0, 2)], 0.4)
			var x: int = 2 + brick * 5 - (row % 2) * 2
			canvas.rect(maxi(x, 2), 44 + row * 4, mini(4, 38 - x), 3, tone)
			canvas.rect(2, 47 + row * 4, 36, 1, BRICK[0])
	for row: int in 5:
		canvas.rect(row, 42 - row * 2, ENGINE.x - row * 2, 2, SLATE[1])
		canvas.rect(row, 42 - row * 2, ENGINE.x - row * 2, 1, SLATE[2])
	canvas.disc(Vector2(19.5, 60.0), 13.4, STONE[1])
	canvas.disc(Vector2(19.5, 60.0), 12.2, Color("1a1318"))
	canvas.rect(6, 60, 27, 13, Color("1a1318"))
	canvas.rect(5, 60, 1, 14, STONE[1])
	canvas.rect(33, 60, 1, 14, STONE[1])
	canvas.rect(0, floor_row - 4, ENGINE.x, 5, STONE[1])
	canvas.rect(0, floor_row - 4, ENGINE.x, 1, STONE[2])
	return done(canvas)


func _flywheel(angle: float) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(FLYWHEEL, FLYWHEEL)
	var middle: Vector2 = Vector2(FLYWHEEL / 2, FLYWHEEL / 2)
	for y: int in FLYWHEEL:
		for x: int in FLYWHEEL:
			var off: Vector2 = Vector2(x, y) - middle
			var far: float = off.length()
			var sunny: bool = off.x + off.y < 0.0
			if far <= 10.4 and far > 7.8:
				canvas.dot(x, y, BRASS[1] if sunny else BRASS[0])
				if far > 9.4 and sunny:
					canvas.dot(x, y, BRASS[2])
			elif far <= 7.8:
				var turned: float = fposmod(off.angle() - angle, PI / 2.0)
				if minf(turned, PI / 2.0 - turned) * far < 1.0:
					canvas.dot(x, y, IRON[2] if sunny else IRON[1])
			if far <= 2.3:
				canvas.dot(x, y, BRASS[2] if sunny else BRASS[1])
	return canvas.texture()


## The post of the depths. Its plates are hung on it one by one.
func _post() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(16, 72, 41)
	canvas.post(6, 2, 4, 69, OLD)
	canvas.rect(5, 1, 6, 2, OLD[2])
	canvas.rect(2, 66, 12, 5, STONE[1])
	canvas.rect(2, 66, 12, 1, STONE[2])
	canvas.rect(2, 70, 12, 1, STONE[0])
	return done(canvas)


## One plate per layer in its color, pointed like an arrow. YardView writes the metres on it.
func _plate(layer: int) -> ImageTexture:
	var body: Color = [
		Color("a86f3c"), Color("3f8f8a"), Color("d2602a"), Color("5f74c8"), Color("b54660")
	][layer]
	var canvas: PixelCanvas = PixelCanvas.new(PLATE.x, PLATE.y, 50 + layer)
	for row: int in PLATE.y - 2:
		var tip: int = 3 - absi(row - 3)
		canvas.rect(1, 1 + row, PLATE.x - 6 + tip, 1, body)
	canvas.rect(1, 1, PLATE.x - 6, 1, body.lightened(0.35))
	canvas.rect(1, PLATE.y - 2, PLATE.x - 6, 1, body.darkened(0.4))
	canvas.dot(2, 4, IRON[2])
	return done(canvas)


func _digits() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(4 * 11 + 2, 5)
	for number: int in 10:
		for at: int in 15:
			if DIGITS[number][at] == "1":
				canvas.dot(number * 4 + at % 3, at / 3, Color.WHITE)
	# The m is two pixels wider than a digit.
	canvas.rect(40, 1, 5, 1, Color.WHITE)
	for leg: int in [40, 42, 44]:
		canvas.rect(leg, 1, 1, 4, Color.WHITE)
	return canvas.texture()


## The iron cage a heart lives in now, on top of the post.
func _cage() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(20, 24, 43)
	canvas.rect(8, 1, 4, 2, IRON[2])
	canvas.rect(5, 3, 10, 2, IRON[1])
	canvas.rect(5, 3, 10, 1, IRON[2])
	canvas.rect(3, 19, 14, 3, IRON[1])
	canvas.rect(3, 19, 14, 1, IRON[2])
	for x: int in [3, 16]:
		canvas.rect(x, 5, 1, 14, IRON[1])
	canvas.rect(4, 4, 1, 1, IRON[1])
	canvas.rect(15, 4, 1, 1, IRON[1])
	return done(canvas)


func _heart(beat: int) -> ImageTexture:
	var rows: PackedStringArray = [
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
	var canvas: PixelCanvas = PixelCanvas.new(11, 10)
	var body: Color = Color("e23b4c").lerp(Color("ff8a78"), float(beat) * 0.45)
	var inks: Dictionary[String, Color] = {
		"a": body.lightened(0.18),
		"b": body,
		"c": body.darkened(0.4),
		"w": Color("ffe3d6"),
	}
	stamp(canvas, rows, inks)
	return canvas.texture()


## Paints rows of letters, one letter a pixel. A dot stays empty.
static func stamp(
	canvas: PixelCanvas,
	rows: PackedStringArray,
	inks: Dictionary[String, Color],
	at: Vector2i = Vector2i.ZERO
) -> void:
	for y: int in rows.size():
		for x: int in rows[y].length():
			var ink: String = rows[y][x]
			if ink != ".":
				canvas.dot(at.x + x, at.y + y, inks[ink])
