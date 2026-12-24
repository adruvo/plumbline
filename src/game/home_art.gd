class_name HomeArt
extends RefCounted
## The pictures of what the player has had built in the yard, see HomeTable, and of the small
## things that come and go with the weather. Painted once with YardArt. HomePainter puts them
## in their places.

## What a bed bears, one after the other.
enum Crop { CABBAGE, SUNFLOWER, PUMPKIN }

const WOOD: PackedColorArray = SurfaceArt.WOOD
const OLD: PackedColorArray = SurfaceArt.WOOD_OLD
const IRON: PackedColorArray = SurfaceArt.IRON
const STONE: PackedColorArray = SurfaceArt.STONE
const GLASS: PackedColorArray = SurfaceArt.GLASS
const BRASS: PackedColorArray = YardArt.BRASS
const PLASTER: PackedColorArray = [Color("6d5a63"), Color("b09a90"), Color("dccbb4")]
const LEAF: PackedColorArray = [Color("1f3a2c"), Color("3d6b3c"), Color("7ba250")]
const SOIL: PackedColorArray = [Color("24161a"), Color("43291f"), Color("6b4430")]
const SAILS: int = 59
const SAIL_FRAMES: int = 8
const MILL: Vector2i = Vector2i(38, 70)
const TOWER: Vector2i = Vector2i(28, 90)
const DOME: Vector2i = Vector2i(54, 62)
const BALLOON: Vector2i = Vector2i(36, 50)
const TREE: Vector2i = Vector2i(38, 46)
const BED: Vector2i = Vector2i(34, 22)

var mill: ImageTexture
var sails: Array[ImageTexture] = []
var tower: ImageTexture
var dome: ImageTexture
## The dome with its slit open and the tube out, for the nights.
var open_dome: ImageTexture
var balloon: ImageTexture
## Bare, in leaf, in flower and with fruit, see HomePainter.
var trees: Array[ImageTexture] = []
## By crop, then by how far it has grown.
var beds: Array[Array] = []
var hearth: ImageTexture
var log_seat: ImageTexture
var plaques: Array[ImageTexture] = []
var snowman: ImageTexture


func _init() -> void:
	mill = _mill()
	for step: int in SAIL_FRAMES:
		sails.append(_sails(float(step) / float(SAIL_FRAMES) * PI * 0.5))
	tower = _tower()
	dome = _dome(false)
	open_dome = _dome(true)
	balloon = _balloon()
	for state: int in 4:
		trees.append(_tree(state))
	for crop: int in Crop.size():
		var row: Array[ImageTexture] = []
		for stage: int in HomeTable.GROWS.size() + 1:
			row.append(_bed(crop as Crop, stage))
		beds.append(row)
	hearth = _hearth()
	log_seat = _log_seat()
	for hunter: int in 5:
		plaques.append(_plaque(hunter))
	snowman = _snowman()


## A round tower of plaster, wider at the foot, under a wooden cap. The sails are apart.
func _mill() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(MILL.x, MILL.y, 61)
	var middle: int = MILL.x / 2
	for y: int in range(17, MILL.y - 1):
		var half: int = 9 + (y - 17) / 8
		for x: int in range(-half, half + 1):
			var light: float = 0.62 - float(x) / float(half) * 0.45
			canvas.dot(middle + x, y, PixelCanvas.blend(PLASTER, light, x + 40, y))
		if y % 13 == 0:
			canvas.rect(middle - half + 3, y, 5, 1, PLASTER[0])
			canvas.rect(middle + half - 8, y + 5, 4, 1, PLASTER[0])
	for row: int in 13:
		var half: int = 3 + row * 2 / 3 + (row / 10)
		canvas.rect(middle - half, 5 + row, half * 2 + 1, 1, SurfaceArt.WOOD_RED[1])
		canvas.rect(middle - half, 5 + row, half / 2 + 1, 1, SurfaceArt.WOOD_RED[2])
	canvas.rect(middle - 11, 17, 23, 2, WOOD[0])
	for window: Vector2i in [Vector2i(middle - 2, 30), Vector2i(middle + 3, 45)]:
		canvas.rect(window.x - 1, window.y - 1, 6, 8, WOOD[0])
		canvas.rect(window.x, window.y, 4, 6, GLASS[1])
		canvas.rect(window.x, window.y, 2, 2, GLASS[2])
	canvas.rect(middle - 5, MILL.y - 15, 9, 14, WOOD[0])
	canvas.post(middle - 4, MILL.y - 14, 7, 13, OLD)
	return YardArt.done(canvas)


## Four arms with canvas on one side of each, turned by an angle.
func _sails(angle: float) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(SAILS, SAILS)
	var middle: Vector2 = Vector2(SAILS / 2, SAILS / 2)
	for y: int in SAILS:
		for x: int in SAILS:
			var off: Vector2 = Vector2(x, y) - middle
			var far: float = off.length()
			if far > 27.5:
				continue
			var turned: float = fposmod(off.angle() - angle, PI * 0.5)
			var along: float = far * cos(turned)
			var aside: float = far * sin(turned)
			if turned > PI * 0.25:
				along = far * cos(turned - PI * 0.5)
				aside = far * sin(turned - PI * 0.5)
			if absf(aside) <= 0.8:
				canvas.dot(x, y, WOOD[1] if off.x + off.y > 0.0 else WOOD[2])
			elif aside > 0.8 and aside < 6.4 and along > 7.0 and along < 26.5:
				var rib: bool = int(along) % 5 == 2 or aside > 5.4
				canvas.dot(x, y, Color("8a6a52") if rib else Color("e9dcc0"))
	canvas.disc(middle, 2.4, IRON[1])
	canvas.disc(middle, 1.2, IRON[2])
	canvas.outline()
	return canvas.texture()


## A slender tower of brick with a slate hat. The hands of its clock are drawn by HomePainter.
func _tower() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(TOWER.x, TOWER.y, 63)
	var middle: int = TOWER.x / 2
	var brick: PackedColorArray = YardArt.BRICK
	for row: int in 22:
		var y: int = 22 + row * 3
		for stone: int in 5:
			var tone: Color = brick[1].lerp(brick[canvas.rng.randi_range(0, 2)], 0.4)
			var from: int = 4 + stone * 5 - (row % 2) * 2
			canvas.rect(maxi(from, 4), y, mini(4, 24 - from), 2, tone)
		canvas.rect(4, y + 2, 20, 1, brick[0])
	for side: int in [3, 22]:
		for row: int in 11:
			canvas.rect(side, 22 + row * 6, 3, 4, STONE[2] if side == 3 else STONE[1])
			canvas.rect(side, 26 + row * 6, 3, 2, STONE[1] if side == 3 else STONE[0])
	for row: int in 17:
		var half: int = 1 + row * 2 / 3
		canvas.rect(middle - half, 3 + row, half * 2, 1, YardArt.SLATE[1])
		canvas.rect(middle - half, 3 + row, maxi(half / 2, 1), 1, YardArt.SLATE[2])
	canvas.rect(middle - 1, 0, 1, 4, BRASS[2])
	canvas.rect(1, 20, 26, 3, STONE[1])
	canvas.rect(1, 20, 26, 1, STONE[2])
	canvas.disc(Vector2(13.5, 32.5), 8.4, BRASS[0])
	canvas.disc(Vector2(13.5, 32.5), 7.4, BRASS[1])
	canvas.disc(Vector2(13.5, 32.5), 6.3, Color("fff0cc"))
	for mark: int in 4:
		var at: Vector2 = Vector2(13.5, 32.5) + Vector2.from_angle(PI * 0.5 * float(mark)) * 5.4
		canvas.dot(int(at.x), int(at.y), OLD[0])
	# The bell under its arch.
	canvas.rect(9, 45, 10, 11, Color("1d1420"))
	canvas.rect(10, 44, 8, 1, Color("1d1420"))
	canvas.rect(12, 47, 4, 3, BRASS[1])
	canvas.rect(11, 50, 6, 3, BRASS[1])
	canvas.rect(11, 50, 2, 3, BRASS[2])
	canvas.rect(10, 53, 8, 1, BRASS[0])
	return YardArt.done(canvas)


## The dome of the scholar on a round house of stone.
func _dome(is_open: bool) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(DOME.x, DOME.y, 65)
	var middle: Vector2 = Vector2(float(DOME.x) * 0.5 - 0.5, 33.0)
	for y: int in range(34, DOME.y - 1):
		for x: int in range(-19, 20):
			var light: float = 0.6 - float(x) / 19.0 * 0.45
			var tone: Color = PixelCanvas.blend(PLASTER, light, x + 40, y)
			if (y - 34) % 6 == 5 or (x + 40 + ((y - 34) / 6 % 2) * 4) % 9 == 0:
				tone = tone.darkened(0.12)
			canvas.dot(int(middle.x) + x, y, tone)
	var copper: PackedColorArray = [Color("1f4a48"), Color("3f8378"), Color("8cc4a8")]
	for y: int in range(9, 35):
		for x: int in DOME.x:
			var off: Vector2 = Vector2(x, y) - middle
			if off.length() > 23.0:
				continue
			var light: float = 0.55 - (off.x + off.y * 0.7) / 34.0
			var tone: Color = PixelCanvas.blend(copper, light, x, y)
			if absi(int(off.x)) % 8 == 7:
				tone = tone.darkened(0.2)
			canvas.dot(x, y, tone)
	canvas.rect(3, 34, DOME.x - 6, 3, STONE[2])
	canvas.rect(3, 36, DOME.x - 6, 1, STONE[0])
	for window: int in [11, 38]:
		canvas.rect(window - 1, 42, 7, 10, WOOD[0])
		canvas.rect(window, 43, 5, 8, GLASS[1])
		canvas.rect(window, 43, 5, 3, GLASS[2])
	canvas.rect(22, 44, 11, 17, WOOD[0])
	canvas.post(23, 45, 9, 16, OLD)
	if is_open:
		canvas.beam(
			Vector2i(20, 12),
			Vector2i(26, 33),
			9,
			[Color("120d18"), Color("1a1424"), Color("120d18")]
		)
		canvas.beam(Vector2i(12, 2), Vector2i(24, 24), 6, BRASS)
		canvas.rect(10, 1, 9, 3, BRASS[2])
	else:
		canvas.beam(Vector2i(21, 11), Vector2i(26, 33), 1, copper)
	return YardArt.done(canvas)


## Stripes of red and cream over a basket. It is moored behind the house.
func _balloon() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(BALLOON.x, BALLOON.y, 67)
	var red: PackedColorArray = [Color("6e2030"), Color("c8433c"), Color("f08a62")]
	var cream: PackedColorArray = [Color("8c6a58"), Color("e8cfa2"), Color("fff2cf")]
	var middle: float = 17.5
	for y: int in range(1, 37):
		var half: float = sqrt(maxf(1.0 - pow((float(y) - 16.0) / 16.0, 2.0), 0.0)) * 16.0
		if y > 22:
			half = lerpf(14.8, 4.0, float(y - 22) / 14.0)
		for x: int in BALLOON.x:
			var off: float = float(x) - middle
			if absf(off) > half:
				continue
			var turn: float = asin(clampf(off / maxf(half, 1.0), -1.0, 1.0))
			var ramp: PackedColorArray = red if posmod(floori(turn / 0.45 + 0.5), 2) == 0 else cream
			var light: float = 0.62 - off / 32.0 - float(y - 10) / 60.0
			canvas.dot(x, y, PixelCanvas.blend(ramp, light, x, y))
	canvas.rect(12, 36, 12, 2, BRASS[1])
	for x: int in [13, 22]:
		canvas.rect(x, 38, 1, 4, OLD[2])
	canvas.board(12, 42, 12, 6, WOOD)
	canvas.rect(11, 41, 14, 2, WOOD[2])
	return YardArt.done(canvas)


## 0 bare, 1 in leaf, 2 in flower, 3 full of apples.
func _tree(state: int) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(TREE.x, TREE.y, 69)
	canvas.beam(Vector2i(18, 45), Vector2i(17, 24), 4, OLD)
	for branch: Vector2i in [
		Vector2i(7, 14), Vector2i(12, 7), Vector2i(20, 5), Vector2i(27, 9), Vector2i(31, 17)
	]:
		canvas.beam(Vector2i(18, 27), branch, 2, OLD)
	if state > 0:
		var tones: PackedColorArray = LEAF
		if state == 2:
			tones = [Color("a85a78"), Color("eea2b4"), Color("ffe2e2")]
		var lumps: PackedVector3Array = [
			Vector3(9, 18, 7.5),
			Vector3(28, 19, 7.5),
			Vector3(18, 21, 8.0),
			Vector3(13, 11, 7.5),
			Vector3(24, 11, 7.5),
			Vector3(18, 7, 5.5)
		]
		for y: int in 32:
			for x: int in TREE.x:
				var light: float = -1.0
				for lump: Vector3 in lumps:
					var off: Vector2 = Vector2(float(x) - lump.x, float(y) - lump.y)
					if off.length() <= lump.z:
						light = maxf(light, 0.45 - (off.x + off.y) / lump.z * 0.32)
				if light >= 0.0:
					canvas.dot(x, y, PixelCanvas.blend(tones, light, x, y))
	if state == 3:
		for apple: Vector2i in [
			Vector2i(7, 17),
			Vector2i(12, 9),
			Vector2i(17, 20),
			Vector2i(20, 12),
			Vector2i(26, 8),
			Vector2i(29, 19),
			Vector2i(23, 25),
			Vector2i(12, 24)
		]:
			canvas.rect(apple.x, apple.y, 3, 3, Color("c23a34"))
			canvas.dot(apple.x, apple.y, Color("ff9a7a"))
	return YardArt.done(canvas)


## A bed in a frame of boards. What stands in it grows from bare soil to a crop.
func _bed(crop: Crop, stage: int) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(BED.x, BED.y + 14, 71 + int(crop))
	var ground: int = BED.y + 13
	canvas.rect(2, ground - 6, BED.x - 4, 5, SOIL[1])
	canvas.rect(2, ground - 6, BED.x - 4, 1, SOIL[2])
	for plant: int in 4:
		var x: int = 6 + plant * 7
		var foot: int = ground - 6
		if stage == 0:
			canvas.rect(x - 1, foot - 1, 4, 1, SOIL[2])
			continue
		match crop:
			Crop.CABBAGE:
				var wide: int = [0, 1, 2, 3, 3][stage]
				canvas.disc(Vector2(float(x), float(foot - wide)), float(wide) + 0.3, LEAF[1])
				canvas.rect(x - wide, foot - wide - 1, wide + 1, 1, LEAF[2])
				if stage >= 3:
					canvas.disc(Vector2(float(x), float(foot - wide)), 1.6, Color("b6cc82"))
			Crop.SUNFLOWER:
				var tall: int = [0, 4, 10, 16, 20][stage] - plant % 2 * 2
				canvas.rect(x, foot - tall, 1, tall, LEAF[1])
				for leaf: int in range(3, tall - 2, 5):
					canvas.rect(x - 2 if leaf % 2 == 0 else x + 1, foot - leaf, 2, 1, LEAF[2])
				if stage >= 3:
					canvas.disc(Vector2(float(x), float(foot - tall)), 3.0, Color("f0b22e"))
					canvas.disc(Vector2(float(x), float(foot - tall)), 1.3, Color("5a3018"))
			Crop.PUMPKIN:
				canvas.rect(x - 3, foot - 1, 7, 1, LEAF[1])
				canvas.rect(x - 2, foot - 2, 2, 1, LEAF[2])
				if stage >= 2 and plant % 2 == 0:
					var big: float = [0.0, 0.0, 1.4, 2.6, 3.7][stage]
					var spot: Vector2 = Vector2(float(x + 3), float(foot) - big)
					canvas.disc(spot, big, Color("d2701f") if stage > 2 else Color("8a9a3a"))
					canvas.rect(
						int(spot.x) - 1, int(spot.y - big) + 1, 1, int(big), Color("ffb052")
					)
					canvas.rect(int(spot.x), int(spot.y - big) - 1, 1, 2, LEAF[1])
	canvas.board(1, ground - 4, BED.x - 2, 4, WOOD)
	for x: int in [1, BED.x - 4]:
		canvas.post(x, ground - 7, 3, 7, WOOD)
	return YardArt.done(canvas)


## Stones in a ring with logs on them. The flames are drawn by HomePainter.
func _hearth() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(28, 12, 75)
	canvas.beam(Vector2i(6, 7), Vector2i(20, 3), 3, OLD)
	canvas.beam(Vector2i(7, 3), Vector2i(21, 7), 3, WOOD)
	for stone: int in 6:
		var tone: Color = STONE[1].lerp(STONE[canvas.rng.randi_range(0, 2)], 0.4)
		canvas.rect(1 + stone * 4 + stone / 3, 7, 4, 4, tone)
		canvas.rect(1 + stone * 4 + stone / 3, 7, 4, 1, STONE[2])
	return YardArt.done(canvas)


func _log_seat() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(26, 11, 77)
	canvas.board(1, 2, 22, 8, OLD)
	canvas.disc(Vector2(21.0, 5.5), 3.6, WOOD[2])
	canvas.disc(Vector2(21.0, 5.5), 1.8, WOOD[1])
	return YardArt.done(canvas)


## The hunters he got away from, cut out of wood: mole, eel, salamander, crab and warden.
func _plaque(hunter: int) -> ImageTexture:
	var rows: Array[PackedStringArray] = [
		PackedStringArray([".aaaa..", "aabbaa.", "abkbbap", "aabbaa.", ".p..p.."]),
		PackedStringArray([".aa....", "akba...", ".aaa.a.", "..ababa", "...a.a."]),
		PackedStringArray(["aa.....", "kbaa..a", "aabbaba", ".p.p.a.", "......."]),
		PackedStringArray(["p.....p", "pa.a.ap", ".akbka.", ".abbba.", "p.p.p.p"]),
		PackedStringArray(["a.aaa.a", ".akbka.", ".abbba.", "..aba..", ".p...p."])
	]
	var tones: Array[Color] = [
		Color("9a7a68"), Color("4f9aa0"), Color("e0702e"), Color("b05ac0"), Color("d04a58")
	]
	var canvas: PixelCanvas = PixelCanvas.new(11, 11, 80 + hunter)
	canvas.rect(1, 1, 9, 9, WOOD[1])
	canvas.rect(1, 1, 9, 1, WOOD[2])
	canvas.rect(1, 9, 9, 1, WOOD[0])
	var inks: Dictionary[String, Color] = {
		"a": tones[hunter],
		"b": tones[hunter].lightened(0.3),
		"k": PixelCanvas.OUTLINE,
		"p": Color("f0cfa8")
	}
	YardArt.stamp(canvas, rows[hunter], inks, Vector2i(2, 3))
	return YardArt.done(canvas)


func _snowman() -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(20, 30)
	var white: Color = Color("eef3fb")
	var shade: Color = Color("b4c2dc")
	for ball: Vector3 in [Vector3(9.5, 22.0, 6.4), Vector3(9.5, 12.5, 4.6)]:
		canvas.disc(Vector2(ball.x, ball.y), ball.z, shade)
		canvas.disc(Vector2(ball.x - 1.0, ball.y - 1.0), ball.z - 1.2, white)
	canvas.rect(5, 6, 10, 2, IRON[0])
	canvas.rect(6, 1, 7, 5, IRON[0])
	canvas.rect(6, 5, 7, 1, Color("c8433c"))
	for eye: int in [7, 11]:
		canvas.dot(eye, 11, PixelCanvas.OUTLINE)
	canvas.rect(9, 13, 4, 1, Color("f08a2e"))
	canvas.rect(5, 16, 9, 2, Color("c8433c"))
	for button: int in 2:
		canvas.dot(9, 21 + button * 3, PixelCanvas.OUTLINE)
	return YardArt.done(canvas)
