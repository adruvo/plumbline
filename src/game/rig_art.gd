class_name RigArt
extends RefCounted
## Pictures of the rigging, painted once in the grid of the miner.

const CLOTH: PackedColorArray = [
	Color("4a3018"), Color("6e4c2a"), Color("8f683c"), Color("b58e5c"), Color("d2b07c")
]
const SIZE: Vector2i = Vector2i(24, 26)

const IRON: PackedColorArray = [
	Color("20262c"), Color("56616c"), Color("8b96a2"), Color("b9c4ce"), Color("e8eef4")
]
## A knot in shades of grey: it takes the color of the cable.
const ROPE: PackedColorArray = [Color("6a6a6a"), Color("9a9a9a"), Color("cfcfcf"), Color("ffffff")]
const BRASS: PackedColorArray = [Color("4a3212"), Color("8a5f1e"), Color("d9a441"), Color("ffe9a8")]
const IRON_SIZE: Vector2i = Vector2i(14, 24)
const KNOT_SIZE: Vector2i = Vector2i(20, 20)
const WHEEL_SIZE: Vector2i = Vector2i(20, 20)
## Side of the picture of the ring in its own pixels, half as large as those of the mine.
const RING_SIDE: int = 22

static var _irons: ImageTexture
static var _sack: ImageTexture
static var _iron: ImageTexture
static var _knot: ImageTexture
static var _wheel: ImageTexture
static var _ring: ImageTexture


static func prepare() -> void:
	RigLodeView.prepare()
	sack()
	iron()
	knot()
	wheel()
	ring()


## The spike in the rock, with a flat head and an eye.
static func iron() -> ImageTexture:
	if _iron == null:
		var canvas: PixelCanvas = PixelCanvas.new(IRON_SIZE.x, IRON_SIZE.y, 343)
		canvas.rect(5, 4, 4, 14, IRON[2])
		canvas.rect(5, 4, 1, 14, IRON[4])
		canvas.rect(8, 4, 1, 14, IRON[1])
		canvas.rect(2, 1, 10, 3, IRON[3])
		canvas.rect(2, 1, 10, 1, IRON[4])
		canvas.rect(2, 3, 10, 1, IRON[1])
		canvas.disc(Vector2(6.5, 19.0), 3.4, IRON[1])
		canvas.outline()
		_iron = canvas.texture()
	return _iron


## Two turns round the eye and an end that hangs out.
static func knot() -> ImageTexture:
	if _knot == null:
		var canvas: PixelCanvas = PixelCanvas.new(KNOT_SIZE.x, KNOT_SIZE.y, 347)
		canvas.beam(Vector2i(12, 11), Vector2i(16, 17), 3, ROPE)
		canvas.disc(Vector2(9.0, 8.5), 6.2, ROPE[1])
		canvas.disc(Vector2(8.5, 8.0), 5.0, ROPE[2])
		for turn: int in 3:
			canvas.beam(Vector2i(3, 6 + turn * 4), Vector2i(13, 2 + turn * 4), 1, ROPE)
		canvas.beam(Vector2i(6, 13), Vector2i(11, 3), 2, [ROPE[2], ROPE[3], ROPE[3], ROPE[3]])
		canvas.outline()
		_knot = canvas.texture()
	return _knot


## The brass ring that runs on a line: a band with a dark rim, bright where the light comes from.
static func ring() -> ImageTexture:
	if _ring == null:
		var picture: Image = Image.create_empty(RING_SIDE, RING_SIDE, false, Image.FORMAT_RGBA8)
		var middle: Vector2 = Vector2(RING_SIDE, RING_SIDE) * 0.5
		for y: int in RING_SIDE:
			for x: int in RING_SIDE:
				var way: Vector2 = Vector2(x + 0.5, y + 0.5) - middle
				var off: float = absf(way.length() - 7.2)
				if off > 3.2:
					continue
				var tone: Color = IRON[0]
				if off < 1.8:
					tone = BRASS[3] if way.x + way.y < -5.0 else BRASS[2]
				picture.set_pixel(x, y, tone)
		_ring = ImageTexture.create_from_image(picture)
	return _ring


## The wheel of the hoist: a brass rim, thin spokes with the dark between them.
static func wheel() -> ImageTexture:
	if _wheel == null:
		var canvas: PixelCanvas = PixelCanvas.new(WHEEL_SIZE.x, WHEEL_SIZE.y, 349)
		var middle: Vector2 = Vector2(9.5, 9.5)
		canvas.disc(middle, 8.6, BRASS[1])
		canvas.disc(middle - Vector2(0.4, 0.4), 7.9, BRASS[2])
		canvas.disc(middle, 6.0, Color("17120c"))
		for spoke: int in 3:
			var way: Vector2 = Vector2.from_angle(PI * float(spoke) / 3.0) * 6.4
			for step: int in 27:
				var at: Vector2 = middle + way * (float(step) / 13.0 - 1.0)
				canvas.dot(roundi(at.x), roundi(at.y), BRASS[2])
		canvas.disc(middle, 2.2, BRASS[3])
		canvas.outline()
		_wheel = canvas.texture()
	return _wheel


## A sack of ore, tied at the neck: light from the upper left, a patch, folds under the cord.
static func sack() -> ImageTexture:
	if _sack != null:
		return _sack
	var canvas: PixelCanvas = PixelCanvas.new(SIZE.x, SIZE.y, 341)
	canvas.disc(Vector2(11.5, 17.0), 8.4, CLOTH[1])
	canvas.disc(Vector2(10.5, 16.0), 7.0, CLOTH[2])
	canvas.disc(Vector2(8.5, 14.0), 4.2, CLOTH[3])
	canvas.disc(Vector2(7.5, 13.0), 1.8, CLOTH[4])
	canvas.rect(6, 23, 12, 2, CLOTH[0])
	# The neck and the ears of the cloth over it.
	canvas.rect(9, 6, 6, 4, CLOTH[2])
	canvas.rect(8, 7, 8, 2, RigLineView.TWINE)
	canvas.rect(7, 3, 3, 4, CLOTH[3])
	canvas.rect(13, 2, 3, 5, CLOTH[1])
	canvas.rect(10, 4, 3, 3, CLOTH[2])
	for fold: int in 3:
		canvas.rect(8 + fold * 3, 10, 1, 3 + fold % 2, CLOTH[1])
	canvas.rect(13, 16, 5, 5, CLOTH[3])
	for stitch: int in 3:
		canvas.dot(13 + stitch * 2, 15, CLOTH[0])
		canvas.dot(12, 16 + stitch * 2, CLOTH[0])
	canvas.outline()
	_sack = canvas.texture()
	return _sack


## Props over the bends of the old line and a rung ladder nobody trusts. Nothing in the way of the
## miner: this is painted over him.
static func old_line(canvas: PixelCanvas) -> void:
	var tile: int = GroundArt.TILE
	canvas.board(tile * 2 + 2, tile + 2, tile * 2 - 4, 4, GroundArt.OLD)
	canvas.post(tile * 4 - 5, tile + 4, 3, tile * 2 - 4, GroundArt.OLD)
	for rung: int in 5:
		canvas.board(tile * 3 + 2, tile * 2 + 2 + rung * 9, 18, 2, GroundArt.OLD)
	canvas.board(tile + 2, tile * 3 + 2, tile * 2 - 2, 3, GroundArt.OLD)


## Two irons and a coil of twine on the floor.
static func irons() -> ImageTexture:
	if _irons == null:
		var canvas: PixelCanvas = PixelCanvas.new(24, 16, 337)
		canvas.beam(Vector2i(2, 13), Vector2i(12, 2), 2, GroundArt.IRON)
		canvas.beam(Vector2i(6, 14), Vector2i(17, 5), 2, GroundArt.IRON)
		canvas.rect(10, 1, 5, 2, GroundArt.IRON[2])
		canvas.rect(15, 4, 5, 2, GroundArt.IRON[2])
		canvas.disc(Vector2(18.0, 11.0), 4.6, Color("b8a888"))
		canvas.disc(Vector2(18.0, 11.0), 3.2, Color("f2e8cf"))
		canvas.disc(Vector2(18.0, 11.0), 1.4, Color("5a4a34"))
		canvas.outline()
		_irons = canvas.texture()
	return _irons
