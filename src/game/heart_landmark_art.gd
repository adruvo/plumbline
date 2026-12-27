class_name HeartLandmarkArt
extends RefCounted
## The one great thing in the chamber of every heart, painted into the picture of HeartRoomArt:
## ribs, a pendulum, a fault, a shell, a magnet, two falls of lava, mushrooms. It stands behind the
## heart and beside it, never in front, and it is no wall: nothing in the rules knows of it.

const IRON: PackedColorArray = [
	Color("1c1c28"), Color("383a4c"), Color("5c6278"), Color("8c94ac"), Color("ccd6e8")
]
const BRASS: PackedColorArray = [
	Color("30200c"), Color("644416"), Color("a07428"), Color("d8ac48"), Color("fce49c")
]
const SHELL: PackedColorArray = [
	Color("3c2434"), Color("7c4c58"), Color("bc8078"), Color("e8b89c"), Color("fff0d4")
]
const POLE: PackedColorArray = [
	Color("3c0c1c"), Color("781c2c"), Color("b43438"), Color("e46050"), Color("ffa888")
]
const LAVA: PackedColorArray = [
	Color("a02c0c"), Color("dc5410"), Color("ff8c1c"), Color("ffc440"), Color("fff4a8")
]
const CAP: PackedColorArray = [
	Color("0c3834"), Color("166458"), Color("28987c"), Color("58cca0"), Color("b4f8d0")
]
const STEM: PackedColorArray = [
	Color("3c3440"), Color("6c6068"), Color("a0948c"), Color("d0c4a8"), Color("f8f0d0")
]
const FLOOR: float = 164.0


static func paint(canvas: PixelCanvas, nature: int) -> void:
	match nature:
		NatureTable.HOLLOW:
			_pendulum(canvas)
		NatureTable.FAULTED:
			_fault(canvas)
		NatureTable.DROWNED:
			_shell(canvas)
		NatureTable.IRON:
			_magnet(canvas)
		NatureTable.BURNING:
			_falls(canvas)
		NatureTable.LIVING:
			_mushrooms(canvas)


## A ball lit from the upper left, with a dark line round it.
static func _ball(
	canvas: PixelCanvas, center: Vector2, half: Vector2, ramp: PackedColorArray
) -> void:
	for y: int in range(floori(center.y - half.y) - 1, ceili(center.y + half.y) + 2):
		for x: int in range(floori(center.x - half.x) - 1, ceili(center.x + half.x) + 2):
			var off: Vector2 = (Vector2(x, y) - center) / half
			var far: float = off.length()
			if far > 1.0 + 1.4 / half.x:
				continue
			if far > 1.0:
				canvas.dot(x, y, PixelCanvas.OUTLINE)
				continue
			var tone: float = 0.62 - off.dot(Vector2(0.42, 0.5)) - far * far * 0.18
			canvas.dot(x, y, PixelCanvas.blend(ramp, tone, x, y))


## The Hollow mine: a plumb bob as large as a man on a chain, the arc it draws, and its marks.
static func _pendulum(canvas: PixelCanvas) -> void:
	var pin: Vector2 = Vector2(126, -46)
	for step: int in 150:
		var angle: float = lerpf(-0.72, 0.72, float(step) / 149.0)
		var at: Vector2 = pin + Vector2(sin(angle), cos(angle)) * 176.0
		var long: int = 7 if step % 15 == 0 else 1
		for deep: int in long:
			var mark: Vector2 = at + (at - pin).normalized() * float(deep)
			canvas.rect(int(mark.x), int(mark.y), 2, 1, IRON[3] if long > 1 else IRON[2])
	var bob: Vector2 = pin + Vector2(sin(-0.5), cos(-0.5)) * 150.0
	var way: Vector2 = (bob - pin).normalized()
	for link: int in 26:
		var at: Vector2 = pin + way * (44.0 + float(link) * 4.6)
		if at.y > bob.y - 20.0:
			break
		canvas.disc(at, 3.0, PixelCanvas.OUTLINE)
		canvas.disc(at, 2.0, IRON[3] if link % 2 == 0 else IRON[2])
		if link % 2 == 0:
			canvas.dot(int(at.x), int(at.y), PixelCanvas.OUTLINE)
	_ball(canvas, bob - way * 17.0, Vector2(7, 6), IRON)
	_ball(canvas, bob, Vector2(19, 19), BRASS)
	# The point under the ball, in the direction the chain pulls.
	var across: Vector2 = way.orthogonal()
	for y: int in range(int(bob.y), int(bob.y) + 50):
		for x: int in range(int(bob.x) - 44, int(bob.x) + 24):
			var off: Vector2 = Vector2(x, y) - bob
			var down: float = off.dot(way) - 15.0
			if down < 0.0 or down > 24.0:
				continue
			var side: float = off.dot(across) / maxf(12.0 * (1.0 - down / 24.0), 0.5)
			if absf(side) <= 1.0:
				canvas.dot(x, y, PixelCanvas.blend(BRASS, 0.5 + side * 0.36, x, y))
			elif absf(side) <= 1.3:
				canvas.dot(x, y, PixelCanvas.OUTLINE)


## The Faulted mine: the chamber itself broke. Plates of the wall stand off from each other, and
## pale light comes through the gap.
static func _fault(canvas: PixelCanvas) -> void:
	var beds: PackedColorArray = [
		Color("8c6438"), Color("5c4430"), Color("b08a54"), Color("6e5238"), Color("9c7448")
	]
	var before: Image = canvas.image.duplicate()
	for y: int in HeartRoomArt.SIZE.y:
		var crack: float = 88.0 - float(y) * 0.36 + sin(float(y) * 0.9) * 1.6
		crack += float(absi(posmod(y, 38) - 19)) * 0.8
		for x: int in HeartRoomArt.SIZE.x:
			var off: float = float(x) - crack
			var drop: int = 26 if off > 0.0 else 0
			var row: float = float(y - drop) + float(x) * 0.24 + sin(float(x) * 0.05) * 3.0
			var place: int = posmod(floori(row), 56)
			if absf(off) < 7.0:
				var glow: float = 1.0 - absf(off) / 7.0
				canvas.dot(x, y, PixelCanvas.blend(BRASS, 0.45 + glow * 0.6, x, y))
			elif absf(off) < 9.0:
				canvas.dot(x, y, PixelCanvas.OUTLINE)
			elif place < 20:
				var bed: Color = beds[posmod(floori(row / 56.0), beds.size())]
				var light: float = before.get_pixel(x, y).get_luminance() * 2.6 + 0.26
				if place == 0:
					light += 0.4
				elif place == 19:
					light *= 0.4
				canvas.dot(x, y, Color(bed * minf(light, 1.2), 1.0))


## The Drowned mine: the shell of something that lived here when all of it was sea, and weed.
static func _shell(canvas: PixelCanvas) -> void:
	for weed: int in 7:
		var x: float = 176.0 + float(weed) * 11.0
		var high: float = 60.0 + float((weed * 37) % 46)
		for step: int in int(high):
			var y: float = FLOOR - float(step)
			var sway: float = sin(float(step) * 0.11 + float(weed)) * 4.0
			var tone: float = 0.35 + 0.4 * float(step) / high
			canvas.rect(int(x + sway) - 1, int(y), 4, 1, PixelCanvas.OUTLINE)
			canvas.rect(int(x + sway), int(y), 2, 1, PixelCanvas.blend(CAP, tone, int(x), int(y)))
			if step % 9 < 4:
				var side: int = 1 if (step / 9) % 2 == 0 else -1
				canvas.rect(int(x + sway) + side * 3, int(y), 3, 1, CAP[2])
	var middle: Vector2 = Vector2(48, 84)
	for y: int in range(20, 160):
		for x: int in range(0, 116):
			var off: Vector2 = Vector2(x, y) - middle
			var far: float = off.length()
			var turn: float = fposmod(off.angle() + PI * 0.55, TAU) / TAU
			# Each turn is twice as wide as the one inside it.
			var outer: float = 30.0 * pow(2.0, turn)
			if far > outer + 1.5:
				continue
			if far > outer:
				canvas.dot(x, y, PixelCanvas.OUTLINE)
				continue
			while far < outer * 0.5 and outer > 6.0:
				outer *= 0.5
			var across: float = far / outer
			var tone: float = 0.3 + sin((across - 0.5) * PI) * 0.0 + (1.0 - across) * 0.6
			tone += 0.18 if off.x + off.y < 0.0 else -0.1
			if posmod(floori(turn * 22.0 + across * 2.0), 2) == 0:
				tone += 0.16
			canvas.dot(x, y, SHELL[0] if across > 0.94 else PixelCanvas.blend(SHELL, tone, x, y))


## The Iron mine: a horseshoe magnet that spans the chamber, and filings along its field.
static func _magnet(canvas: PixelCanvas) -> void:
	var middle: Vector2 = Vector2(126, 92)
	for ring: int in 5:
		var half: Vector2 = Vector2(22.0 + float(ring) * 13.0, 20.0 + float(ring) * 10.0)
		for step: int in 90:
			var angle: float = float(step) / 90.0 * PI
			var at: Vector2 = Vector2(126, 130) + Vector2(cos(angle), sin(angle) * 0.8) * half
			if step % 3 != 0:
				canvas.rect(int(at.x), int(at.y), 2, 1, IRON[3])
	for y: int in range(0, 146):
		for x: int in HeartRoomArt.SIZE.x:
			var off: Vector2 = Vector2(x, y) - middle
			var far: float = off.length() if off.y < 0.0 else absf(off.x)
			var across: float = (far - 58.0) / 27.0
			if across < -0.05 or across > 1.05:
				continue
			if across < 0.0 or across > 1.0 or y >= 144:
				canvas.dot(x, y, PixelCanvas.OUTLINE)
				continue
			var ramp: PackedColorArray = IRON if y > 116 else POLE
			var tone: float = 0.72 - absf(across - 0.32) * 0.8
			tone -= 0.14 if off.x > 0.0 else 0.0
			canvas.dot(x, y, ramp[0] if y in [115, 116] else PixelCanvas.blend(ramp, tone, x, y))


## The Burning mine: two falls of lava, and the black pillars they run between.
static func _falls(canvas: PixelCanvas) -> void:
	for fall: Vector3 in [Vector3(52, 13, 0), Vector3(206, 17, 2)]:
		for y: int in HeartRoomArt.SIZE.y:
			var bend: float = sin(float(y) * 0.045 + fall.z) * 5.0
			var wide: float = fall.y + float(y) * 0.05 + sin(float(y) * 0.2) * 1.2
			for x: int in range(int(fall.x + bend - wide) - 14, int(fall.x + bend + wide) + 15):
				var off: float = (float(x) - fall.x - bend) / wide
				if absf(off) <= 1.0:
					var streak: float = sin(float(x) * 1.3 + sin(float(y) * 0.06) * 3.0) * 0.16
					var tone: float = 0.86 - absf(off) * 0.62 + streak
					canvas.dot(x, y, PixelCanvas.blend(LAVA, tone, x, y))
				else:
					var past: float = (absf(off) - 1.0) * wide
					var edge: float = 9.0 + float(posmod(y / 9 * 5, 7)) - past
					if edge > 0.0:
						var lit: float = 0.7 - past * 0.12
						canvas.dot(x, y, PixelCanvas.blend(_pillar(), lit, x, y))
	for x: int in range(8, 244):
		var high: int = 4 + roundi(sin(float(x) * 0.2) * 1.5)
		for y: int in high:
			var tone: float = 0.4 + 0.12 * float(y)
			canvas.dot(x, 160 - y, PixelCanvas.blend(LAVA, tone, x, y))


static func _pillar() -> PackedColorArray:
	return [Color("140c14"), Color("2a1820"), Color("4a2828"), Color("88401c"), Color("e08030")]


## The Living mine: mushrooms as high as houses, open like ears.
static func _mushrooms(canvas: PixelCanvas) -> void:
	for plant: Vector4 in [
		Vector4(216, 74, 34, 5),
		Vector4(16, 112, 24, 3),
		Vector4(54, 54, 46, 8),
		Vector4(184, 124, 18, 3)
	]:
		var top: Vector2 = Vector2(plant.x, plant.y)
		for y: int in range(int(top.y), int(FLOOR)):
			var down: float = float(y) - top.y
			var wide: float = plant.w + down * 0.04
			var bend: float = sin(down * 0.03) * 5.0
			for x: int in range(-ceili(wide) - 1, ceili(wide) + 2):
				var spot: int = int(top.x + bend) + x
				var tone: float = 0.55 - float(x) / wide * 0.4
				var is_in: bool = absf(float(x)) <= wide
				canvas.dot(
					spot,
					y,
					PixelCanvas.blend(STEM, tone, spot, y) if is_in else PixelCanvas.OUTLINE
				)
		_cap(canvas, top, plant.z)


static func _cap(canvas: PixelCanvas, top: Vector2, half: float) -> void:
	for y: int in range(int(-half * 0.75) - 1, int(half * 0.34) + 2):
		for x: int in range(-int(half) - 1, int(half) + 2):
			var over: bool = y <= 0
			var tall: float = half * (0.72 if over else 0.30)
			var far: float = Vector2(float(x) / half, float(y) / tall).length()
			var spot: Vector2i = Vector2i(int(top.x) + x, int(top.y) + y)
			if far > 1.0 + 1.3 / half:
				continue
			var color: Color = PixelCanvas.OUTLINE
			if far <= 1.0 and over:
				var tone: float = 0.6 - float(x) / half * 0.34 - float(y) / tall * 0.2 - far * 0.2
				color = PixelCanvas.blend(CAP, tone, spot.x, spot.y)
				if posmod(x * 5 + y * 7, 47) < 5 and far < 0.86:
					color = CAP[4]
			elif far <= 1.0:
				# The gills shine from below.
				var gill: bool = posmod(roundi(float(x) * (1.0 + float(y) * 0.02)), 4) == 0
				color = STEM[1] if gill else STEM[4].lerp(CAP[4], 0.5)
			canvas.dot(spot.x, spot.y, color)
