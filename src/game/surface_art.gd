class_name SurfaceArt
extends RefCounted
## The pictures of the world above ground: sky, mountains, clouds, the winch house, the
## headframe and the things in the yard. Painted once on the pixel grid of the tiles and
## shared by every mine. The evening sun stands low on the left, so light falls from there.

const DUSK: PackedColorArray = [
	Color("11122c"),
	Color("1d1840"),
	Color("321f52"),
	Color("54295f"),
	Color("82365f"),
	Color("b24a56"),
	Color("dc684a"),
	Color("f2954f"),
	Color("fcc66e")
]
const DAWN: PackedColorArray = [
	Color("1c2c58"),
	Color("2b4878"),
	Color("447095"),
	Color("6d98ad"),
	Color("9fbcba"),
	Color("d0d3b6"),
	Color("f0d9a2"),
	Color("fbe3ae"),
	Color("fff1cc")
]
const WOOD: PackedColorArray = [Color("3a2320"), Color("6e4630"), Color("a8754a")]
const WOOD_OLD: PackedColorArray = [Color("2a1c20"), Color("4c3430"), Color("7c5a48")]
const WOOD_RED: PackedColorArray = [Color("431c22"), Color("7c3230"), Color("b5523f")]
const IRON: PackedColorArray = [Color("343b4a"), Color("66707e"), Color("a9b4bf")]
const STONE: PackedColorArray = [Color("322c3a"), Color("564c5a"), Color("80737c")]
## The town in the evening haze: wall, lit side, roof, rim.
const TOWN: PackedColorArray = [Color("3a3050"), Color("4f4268"), Color("4a2a42"), Color("74486a")]
const GLASS: PackedColorArray = [Color("e08a3a"), Color("ffc25c"), Color("ffeaa4")]
const SKY_SIZE: Vector2i = Vector2i(32, 300)
const RANGE_SIZE: Vector2i = Vector2i(512, 120)
const FRAME_X: int = 36
const WHEEL: int = 33
const WHEEL_FRAMES: int = 6
const CLOUDS: int = 3
const TOWN_SIZE: Vector2i = Vector2i(640, 52)

static var _kept: SurfaceArt

var sky: ImageTexture
var sky_dawn: ImageTexture
var sun: ImageTexture
var ranges: Array[ImageTexture] = []
var clouds: Array[ImageTexture] = []
var hut: ImageTexture
var frame: ImageTexture
var wheels: Array[ImageTexture] = []
var cart: ImageTexture
var crates: ImageTexture
var fence: ImageTexture
var pines: Array[ImageTexture] = []
var lamp_post: ImageTexture
var town: ImageTexture
var turf: ImageTexture
var hatch: ImageTexture


static func shared() -> SurfaceArt:
	if _kept == null:
		_kept = SurfaceArt.new()
	return _kept


func _init() -> void:
	sky = _sky(DUSK)
	sky_dawn = _sky(DAWN)
	sun = _sun()
	ranges = [
		_range(11, 40.0, 60.0, Color("6a3a62"), Color("b8616a"), Color("9c4a62"), false),
		_range(23, 26.0, 40.0, Color("3c2650"), Color("7d4560"), Color("5c3058"), false),
		_range(37, 12.0, 18.0, Color("1f1a34"), Color("33284a"), Color("2a2140"), true)
	]
	for shape: int in CLOUDS:
		clouds.append(_cloud(shape))
	hut = _hut()
	frame = _frame()
	for step: int in WHEEL_FRAMES:
		wheels.append(_wheel(float(step) / float(WHEEL_FRAMES) * PI / 3.0))
	cart = _cart()
	crates = _crates()
	fence = _fence()
	pines = [_pine(3, 60), _pine(5, 44)]
	lamp_post = _lamp_post()
	town = _town()
	turf = _turf()
	hatch = _hatch()


func _sky(ramp: PackedColorArray) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(SKY_SIZE.x, SKY_SIZE.y)
	# Steps between the named colors, so the dither stays a soft grain.
	var fine: PackedColorArray = PackedColorArray()
	for step: int in (ramp.size() - 1) * 4 + 1:
		var low: int = mini(step / 4, ramp.size() - 2)
		fine.append(ramp[low].lerp(ramp[low + 1], float(step - low * 4) / 4.0))
	for y: int in SKY_SIZE.y:
		var at: float = pow(float(y) / float(SKY_SIZE.y - 30), 1.35)
		for x: int in SKY_SIZE.x:
			canvas.dot(x, y, PixelCanvas.blend(fine, at, x, y))
	return canvas.texture()


## The sun with a halo that thins out in the dither pattern.
func _sun() -> ImageTexture:
	var side: int = 150
	var canvas: PixelCanvas = PixelCanvas.new(side, side)
	var center: Vector2 = Vector2(side, side) * 0.5
	for y: int in side:
		for x: int in side:
			var far: float = Vector2(x, y).distance_to(center)
			if far <= 15.0:
				var tone: Color = Color("fff0b4") if far < 12.0 else Color("ffdd88")
				canvas.dot(x, y, tone)
				continue
			var glow: float = 1.0 - (far - 15.0) / 58.0
			if glow > 0.0 and glow * glow * 0.8 > PixelCanvas.threshold(x, y):
				canvas.dot(x, y, Color(1.0, 0.74, 0.4, 0.30 if far < 32.0 else 0.17))
	return canvas.texture()


## One chain of mountains that joins itself at both ends. The faces turned to the sun are
## lighter and the foot drowns in haze.
func _range(
	seed_value: int, low: float, rise: float, body: Color, lit: Color, haze: Color, woods: bool
) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(RANGE_SIZE.x, RANGE_SIZE.y, seed_value)
	var ridge: PackedFloat32Array = _ridge(canvas.rng, low, rise)
	var width: int = RANGE_SIZE.x
	for x: int in width:
		var top: int = RANGE_SIZE.y - roundi(ridge[x])
		for y: int in range(top, RANGE_SIZE.y):
			var deep: int = y - top
			# Walks back up the slope: a face keeps the light of the ridge above it.
			var above: int = posmod(x + int(float(deep) * 0.7), width)
			var slope: float = ridge[posmod(above + 5, width)] - ridge[posmod(above - 5, width)]
			var sunny: float = (
				clampf(slope * 0.14 + 0.25, 0.0, 1.0)
				* clampf(1.0 - float(deep) / (rise * 0.9), 0.0, 1.0)
			)
			var tone: Color = body
			if sunny > PixelCanvas.threshold(x, y):
				tone = body.lerp(lit, 0.75)
			if deep <= 1 and slope > -1.0:
				tone = lit
			var mist: float = clampf(float(deep) / (low + rise * 0.6), 0.0, 1.0)
			if mist * 0.8 > PixelCanvas.threshold(x + 2, y + 1):
				tone = tone.lerp(haze, 0.7)
			canvas.dot(x, y, tone)
	if woods:
		_plant(canvas, ridge, body, lit)
	return canvas.texture()


func _ridge(rng: RandomNumberGenerator, low: float, rise: float) -> PackedFloat32Array:
	var values: PackedFloat32Array = PackedFloat32Array()
	values.resize(RANGE_SIZE.x)
	for octave: int in 5:
		# Peaks instead of waves: straight lines between random heights.
		var knots: int = 8 << octave
		var heights: PackedFloat32Array = PackedFloat32Array()
		for knot: int in knots:
			heights.append(rng.randf())
		var share: float = rise * pow(0.46, float(octave)) * 0.62
		for x: int in RANGE_SIZE.x:
			var at: float = float(x) * float(knots) / float(RANGE_SIZE.x)
			var from: int = int(at)
			values[x] += (
				lerpf(heights[from], heights[(from + 1) % knots], at - float(from)) * share
			)
	for x: int in RANGE_SIZE.x:
		values[x] += low
	return values


## A dark row of firs on the nearest hills.
func _plant(canvas: PixelCanvas, ridge: PackedFloat32Array, body: Color, lit: Color) -> void:
	var x: int = 2
	while x < RANGE_SIZE.x - 4:
		var height: int = canvas.rng.randi_range(5, 13)
		var foot: int = RANGE_SIZE.y - roundi(ridge[x]) + 2
		for row: int in height:
			var half: int = (row * 3 / 8 + (row % 3)) / 2
			for side: int in range(-half, half + 1):
				canvas.dot(x + side, foot - height + row, lit if side == -half else body)
		x += canvas.rng.randi_range(3, 11)


## Flat clouds, lit from below by the low sun.
func _cloud(shape: int) -> ImageTexture:
	var width: int = 70 + shape * 26
	var canvas: PixelCanvas = PixelCanvas.new(width, 20, 50 + shape)
	var lumps: int = 7 + shape * 2
	for lump: int in lumps:
		var share: float = (float(lump) + 0.5) / float(lumps)
		var thick: float = sin(share * PI)
		var center: Vector2 = Vector2(share * float(width - 12) + 6.0, 15.0 - thick * 4.0)
		var reach: Vector2 = Vector2(9.0, 2.0 + thick * canvas.rng.randf_range(2.5, 5.0))
		for y: int in range(0, 17):
			for x: int in width:
				var off: Vector2 = (Vector2(x, y) - center) / reach
				if off.length_squared() > 1.0:
					continue
				var under: float = clampf((float(y) - center.y) / reach.y * 0.5 + 0.5, 0.0, 1.0)
				canvas.dot(
					x, y, Color.WHITE if under > PixelCanvas.threshold(x, y) else Color("8a7ba0")
				)
	return canvas.texture()


## The winch house: boards on a stone foot, a shingle roof, a lit window, a door and a sign
## with a coin on an arm of its own.
func _hut() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(124, 104, 9)
	var left: int = 14
	var wide: int = 88
	var floor_row: int = 103
	var eaves: int = 56
	# Chimney first, the roof covers its foot.
	for row: int in 7:
		for brick: int in 3:
			var tone: Color = STONE[1].lerp(STONE[canvas.rng.randi_range(0, 2)], 0.4)
			var shift: int = 2 if row % 2 == 0 else 0
			canvas.rect(80 + brick * 5 - shift, 10 + row * 4, 4, 3, tone)
	canvas.rect(77, 7, 18, 3, STONE[2])
	canvas.rect(77, 9, 18, 1, STONE[0])
	for row: int in 8:
		canvas.board(left, eaves + row * 5, wide, 5, WOOD)
	for nail: int in 8:
		canvas.dot(left + 8, eaves + 2 + nail * 5, WOOD[0])
		canvas.dot(left + wide - 9, eaves + 2 + nail * 5, WOOD[0])
	# Shade under the roof.
	for y: int in range(eaves, eaves + 7):
		for x: int in range(left, left + wide):
			if 1.0 - float(y - eaves) / 8.0 > PixelCanvas.threshold(x, y):
				canvas.dot(x, y, canvas.image.get_pixel(x, y).darkened(0.45))
	canvas.post(left, eaves, 5, 41, WOOD)
	canvas.post(left + wide - 5, eaves, 5, 41, WOOD)
	for x: int in range(left - 2, left + wide + 2, 7):
		var tone: Color = STONE[1].lerp(STONE[canvas.rng.randi_range(0, 2)], 0.35)
		canvas.rect(x, floor_row - 6, 6, 6, tone)
		canvas.rect(x, floor_row - 6, 6, 1, STONE[2])
		canvas.rect(x + 6, floor_row - 6, 1, 6, STONE[0])
	_roof(canvas, left - 8, 22, wide + 16, 8)
	_window(canvas, left + 13, eaves + 11, 22, 17)
	_door(canvas, left + 53, eaves + 9)
	_sign(canvas, left - 3, eaves + 6)
	canvas.outline()
	return canvas.texture()


func _roof(canvas: PixelCanvas, x: int, y: int, width: int, rows: int) -> void:
	for row: int in rows:
		var inset: int = (rows - 1 - row) * 2
		var top: int = y + row * 4 + 2
		var shift: int = 4 if row % 2 == 0 else 0
		var at: int = x + inset - shift
		while at < x + width - inset:
			var from: int = maxi(at, x + inset)
			var to: int = mini(at + 7, x + width - inset)
			if to > from:
				var tone: Color = WOOD_RED[1].lerp(
					WOOD_RED[canvas.rng.randi_range(0, 2)], canvas.rng.randf() * 0.5
				)
				canvas.rect(from, top, to - from, 5, tone)
				canvas.rect(from, top, to - from, 1, WOOD_RED[2].lerp(tone, 0.3))
				canvas.rect(to - 1, top, 1, 5, WOOD_RED[0])
				canvas.rect(from, top + 4, to - from, 1, WOOD_RED[0])
			at += 8
	var ridge: int = x + (rows - 1) * 2 - 2
	canvas.rect(ridge, y, width - (rows - 1) * 4 + 4, 3, WOOD_RED[2])
	canvas.rect(ridge, y + 2, width - (rows - 1) * 4 + 4, 1, WOOD_RED[0])


func _window(canvas: PixelCanvas, x: int, y: int, width: int, height: int) -> void:
	canvas.rect(x - 2, y - 2, width + 4, height + 4, WOOD[0])
	for row: int in height:
		for column: int in width:
			var far: float = Vector2(column - width / 2, row - height + 4).length()
			var tone: Color = PixelCanvas.blend(GLASS, 1.0 - far / 17.0, column, row)
			canvas.dot(x + column, y + row, tone)
	# The big drum stands behind the glass.
	canvas.disc(Vector2(x + 16, y + 11), 4.6, Color("a8602c"))
	canvas.disc(Vector2(x + 16, y + 11), 1.6, WOOD[0])
	canvas.rect(x + width / 2 - 1, y, 2, height, WOOD[1])
	canvas.rect(x, y + height / 2, width, 1, WOOD[1])
	canvas.rect(x - 3, y + height + 1, width + 6, 2, WOOD[2])
	canvas.rect(x - 3, y + height + 3, width + 6, 1, WOOD[0])


func _door(canvas: PixelCanvas, x: int, y: int) -> void:
	canvas.rect(x - 2, y - 2, 22, 34, WOOD[0])
	for plank: int in 3:
		canvas.post(x + plank * 6, y, 6, 32, WOOD_OLD)
	canvas.rect(x, y + 5, 18, 2, IRON[0])
	canvas.rect(x, y + 23, 18, 2, IRON[0])
	canvas.rect(x + 6, y + 9, 6, 6, GLASS[1])
	canvas.rect(x + 6, y + 9, 6, 1, GLASS[2])
	canvas.rect(x + 14, y + 17, 2, 2, Color("e6b94e"))
	canvas.rect(x - 4, y + 32, 26, 3, STONE[2])
	canvas.rect(x - 4, y + 34, 26, 1, STONE[0])
	# A lamp over the door.
	canvas.rect(x + 6, y - 8, 6, 2, IRON[0])
	canvas.rect(x + 7, y - 6, 4, 3, GLASS[2])


## Hangs on two links from an arm that is bolted to the corner of the house.
func _sign(canvas: PixelCanvas, x: int, y: int) -> void:
	canvas.rect(x - 10, y, 15, 2, IRON[1])
	canvas.rect(x - 10, y + 1, 15, 1, IRON[0])
	canvas.rect(x - 8, y + 2, 1, 3, IRON[2])
	canvas.rect(x - 1, y + 2, 1, 3, IRON[2])
	canvas.rect(x - 11, y + 5, 13, 13, WOOD[0])
	canvas.rect(x - 10, y + 6, 11, 11, WOOD[1])
	canvas.disc(Vector2(x - 5, y + 11), 4.1, Color("b87a1e"))
	canvas.disc(Vector2(x - 5, y + 11), 3.1, Color("f2b33d"))
	canvas.rect(x - 6, y + 9, 2, 4, Color("ffe9a0"))


## The headframe: a tower over the shaft, a raking leg towards the house that takes the pull,
## and the deck that carries the wheel. FRAME_X is the middle of the shaft in the picture.
func _frame() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(110, 118, 5)
	var ground: int = 117
	canvas.beam(Vector2i(FRAME_X + 26, 38), Vector2i(FRAME_X + 62, ground), 5, WOOD_OLD)
	canvas.beam(Vector2i(FRAME_X - 18, 84), Vector2i(FRAME_X + 19, 62), 3, WOOD_OLD)
	canvas.beam(Vector2i(FRAME_X + 20, 84), Vector2i(FRAME_X - 14, 62), 3, WOOD_OLD)
	canvas.beam(Vector2i(FRAME_X - 13, 58), Vector2i(FRAME_X + 20, 42), 3, WOOD_OLD)
	canvas.beam(Vector2i(FRAME_X - 11, 38), Vector2i(FRAME_X - 26, ground), 6, WOOD)
	canvas.beam(Vector2i(FRAME_X + 21, 38), Vector2i(FRAME_X + 21, ground), 6, WOOD)
	canvas.board(FRAME_X - 22, 84, 49, 4, WOOD)
	canvas.board(FRAME_X - 17, 58, 44, 4, WOOD)
	canvas.board(FRAME_X - 15, 34, 50, 5, WOOD)
	for bolt: Vector2i in [
		Vector2i(-18, 85), Vector2i(23, 85), Vector2i(-13, 59), Vector2i(23, 59), Vector2i(-9, 35)
	]:
		canvas.rect(FRAME_X + bolt.x, bolt.y, 2, 2, IRON[2])
	# Bearing of the wheel.
	canvas.beam(Vector2i(FRAME_X + 14, 22), Vector2i(FRAME_X + 6, 34), 3, IRON)
	canvas.beam(Vector2i(FRAME_X + 14, 22), Vector2i(FRAME_X + 22, 34), 3, IRON)
	for x: int in [FRAME_X - 30, FRAME_X + 18, FRAME_X + 58]:
		canvas.rect(x, ground - 4, 12, 5, STONE[1])
		canvas.rect(x, ground - 4, 12, 1, STONE[2])
		canvas.rect(x, ground, 12, 1, STONE[0])
	canvas.outline()
	return canvas.texture()


func _wheel(angle: float) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(WHEEL, WHEEL)
	var middle: Vector2 = Vector2(WHEEL / 2, WHEEL / 2)
	for y: int in WHEEL:
		for x: int in WHEEL:
			var off: Vector2 = Vector2(x, y) - middle
			var far: float = off.length()
			var sunny: bool = off.x + off.y < 0.0
			if far <= 15.0 and far > 13.2:
				canvas.dot(x, y, IRON[2] if sunny else IRON[1])
			elif far <= 13.2 and far > 11.6:
				canvas.dot(x, y, IRON[0])
			elif far <= 11.6:
				var turned: float = fposmod(off.angle() - angle, PI / 3.0)
				if minf(turned, PI / 3.0 - turned) * far < 1.0:
					canvas.dot(x, y, IRON[1] if sunny else IRON[0])
			if far <= 3.2:
				canvas.dot(x, y, IRON[2] if sunny else IRON[1])
	canvas.rect(int(middle.x), int(middle.y), 1, 1, PixelCanvas.OUTLINE)
	canvas.outline()
	return canvas.texture()


## An ore cart on a short piece of track.
func _cart() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(62, 30, 4)
	for tie: int in 8:
		canvas.rect(2 + tie * 8, 27, 4, 3, WOOD_OLD[1])
	canvas.rect(0, 26, 62, 1, IRON[2])
	canvas.rect(0, 27, 62, 1, IRON[0])
	var ores: PackedColorArray = [Color("e08a4a"), Color("ffc48a"), Color("8a4a34")]
	for lump: int in 26:
		var at: Vector2i = Vector2i(canvas.rng.randi_range(17, 43), canvas.rng.randi_range(4, 10))
		if absi(at.x - 30) > 15 - (10 - at.y):
			continue
		canvas.rect(at.x, at.y, 3, 3, ores[2])
		canvas.rect(at.x, at.y, 2, 2, ores[0])
		canvas.dot(at.x, at.y, ores[1])
	for row: int in 12:
		var inset: int = row / 4
		canvas.rect(14 + inset, 10 + row, 33 - inset * 2, 1, IRON[1])
		canvas.dot(14 + inset, 10 + row, IRON[2])
		canvas.rect(45 - inset, 10 + row, 2, 1, IRON[0])
	canvas.rect(13, 9, 35, 2, IRON[2])
	canvas.rect(13, 11, 35, 1, IRON[0])
	for rivet: int in 5:
		canvas.dot(18 + rivet * 6, 14, IRON[2])
		canvas.dot(18 + rivet * 6, 19, IRON[0])
	for x: int in [21, 40]:
		canvas.disc(Vector2(x, 23), 3.6, IRON[0])
		canvas.disc(Vector2(x, 23), 1.4, IRON[2])
	canvas.outline()
	return canvas.texture()


func _crates() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(52, 36, 8)
	for crate: int in 3:
		var x: int = [1, 19, 10][crate]
		var y: int = [18, 18, 1][crate]
		for row: int in 4:
			canvas.board(x, y + row * 4, 17, 4, WOOD)
		canvas.beam(Vector2i(x + 2, y + 12), Vector2i(x + 13, y + 2), 3, WOOD)
		canvas.post(x, y, 3, 17, WOOD)
		canvas.post(x + 14, y, 3, 17, WOOD)
		canvas.rect(x, y, 17, 2, WOOD[2])
		canvas.rect(x, y + 15, 17, 2, WOOD[0])
	# A barrel beside them.
	for x: int in 12:
		var tone: Color = WOOD_OLD[2 if x < 3 else (1 if x < 9 else 0)]
		canvas.rect(38 + x, 19, 1, 16, tone)
	for row: int in [21, 31]:
		canvas.rect(38, row, 12, 2, IRON[1])
		canvas.rect(38, row, 4, 1, IRON[2])
	canvas.outline()
	return canvas.texture()


func _fence() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(120, 20, 6)
	canvas.beam(Vector2i(1, 6), Vector2i(60, 7), 3, WOOD_OLD)
	canvas.beam(Vector2i(60, 6), Vector2i(119, 8), 3, WOOD_OLD)
	canvas.beam(Vector2i(1, 13), Vector2i(119, 12), 3, WOOD_OLD)
	for at: int in 6:
		canvas.post(2 + at * 22 + at % 2, 2 + (at * 5) % 3, 5, 18, WOOD_OLD)
	canvas.outline()
	return canvas.texture()


## A fir in front of everything: heavy boughs, light on the left.
func _pine(seed_value: int, height: int) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(44, height + 8, seed_value)
	var tones: PackedColorArray = [
		Color("142026"), Color("1f3a38"), Color("35594a"), Color("6f7a4e")
	]
	canvas.post(20, height - 4, 4, 12, WOOD_OLD)
	var tiers: int = height / 9
	for tier: int in tiers:
		var top: int = 2 + tier * 8
		var reach: float = 6.0 + float(tier) * 12.0 / float(tiers)
		for row: int in 13:
			var half: int = roundi(reach * float(row + 1) / 13.0) + canvas.rng.randi_range(-1, 1)
			for side: int in range(-half, half + 1):
				var light: float = (
					0.55 - float(side) / float(maxi(half, 1)) * 0.4 - float(row) * 0.03
				)
				if row > 9 and (side + tier) % 3 == 0:
					continue
				canvas.dot(22 + side, top + row, PixelCanvas.blend(tones, light, side + 40, row))
	canvas.outline(Color("0d1418"))
	return canvas.texture()


## The mining town behind the yard, in the blue of the evening: houses with lit windows, a
## chapel, a water tower and a smoke stack, in a row that joins itself at both ends.
func _town() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(TOWN_SIZE.x, TOWN_SIZE.y, 21)
	var ground: int = TOWN_SIZE.y
	var specials: Dictionary[int, String] = {2: "chapel", 6: "tower", 10: "stack", 14: "tower"}
	var x: int = 4
	var count: int = 0
	while x < TOWN_SIZE.x - 40:
		var kind: String = specials.get(count, "house")
		if kind == "chapel":
			x += _chapel(canvas, x, ground)
		elif kind == "tower":
			x += _water_tower(canvas, x, ground)
		elif kind == "stack":
			x += _stack(canvas, x, ground)
		else:
			x += _town_house(canvas, x, ground)
		x += canvas.rng.randi_range(1, 7)
		count += 1
	return canvas.texture()


func _town_house(canvas: PixelCanvas, x: int, ground: int) -> int:
	var wide: int = canvas.rng.randi_range(16, 28)
	var high: int = canvas.rng.randi_range(14, 26)
	var top: int = ground - high
	canvas.rect(x, top, wide, high, TOWN[0])
	canvas.rect(x, top, 2, high, TOWN[1])
	var rows: int = wide / 2 + 1
	for row: int in rows / 2 + 1:
		var inset: int = row * 2
		canvas.rect(x - 1 + inset, top - 1 - row, wide + 2 - inset * 2, 1, TOWN[2])
	canvas.rect(x - 1, top - 1, wide + 2, 1, TOWN[3])
	_lit_windows(canvas, x + 3, top + 3, wide - 6, high - 6)
	return wide


func _lit_windows(canvas: PixelCanvas, x: int, y: int, wide: int, high: int) -> void:
	for row: int in range(y, y + high - 2, 6):
		for column: int in range(x, x + wide - 2, 5):
			if canvas.rng.randf() < 0.45:
				canvas.rect(column, row, 2, 3, GLASS[0])
				canvas.dot(column, row + 1, GLASS[1])


func _chapel(canvas: PixelCanvas, x: int, ground: int) -> int:
	var top: int = ground - 16
	canvas.rect(x, top, 22, 16, TOWN[0])
	canvas.rect(x, top, 2, 16, TOWN[1])
	for row: int in 6:
		canvas.rect(x - 1 + row * 2, top - 1 - row, 24 - row * 4, 1, TOWN[2])
	# The steeple with its bell lit from inside.
	canvas.rect(x + 7, top - 22, 8, 16, TOWN[0])
	canvas.rect(x + 7, top - 22, 1, 16, TOWN[1])
	canvas.rect(x + 9, top - 18, 4, 4, GLASS[0])
	canvas.dot(x + 10, top - 17, GLASS[2])
	for row: int in 8:
		canvas.rect(x + 7 + row / 2, top - 23 - row, 8 - (row / 2) * 2, 1, TOWN[2])
	canvas.rect(x + 10, top - 34, 2, 4, TOWN[3])
	canvas.rect(x + 9, top - 33, 4, 1, TOWN[3])
	canvas.rect(x + 9, top + 6, 4, 6, GLASS[0])
	canvas.rect(x + 10, top + 7, 2, 4, GLASS[1])
	return 22


func _water_tower(canvas: PixelCanvas, x: int, ground: int) -> int:
	var bottom: int = ground - 20
	for leg: int in [1, 6, 11, 16]:
		canvas.rect(x + leg, bottom, 1, 20, TOWN[1])
	canvas.beam(Vector2i(x + 1, bottom + 2), Vector2i(x + 16, bottom + 12), 1, TOWN)
	canvas.beam(Vector2i(x + 16, bottom + 2), Vector2i(x + 1, bottom + 12), 1, TOWN)
	canvas.rect(x, bottom - 12, 18, 12, TOWN[0])
	canvas.rect(x, bottom - 12, 3, 12, TOWN[1])
	for band: int in [bottom - 10, bottom - 4]:
		canvas.rect(x, band, 18, 1, TOWN[3])
	for row: int in 6:
		canvas.rect(x - 1 + row * 2, bottom - 13 - row, 20 - row * 4, 1, TOWN[2])
	return 18


func _stack(canvas: PixelCanvas, x: int, ground: int) -> int:
	var wide: int = _town_house(canvas, x, ground)
	canvas.rect(x + wide - 8, ground - 44, 5, 30, TOWN[0])
	canvas.rect(x + wide - 8, ground - 44, 1, 30, TOWN[1])
	canvas.rect(x + wide - 9, ground - 45, 7, 2, TOWN[3])
	return wide


func _lamp_post() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(20, 52, 2)
	canvas.post(4, 4, 4, 48, WOOD_OLD)
	canvas.rect(4, 6, 12, 2, WOOD_OLD[2])
	canvas.rect(4, 8, 12, 1, WOOD_OLD[0])
	canvas.beam(Vector2i(8, 14), Vector2i(13, 9), 2, WOOD_OLD)
	canvas.rect(14, 9, 1, 3, IRON[2])
	canvas.rect(12, 12, 6, 2, IRON[1])
	canvas.rect(12, 14, 6, 6, GLASS[1])
	canvas.rect(13, 15, 3, 4, GLASS[2])
	canvas.rect(12, 20, 6, 1, IRON[0])
	canvas.outline()
	return canvas.texture()


## The grass on the first row of rock: four tiles side by side, roots hanging into the soil.
func _turf() -> ImageTexture:
	var cell: int = TileAtlas.CELL
	var canvas: PixelCanvas = PixelCanvas.new(cell * 4, 14, 12)
	var green: PackedColorArray = [
		Color("1d3128"), Color("33503a"), Color("5a7a44"), Color("a8a858")
	]
	for x: int in cell * 4:
		var deep: int = 3 + absi((x * 7919) % 13) % 3
		for row: int in deep:
			var tone: float = 0.75 - float(row) / float(deep) * 0.75
			canvas.dot(x, 6 + row, PixelCanvas.blend(green, tone, x, row))
		canvas.dot(x, 6 + deep, Color("2a1a1c"))
		var blade: int = canvas.rng.randi_range(0, 9)
		if blade < 5:
			for row: int in blade:
				canvas.dot(x, 5 - row, green[mini(1 + row, 3)])
	return canvas.texture()


## One half of the hatch over the shaft, hinged at its left end.
func _hatch() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(14, 4, 3)
	canvas.board(0, 0, 14, 4, WOOD)
	canvas.rect(0, 0, 3, 4, IRON[1])
	canvas.rect(0, 0, 3, 1, IRON[2])
	canvas.rect(9, 0, 1, 4, WOOD[0])
	return canvas.texture()
