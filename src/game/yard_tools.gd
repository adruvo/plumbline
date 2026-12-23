class_name YardTools
extends RefCounted
## The smaller pictures of the yard: the tools and goods of the shop as they stand and hang
## about, one per line of the shop. Painted once for YardArt.

const WOOD: PackedColorArray = SurfaceArt.WOOD
const OLD: PackedColorArray = SurfaceArt.WOOD_OLD
const IRON: PackedColorArray = SurfaceArt.IRON
const BRASS: PackedColorArray = YardArt.BRASS


## An ore cart on a short piece of track, from empty to a heap that nearly falls off.
static func cart(load_step: int) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(62, 38, 4)
	for tie: int in 8:
		canvas.rect(2 + tie * 8, 35, 4, 3, OLD[1])
	canvas.rect(0, 34, 62, 1, IRON[2])
	canvas.rect(0, 35, 62, 1, IRON[0])
	var ores: Array[PackedColorArray] = [
		PackedColorArray([Color("8a4a34"), Color("e08a4a"), Color("ffc48a")]),
		PackedColorArray([Color("67717e"), Color("b9c6d2"), Color("f2f8ff")]),
		PackedColorArray([Color("a8701c"), Color("f2b33d"), Color("ffeaa0")]),
		PackedColorArray([Color("2b5aa0"), Color("5aa7e8"), Color("c4ecff")])
	]
	for lump: int in load_step * 26:
		var at: Vector2i = Vector2i(canvas.rng.randi_range(15, 44), canvas.rng.randi_range(2, 17))
		if 17 - at.y > load_step * 4 - absi(at.x - 30) * load_step / 5:
			continue
		var ore: PackedColorArray = ores[canvas.rng.randi_range(0, mini(load_step, 4) - 1)]
		canvas.rect(at.x, at.y, 3, 3, ore[0])
		canvas.rect(at.x, at.y, 2, 2, ore[1])
		canvas.dot(at.x, at.y, ore[2])
	for row: int in 12:
		var inset: int = row / 4
		canvas.rect(14 + inset, 18 + row, 33 - inset * 2, 1, IRON[1])
		canvas.dot(14 + inset, 18 + row, IRON[2])
		canvas.rect(45 - inset, 18 + row, 2, 1, IRON[0])
	canvas.rect(13, 17, 35, 2, IRON[2])
	canvas.rect(13, 19, 35, 1, IRON[0])
	for rivet: int in 5:
		canvas.dot(18 + rivet * 6, 22, IRON[2])
		canvas.dot(18 + rivet * 6, 27, IRON[0])
	for x: int in [21, 40]:
		canvas.disc(Vector2(x, 31), 3.6, IRON[0])
		canvas.disc(Vector2(x, 31), 1.4, IRON[2])
	return YardArt.done(canvas)


## What a new miner has: a crate and an old barrel.
static func crates() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(36, 20, 8)
	for row: int in 4:
		canvas.board(1, 2 + row * 4, 17, 4, WOOD)
	canvas.beam(Vector2i(3, 14), Vector2i(14, 4), 3, WOOD)
	canvas.post(1, 2, 3, 17, WOOD)
	canvas.post(15, 2, 3, 17, WOOD)
	canvas.rect(1, 2, 17, 2, WOOD[2])
	canvas.rect(1, 17, 17, 2, WOOD[0])
	keg(canvas, 22, 3, 12, OLD)
	return YardArt.done(canvas)


static func keg(canvas: PixelCanvas, x: int, y: int, wide: int, ramp: PackedColorArray) -> void:
	for column: int in wide:
		var tone: Color = ramp[2 if column < 3 else (1 if column < wide - 3 else 0)]
		canvas.rect(x + column, y, 1, 16, tone)
	for row: int in [y + 2, y + 12]:
		canvas.rect(x, row, wide, 2, IRON[1])
		canvas.rect(x, row, 4, 1, IRON[2])


## A drum of cable seen from its end. The cable on it is gray: it is drawn in its color.
static func spool() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(17, 17)
	var middle: Vector2 = Vector2(8.0, 8.0)
	for y: int in 17:
		for x: int in 17:
			var off: Vector2 = Vector2(x, y) - middle
			var far: float = off.length()
			if far > 7.3:
				continue
			var light: float = 0.86 - 0.05 * (off.x + off.y)
			var ring: float = 0.0 if int(far) % 2 == 0 else 0.22
			canvas.dot(x, y, Color(light - ring, light - ring, light - ring))
	canvas.disc(middle, 2.4, Color(0.42, 0.36, 0.34))
	canvas.disc(middle, 1.1, Color(0.12, 0.1, 0.12))
	return YardArt.done(canvas)


## One turn of cable lying on the ground, to be piled up. Gray like the drums.
static func coil() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(24, 6)
	for x: int in 22:
		var rim: int = 1 if x < 2 or x > 19 else 0
		var tone: float = 0.96 - 0.02 * float(x)
		canvas.rect(1 + x, 1 + rim, 1, 4 - rim * 2, Color(tone, tone, tone))
		canvas.dot(1 + x, 4 - rim, Color(tone * 0.6, tone * 0.6, tone * 0.6))
		if x % 4 == 1:
			canvas.dot(1 + x, 2, Color(tone * 0.7, tone * 0.7, tone * 0.7))
	return YardArt.done(canvas)


static func tank() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(9, 25)
	for x: int in 6:
		var tone: Color = Color("4b8fc4").lerp(Color("a9dcff"), 0.7 if x == 1 else 0.0)
		canvas.rect(1 + x, 7, 1, 17, tone if x < 4 else Color("2d5d8c"))
	canvas.rect(2, 5, 4, 2, Color("4b8fc4"))
	canvas.rect(1, 13, 6, 3, Color("f3e3c0"))
	canvas.rect(3, 2, 2, 3, BRASS[1])
	canvas.rect(5, 2, 2, 1, Color("d9463c"))
	return YardArt.done(canvas)


static func jacket() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(15, 18)
	(
		YardArt
		. stamp(
			canvas,
			[
				".....ii......",
				"....idio.....",
				"..oolddooo...",
				".oolookoooo..",
				"oolooookooood",
				"oo.oookooo.od",
				"oo.oookooo.od",
				"yy.oookooo.yy",
				"oo.yyykyyy.od",
				"oo.oookooo.od",
				"dd.oookood.dd",
				"...oookood...",
				"...yyykyyy...",
				"...oookood...",
				"...ddddddd..."
			],
			{
				"o": Color("ee7a2c"),
				"l": Color("ffb05e"),
				"d": Color("a44a1c"),
				"k": Color("5a2a18"),
				"y": Color("fff0b0"),
				"i": IRON[2],
			},
			Vector2i(1, 1)
		)
	)
	return YardArt.done(canvas)


static func boots() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(13, 9)
	for x: int in [1, 7]:
		canvas.rect(x, 1, 3, 5, WOOD[1])
		canvas.rect(x, 1, 1, 5, WOOD[2])
		canvas.rect(x, 5, 5, 2, WOOD[1])
		canvas.rect(x, 7, 5, 1, IRON[2])
	return YardArt.done(canvas)


## Pitons in a bucket, heads up.
static func spikes() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(14, 19)
	for spike: int in 3:
		var x: int = 3 + spike * 3
		var top: int = [3, 1, 4][spike]
		canvas.rect(x, top, 1, 12, IRON[2])
		canvas.rect(x - 1, top, 3, 2, BRASS[1])
	canvas.rect(1, 10, 11, 8, IRON[1])
	canvas.rect(1, 10, 11, 1, IRON[2])
	canvas.rect(1, 10, 2, 8, IRON[2])
	canvas.rect(9, 11, 3, 7, IRON[0])
	return YardArt.done(canvas)


## The barrel of grease with its brass tap.
static func barrel() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(17, 19)
	keg(canvas, 1, 2, 12, [Color("1d3a34"), Color("2f665a"), Color("5fa893")])
	canvas.rect(13, 10, 2, 2, BRASS[1])
	canvas.rect(14, 12, 1, 2, BRASS[2])
	return YardArt.done(canvas)


## A red box with the sticks in sight and a sign everybody understands.
static func powder() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(20, 19)
	var red: PackedColorArray = [Color("571a1c"), Color("a83030"), Color("e2604e")]
	for stick: int in 5:
		canvas.rect(3 + stick * 3, 3 + stick % 2, 2, 6, Color("d9463c"))
		canvas.rect(3 + stick * 3, 3 + stick % 2, 1, 6, Color("ff8a6c"))
		canvas.dot(4 + stick * 3, 2 + stick % 2, Color("f3e3c0"))
	for row: int in 3:
		canvas.board(1, 8 + row * 3, 17, 4, red)
	canvas.rect(7, 10, 5, 5, Color("ffd66b"))
	canvas.rect(9, 11, 1, 2, Color("3b1f26"))
	canvas.dot(9, 14, Color("3b1f26"))
	return YardArt.done(canvas)


## The ear of the scanner, on the roof of the winch house.
static func dish() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(20, 20)
	canvas.rect(9, 11, 2, 8, IRON[1])
	canvas.rect(6, 18, 8, 1, IRON[1])
	for y: int in range(1, 14):
		for x: int in range(1, 18):
			var off: Vector2 = Vector2(x, y) - Vector2(8.0, 7.0)
			if off.length() <= 6.4 and off.x - off.y < 2.0:
				canvas.dot(x, y, IRON[2] if off.length() > 5.0 else IRON[1])
	canvas.beam(Vector2i(9, 8), Vector2i(14, 3), 1, IRON)
	canvas.rect(14, 2, 2, 2, Color("55cdb0"))
	return YardArt.done(canvas)


## The surveyor's glass on three legs.
static func tripod() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(20, 28)
	canvas.beam(Vector2i(9, 10), Vector2i(3, 26), 2, WOOD)
	canvas.beam(Vector2i(10, 10), Vector2i(15, 26), 2, WOOD)
	canvas.beam(Vector2i(9, 10), Vector2i(9, 25), 1, OLD)
	canvas.beam(Vector2i(2, 9), Vector2i(15, 4), 3, BRASS)
	canvas.rect(14, 2, 3, 5, BRASS[1])
	canvas.rect(16, 2, 1, 5, Color("a9ecff"))
	return YardArt.done(canvas)


static func beacon() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(12, 13)
	canvas.rect(2, 8, 8, 4, IRON[1])
	canvas.rect(2, 8, 8, 1, IRON[2])
	canvas.rect(3, 3, 6, 5, Color("c03530"))
	canvas.rect(4, 2, 4, 1, Color("c03530"))
	canvas.rect(4, 3, 1, 4, Color("ff9a86"))
	return YardArt.done(canvas)


static func bench() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(28, 11)
	canvas.board(1, 1, 26, 3, WOOD)
	for x: int in [3, 22]:
		canvas.post(x, 4, 3, 6, WOOD)
	return YardArt.done(canvas)


## A box of flowers under the window.
static func flowers() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(30, 11, 45)
	canvas.board(1, 6, 28, 4, WOOD)
	for bloom: int in 9:
		var x: int = 2 + bloom * 3
		var top: int = canvas.rng.randi_range(1, 3)
		canvas.rect(x, top + 1, 1, 6 - top, Color("4f8a3c"))
		canvas.rect(x - 1, 5, 3, 1, Color("35594a"))
		var tone: Color = SurfaceFront.HEADS[bloom % SurfaceFront.HEADS.size()]
		canvas.rect(x - 1, top, 3, 2, tone)
		canvas.dot(x, top, Color("fff0a0"))
	return YardArt.done(canvas)


static func bird_cage() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(13, 15)
	canvas.rect(6, 1, 1, 2, BRASS[2])
	canvas.rect(4, 3, 5, 1, BRASS[1])
	canvas.rect(2, 13, 9, 1, BRASS[1])
	for x: int in [2, 4, 8, 10]:
		canvas.rect(x, 4, 1, 9, BRASS[1])
	canvas.rect(4, 10, 5, 1, BRASS[0])
	return canvas.texture()


## Where the runner hangs when he is not on the cable: a rail with two bags on wheels.
static func bag_rack() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(26, 30, 51)
	canvas.post(2, 3, 3, 26, WOOD)
	canvas.post(21, 3, 3, 26, WOOD)
	canvas.rect(0, 4, 26, 1, IRON[2])
	canvas.rect(0, 5, 26, 1, IRON[0])
	for bag: int in 2:
		var x: int = 7 + bag * 7
		canvas.rect(x, 2, 2, 2, IRON[2])
		canvas.rect(x + 3, 2, 2, 2, IRON[2])
		canvas.rect(x + 2, 5, 1, 3, IRON[1])
		canvas.rect(x, 8, 5, 7, Color("6b3f22"))
		canvas.rect(x, 8, 2, 6, Color("b0703c"))
		canvas.rect(x + 1, 7, 2, 1, Color("e08a4a"))
	return YardArt.done(canvas)


## Three iron tubes on a frame: struck, the longest is heard down in the mine.
static func chimes() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(24, 32, 52)
	canvas.post(2, 2, 3, 29, WOOD)
	canvas.post(19, 2, 3, 29, WOOD)
	canvas.board(0, 1, 24, 3, WOOD)
	for tube: int in 3:
		var x: int = 7 + tube * 4
		canvas.rect(x, 4, 1, 3, OLD[1])
		canvas.rect(x - 1, 7, 3, 18 - tube * 4, IRON[1])
		canvas.rect(x - 1, 7, 1, 18 - tube * 4, IRON[2])
	return YardArt.done(canvas)
