class_name JourneyForgeArt
extends RefCounted
## The places of the Burning mine: walls of basalt with fire in their seams, a pot on its hook,
## moulds of sand, the long anvil and the plug of stone. See JourneyForgePlay.

enum {
	POT = JourneyArt.Piece.FIRST,
	HATCH,
	LEVER,
	MOULD_KEY,
	MOULD_BRIDGE,
	FORM,
	CAST_FORM,
	BRIGHT,
	DARK,
	TONGUE,
	BELLOWS,
	LADLE,
	LUMP,
	ANVIL,
	PLUG,
	INGOT,
	TROUGH,
	CRACKED,
	KEY,
	BRIDGE
}

const CRACK: PackedFloat32Array = [0.0, 2.0, 4.0, 2.0, -1.0, -3.0, -1.0, 1.0]
const BASALT: PackedColorArray = [
	Color("120e14"), Color("261e28"), Color("40323c"), Color("5e4a50"), Color("8a7068")
]
const FROST: PackedColorArray = [
	Color("10141e"), Color("222c3c"), Color("3a4a5c"), Color("5a6e7e"), Color("8ca0a8")
]
const BRICK: PackedColorArray = [
	Color("1c0e10"), Color("3c1c1a"), Color("622e24"), Color("8a4834"), Color("b87450")
]
const SAND: PackedColorArray = [
	Color("2c1e14"), Color("54402a"), Color("846a44"), Color("b49864"), Color("dcc890")
]
const IRON: PackedColorArray = HeartLandmarkArt.IRON
const BRASS: PackedColorArray = HeartLandmarkArt.BRASS
const LAVA: PackedColorArray = HeartLandmarkArt.LAVA
const T: int = JourneyArt.TILE


static func paint() -> Array[Image]:
	return [
		_mould_place(),
		_cold_place(),
		_chain_place(),
		_foundry(),
		_pot(),
		JourneyArt.hatch(),
		_lever(),
		_mould(true),
		_mould(false),
		_form(false),
		_form(true),
		_lump(LAVA),
		_lump(BASALT),
		_tongue(),
		_bellows(),
		_ladle(),
		_ore(),
		_anvil(),
		_plug(),
		_ingot(),
		_trough(),
		_cracked(),
		_piece(true),
		_piece(false)
	]


## Fire that shows through the seams of a wall.
static func _seams(canvas: PixelCanvas, many: int, ramp: PackedColorArray) -> void:
	var size: Vector2i = canvas.image.get_size()
	for seam: int in many:
		var at: Vector2 = Vector2(
			canvas.rng.randf_range(0.0, float(size.x)), canvas.rng.randf_range(0.0, float(size.y))
		)
		var way: float = canvas.rng.randf_range(0.0, TAU)
		for step: int in canvas.rng.randi_range(24, 70):
			way += canvas.rng.randf_range(-0.5, 0.5)
			at += Vector2.from_angle(way)
			var heat: float = sin(float(step) * 0.1) * 0.5 + 0.3
			canvas.rect(int(at.x) - 1, int(at.y), 3, 2, BASALT[0])
			canvas.dot(int(at.x), int(at.y), PixelCanvas.blend(ramp, heat, int(at.x), int(at.y)))


## Light from below, as of a fire under the floor.
static func _warm(canvas: PixelCanvas, from: float, strength: float) -> void:
	var size: Vector2i = canvas.image.get_size()
	for y: int in range(int(float(size.y) * from), size.y):
		var share: float = inverse_lerp(float(size.y) * from, float(size.y), float(y))
		for x: int in size.x:
			if share * strength > PixelCanvas.threshold(x, y) * 0.9:
				var under: Color = canvas.image.get_pixel(x, y)
				canvas.dot(x, y, under.lerp(LAVA[0], 0.34))


## A hook in the roof with a chain, for whatever hangs there.
static func _hook(canvas: PixelCanvas, x: float, long: float) -> void:
	canvas.rect(int(x) - 9, 0, 18, 6, PixelCanvas.OUTLINE)
	canvas.rect(int(x) - 8, 0, 16, 4, IRON[2])
	JourneyArt.chain(canvas, Vector2(x, 8), Vector2(x, long), IRON)


static func _mould_place() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(17 * T, 18 * T, 71)
	JourneyArt.wall(canvas, BASALT, Vector2i(58, 36), 0.62)
	_seams(canvas, 26, LAVA)
	_warm(canvas, 0.5, 0.8)
	_hook(canvas, 5.5 * float(T), 1.2 * float(T))
	return canvas.image


static func _cold_place() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(19 * T, 18 * T, 73)
	JourneyArt.wall(canvas, FROST, Vector2i(70, 44), 0.6)
	# Lava that froze on its way down the wall.
	for run: int in 13:
		var x: int = canvas.rng.randi_range(90, 19 * T - 90)
		var long: int = canvas.rng.randi_range(40, 190)
		for y: int in long:
			var half: int = 3 if y < long - 8 else 5
			for off: int in range(-half, half + 1):
				var tone: float = 0.55 - absf(float(off) + 1.0) * 0.11
				var spot: int = x + off + roundi(sin(float(y) * 0.05 + float(run)) * 3.0)
				canvas.dot(spot, y + 20, PixelCanvas.blend(BASALT, tone, spot, y))
	_hook(canvas, 13.5 * float(T), 1.2 * float(T))
	return canvas.image


static func _chain_place() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(17 * T, 14 * T, 79)
	JourneyArt.wall(canvas, BRICK, Vector2i(30, 15), 0.62)
	for gear: Vector3 in [Vector3(330, 92, 46), Vector3(258, 60, 24), Vector3(392, 176, 30)]:
		JourneyArt.gear(canvas, Vector2(gear.x, gear.y), gear.z, int(gear.z / 3.6), BRASS)
	_hook(canvas, 6.5 * float(T), 1.2 * float(T))
	# The shaft of the chain: dark, with a fire far behind.
	canvas.rect(T, 10 * T, 15 * T, 3 * T, Color("0c080c"))
	for y: int in range(10 * T + 2, 13 * T - 2):
		for x: int in range(T + 2, 16 * T - 2):
			var down: float = float(y - 10 * T) / float(3 * T)
			canvas.dot(x, y, PixelCanvas.blend(BRICK, 0.04 + down * 0.34, x, y))
	canvas.rect(T, 13 * T - 6, 15 * T, 6, PixelCanvas.OUTLINE)
	canvas.rect(T, 13 * T - 5, 15 * T, 3, IRON[2])
	return canvas.image


## The mouth of a furnace as tall as a house, and the ladles over it.
static func _foundry() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(25 * T, 19 * T, 83)
	JourneyArt.wall(canvas, BRICK, Vector2i(44, 22), 0.52)
	var middle: Vector2 = Vector2(12.5 * float(T), 330.0)
	for y: int in range(70, 19 * T):
		for x: int in range(90, 25 * T - 90):
			var off: Vector2 = Vector2(float(x) - middle.x, minf(float(y) - middle.y, 0.0))
			var far: float = off.length() / 236.0
			if far > 1.0:
				continue
			var rim: bool = far > 0.86
			var stone: int = int(off.angle() * 9.0) if off.y < 0.0 else y / 26
			if rim:
				var joint: float = 0.18 if posmod(stone, 2) == 0 else 0.0
				canvas.dot(x, y, PixelCanvas.blend(BASALT, 0.55 + joint - (far - 0.86) * 2.0, x, y))
			elif far > 0.835:
				canvas.dot(x, y, PixelCanvas.OUTLINE)
			else:
				var up: float = clampf((float(y) - 90.0) / 420.0, 0.0, 1.0)
				var licks: float = sin(float(x) * 0.07) * sin(float(x) * 0.023 + 1.0) * 0.16
				var tone: float = up * 0.74 + licks - 0.18 - absf(off.x) / 900.0
				var fire: PackedColorArray = [
					Color("1a0a0c"), Color("3c100c"), Color("6c1e0c"), Color("a83c10"), LAVA[1]
				]
				canvas.dot(x, y, PixelCanvas.blend(fire, tone, x, y))
	for x: int in [66, 25 * T - 88]:
		JourneyArt.pillar(canvas, Rect2i(x, 30, 22, 19 * T - 70), BASALT)
	_hook(canvas, 12.5 * float(T), 2.2 * float(T))
	for side: float in [-1.0, 1.0]:
		JourneyArt.chain(
			canvas, Vector2(middle.x + side * 150.0, 0), Vector2(middle.x + side * 150.0, 84), IRON
		)
		JourneyArt.ball(canvas, Vector2(middle.x + side * 150.0, 100), Vector2(24, 20), IRON)
		canvas.rect(int(middle.x + side * 150.0) - 24, 84, 48, 8, PixelCanvas.OUTLINE)
		canvas.rect(int(middle.x + side * 150.0) - 22, 86, 44, 4, IRON[3])
	return canvas.image


## Three tiles wide: a pot of iron with a lip, full to the brim.
static func _pot() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(80, 62, 5)
	for y: int in range(10, 58):
		var down: float = float(y - 10) / 48.0
		var half: float = 34.0 * sqrt(maxf(1.0 - down * down * 0.8, 0.0))
		for x: int in range(int(40.0 - half), int(40.0 + half) + 1):
			var side: float = (float(x) - 40.0) / half
			var tone: float = 0.66 - absf(side + 0.35) * 0.55 - down * 0.18
			if y > 24 and y < 30:
				tone += 0.18
			canvas.dot(x, y, PixelCanvas.blend(IRON, tone, x, y))
	for x: int in range(3, 77):
		for y: int in range(6, 13):
			canvas.dot(x, y, IRON[4] if y == 6 else (IRON[3] if y < 10 else IRON[1]))
	for x: int in range(9, 71):
		canvas.rect(x, 2 + (x / 5) % 2, 1, 4, LAVA[3] if x % 7 > 2 else LAVA[2])
	for rivet: int in 6:
		canvas.rect(12 + rivet * 11, 26, 3, 3, BRASS[4])
	canvas.outline()
	return canvas.image


## Points to the right; it is turned round for a lever on the other wall.
static func _lever() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(38, 12, 3)
	canvas.rect(2, 4, 26, 4, IRON[3])
	canvas.rect(2, 4, 26, 1, IRON[4])
	canvas.disc(Vector2(30, 6), 4.6, HeartLandmarkArt.POLE[3])
	canvas.disc(Vector2(29, 5), 1.6, HeartLandmarkArt.POLE[4])
	canvas.outline()
	return canvas.image


## A box of sand, three tiles by three, with a hollow in it: a key, or the arch of a bridge.
static func _mould(is_key: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(3 * T, 3 * T, 7)
	canvas.rect(0, 0, 84, 84, PixelCanvas.OUTLINE)
	for y: int in range(1, 83):
		for x: int in range(1, 83):
			var rim: bool = x < 7 or x > 76 or y > 76
			var tone: float = 0.62 - float(x + y) * 0.0022 + canvas.rng.randf() * 0.12
			var ramp: PackedColorArray = IRON if rim else SAND
			canvas.dot(x, y, PixelCanvas.blend(ramp, tone, x, y))
	for y: int in range(8, 76):
		for x: int in range(8, 76):
			if is_hollow(is_key, Vector2(x, y)):
				var lit: bool = not is_hollow(is_key, Vector2(x - 2, y - 2))
				canvas.image.set_pixel(x, y, SAND[0] if lit else Color(0.0, 0.0, 0.0, 0.0))
	return canvas.image


## What the hollow of a mould looks like: only there the lava is seen.
static func is_hollow(is_key: bool, at: Vector2) -> bool:
	if not is_key:
		var off: Vector2 = at - Vector2(42, 70)
		return at.y > 16.0 and at.y < 70.0 and absf(off.x) < 32.0 and off.length() > 22.0
	var ring: float = at.distance_to(Vector2(42, 26))
	var stem: bool = absf(at.x - 42.0) < 6.0 and at.y > 30.0 and at.y < 72.0
	var tooth: bool = at.x > 42.0 and at.x < 62.0 and at.y > 52.0 and int(at.y) % 14 > 4
	return (ring < 17.0 and ring > 7.0) or stem or (tooth and at.y < 72.0)


## What comes out of a mould, grey: the heat colors it.
static func _piece(is_key: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(3 * T, 3 * T, 7)
	for y: int in range(8, 76):
		for x: int in range(8, 76):
			if not is_hollow(is_key, Vector2(x, y)):
				continue
			var lit: bool = not is_hollow(is_key, Vector2(x - 2, y - 2))
			var dark: bool = not is_hollow(is_key, Vector2(x + 3, y + 3))
			var tone: float = 1.0 if lit else (0.68 if dark else 0.84)
			canvas.dot(x, y, Color(tone, tone, tone))
	canvas.outline()
	return canvas.image


## A form with a piece broken out of its side and the crack down to its foot.
static func _cracked() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(56, 46, 3)
	for y: int in range(12, 42):
		var half: float = 26.0 - float(y - 12) * 0.26
		var split: float = 30.0 + CRACK[(y / 3) % 8]
		for x: int in range(int(28.0 - half), int(28.0 + half)):
			var wide: float = maxf(9.0 - float(y - 12) * 0.5, 1.6)
			if absf(float(x) - split) < wide:
				continue
			var tone: float = 0.42 - absf(float(x) - 20.0) * 0.012
			canvas.dot(x, y, PixelCanvas.blend(IRON, tone, x, y))
	canvas.rect(6, 12, 14, 9, BASALT[0])
	canvas.rect(1, 9, 18, 4, IRON[3])
	canvas.rect(42, 9, 13, 4, IRON[3])
	canvas.outline()
	return canvas.image


## A mould on the chain, empty or with what was poured into it.
static func _form(is_cast: bool) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(56, 46, 3)
	for y: int in range(12, 42):
		var half: float = 26.0 - float(y - 12) * 0.26
		for x: int in range(int(28.0 - half), int(28.0 + half)):
			var tone: float = 0.6 - absf(float(x) - 20.0) * 0.014
			canvas.dot(x, y, PixelCanvas.blend(IRON, tone, x, y))
	canvas.rect(6, 12, 44, 9, LAVA[2] if is_cast else BASALT[0])
	if is_cast:
		canvas.rect(6, 12, 44, 3, LAVA[4])
	canvas.rect(1, 9, 54, 4, IRON[4])
	canvas.outline()
	return canvas.image


static func _lump(ramp: PackedColorArray) -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(28, 26, 9)
	JourneyArt.ball(canvas, Vector2(13, 13), Vector2(10, 9), ramp)
	if ramp == BASALT:
		for crack: int in 3:
			canvas.rect(8 + crack * 4, 9 + crack * 3, 4, 1, LAVA[0])
	return canvas.image


## A plate of iron on a pin, it leans to the right: what falls onto it slides off there.
static func _tongue() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(76, 44, 3)
	for x: int in range(6, 70):
		var y: int = 6 + x * 26 / 70
		canvas.rect(x, y, 1, 6, IRON[2])
		canvas.rect(x, y, 1, 2, IRON[4])
	canvas.disc(Vector2(38, 24), 6.5, PixelCanvas.OUTLINE)
	canvas.disc(Vector2(38, 24), 5.0, BRASS[3])
	canvas.outline()
	return canvas.image


## It blows to the left, where the pot is.
static func _bellows() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(70, 48, 3)
	for x: int in range(16, 64):
		var half: int = 5 + (x - 16) * 15 / 48
		for y: int in range(24 - half, 24 + half):
			var fold: float = 0.2 if (x + y / 9) % 9 < 3 else 0.0
			canvas.dot(x, y, PixelCanvas.blend(BRICK, 0.72 - fold - float(y) * 0.007, x, y))
	for side: int in [-1, 1]:
		for x: int in range(14, 66):
			var y: int = 24 + side * (6 + (x - 14) * 15 / 52)
			canvas.rect(x, y - 1, 1, 4, JourneyArt.TIMBER[2 if side < 0 else 1])
	canvas.rect(2, 21, 16, 6, BRASS[3])
	canvas.rect(2, 21, 16, 2, BRASS[4])
	canvas.outline()
	return canvas.image


static func _ladle() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(34, 26, 3)
	for y: int in range(9, 23):
		var half: int = 13 - (y - 9) * (y - 9) / 20
		canvas.rect(17 - half, y, half * 2, 1, IRON[2 if y > 14 else 3])
	canvas.rect(3, 7, 28, 3, IRON[4])
	canvas.outline()
	return canvas.image


## A lump of ore that is still warm.
static func _ore() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(28, 24, 5)
	JourneyArt.ball(canvas, Vector2(13, 13), Vector2(11, 8), BASALT)
	for grain: Vector2i in [Vector2i(8, 9), Vector2i(14, 7), Vector2i(17, 13), Vector2i(10, 15)]:
		canvas.rect(grain.x, grain.y, 5, 4, BRASS[3])
		canvas.rect(grain.x, grain.y, 3, 2, BRASS[4])
	return canvas.image


## Eleven tiles long, with the casting on it.
static func _anvil() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(11 * T, 22, 3)
	canvas.rect(0, 8, 11 * T, 14, PixelCanvas.OUTLINE)
	canvas.board(1, 9, 11 * T - 2, 12, [IRON[1], IRON[2], IRON[4]])
	canvas.rect(6, 1, 11 * T - 12, 9, PixelCanvas.OUTLINE)
	canvas.board(7, 2, 11 * T - 14, 7, [BRICK[1], BRICK[2], BRICK[4]])
	return canvas.image


## A plug of stone, three tiles wide: it was made to stop a hole and floats on what it stopped.
static func _plug() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(88, 40, 3)
	for y: int in range(3, 38):
		var half: float = 41.0 - maxf(float(y) - 14.0, 0.0) * 0.5
		for x: int in range(int(44.0 - half), int(44.0 + half)):
			var tone: float = 0.74 - float(y) * 0.014 - absf(float(x) - 34.0) * 0.005
			if (x + (y / 13) * 14) % 29 == 0 or y % 13 == 0:
				tone -= 0.26
			canvas.dot(x, y, PixelCanvas.blend(FROST, tone, x, y))
	canvas.rect(5, 3, 78, 3, FROST[4])
	canvas.outline()
	return canvas.image


## White, so that it takes the color of its heat.
static func _ingot() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(40, 26, 3)
	for y: int in range(5, 22):
		var half: float = 12.0 + float(y - 5) * 0.4
		for x: int in range(int(20.0 - half), int(20.0 + half)):
			var tone: float = 1.0 if y < 8 else (0.86 if x < 26 else 0.7)
			canvas.dot(x, y, Color(tone, tone, tone))
	canvas.outline()
	return canvas.image


static func _trough() -> Image:
	var canvas: PixelCanvas = PixelCanvas.new(84, 32, 3)
	canvas.rect(3, 6, 78, 24, IRON[2])
	canvas.rect(3, 6, 78, 3, IRON[4])
	canvas.rect(8, 9, 68, 16, JourneyLocksArt.COPPER[0])
	canvas.rect(8, 11, 68, 14, Color("2c7c94"))
	canvas.rect(8, 11, 68, 2, Color("a4ecf4"))
	canvas.outline()
	return canvas.image
