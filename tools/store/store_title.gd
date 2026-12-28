extends RefCounted
## The name of the game as our own letters: cut stone with a lit upper edge, and the I is a brass
## plumb bob. Letters are given in cells of a grid 10 high, so they can be painted at any size.

const NAME: String = "PLUMBLINE"
const HIGH: float = 10.0
## Width of every letter in cells.
const WIDTH: Dictionary[String, float] = {
	"P": 7.6, "L": 6.4, "U": 7.8, "M": 10.4, "B": 7.8, "I": 4.0, "N": 8.4, "E": 6.6
}
## Straight parts as x, y, width, height.
const PARTS: Dictionary[String, Array] = {
	"P":
	[Rect2(0, 0, 2.6, 10), Rect2(0, 0, 7.6, 2.3), Rect2(5, 0, 2.6, 6.4), Rect2(0, 4.3, 7.6, 2.3)],
	"L": [Rect2(0, 0, 2.6, 10), Rect2(0, 7.6, 6.4, 2.4)],
	"U": [Rect2(0, 0, 2.6, 10), Rect2(5.2, 0, 2.6, 10), Rect2(0, 7.6, 7.8, 2.4)],
	"M": [Rect2(0, 0, 2.6, 10), Rect2(7.8, 0, 2.6, 10)],
	"B":
	[
		Rect2(0, 0, 2.6, 10),
		Rect2(0, 0, 7.4, 2.1),
		Rect2(0, 3.9, 7.4, 2.1),
		Rect2(0, 7.9, 7.8, 2.1),
		Rect2(4.9, 0, 2.5, 5),
		Rect2(5.2, 4.8, 2.6, 5.2)
	],
	"N": [Rect2(0, 0, 2.6, 10), Rect2(5.8, 0, 2.6, 10)],
	"E":
	[Rect2(0, 0, 2.6, 10), Rect2(0, 0, 6.6, 2.2), Rect2(0, 3.9, 5.8, 2.1), Rect2(0, 7.8, 6.6, 2.2)]
}
## Outer corners that are cut, in cells: upper right, lower right, lower left.
const CUTS: Dictionary[String, Vector3] = {
	"P": Vector3(1.5, 0, 0), "B": Vector3(1.4, 1.4, 0), "U": Vector3(0, 1.5, 1.5)
}
const STONE: PackedColorArray = [
	Color("c98a4e"), Color("e8b878"), Color("f7ddaa"), Color("fff3d6"), Color("fffdf2")
]
const BRASS: PackedColorArray = [
	Color("7a3d18"), Color("b8661f"), Color("eb9a2f"), Color("ffcf5e"), Color("fff2b4")
]
const DARK: Color = Color("0a0710")
const SIDE: Color = Color("5a2f2a")


## How wide the name is, in cells, with this much air between two letters.
static func width(gap: float) -> float:
	var total: float = -gap
	for letter: String in NAME:
		total += WIDTH[letter] + gap
	return total


## Paints the name with its upper left corner here. cell: pixels of a cell. Returns the point where
## a cable runs into the ring of the plumb bob.
static func paint(canvas: PixelCanvas, corner: Vector2i, cell: Vector2, gap: float) -> Vector2:
	var reach: Vector2i = Vector2i(ceili(width(gap) * cell.x) + 8, ceili(13.0 * cell.y) + 8)
	var layer: PixelCanvas = PixelCanvas.new(reach.x, reach.y)
	var bob: float = 0.0
	var at: float = 0.0
	for letter: String in NAME:
		var left: float = 3.0 + at * cell.x
		if letter == "I":
			bob = left + 0.5 * WIDTH[letter] * cell.x
			_bob(layer, Vector2(bob, 3.0), cell)
		else:
			_letter(layer, letter, left, cell)
		at += WIDTH[letter] + gap
	_shade(canvas, layer, corner - Vector2i(3, 3), maxi(roundi(cell.y * 0.55), 1))
	return Vector2(corner) + Vector2(bob - 3.0, 0.0)


static func _letter(layer: PixelCanvas, letter: String, left: float, cell: Vector2) -> void:
	var from: int = floori(left)
	for y: int in roundi(HIGH * cell.y):
		for x: int in roundi(WIDTH[letter] * cell.x):
			var at: Vector2 = Vector2((float(x) + 0.5) / cell.x, (float(y) + 0.5) / cell.y)
			if not _covers(letter, at):
				continue
			var share: float = 1.0 - at.y / HIGH
			layer.dot(from + x, 3 + y, PixelCanvas.blend(STONE, 0.12 + share * 0.72, from + x, y))


static func _covers(letter: String, at: Vector2) -> bool:
	var cut: Vector3 = CUTS.get(letter, Vector3.ZERO)
	var over: float = WIDTH[letter] - at.x
	if over + at.y < cut.x or over + HIGH - at.y < cut.y or at.x + HIGH - at.y < cut.z:
		return false
	for part: Rect2 in PARTS[letter]:
		if part.has_point(at):
			return true
	if letter == "N":
		return absf(at.x - (1.3 + at.y * 0.58)) < 1.75
	if letter == "M":
		return at.y < 7.4 and absf(absf(at.x - 5.2) - (3.9 - at.y * 0.56)) < 1.6
	return false


## The plumb bob: ring, cap, body and point, a little longer than the letters.
static func _bob(layer: PixelCanvas, top: Vector2, cell: Vector2) -> void:
	for y: int in roundi(12.6 * cell.y):
		var down: float = (float(y) + 0.5) / cell.y
		var half: float = 1.9
		if down < 1.5:
			half = 0.95
		elif down < 2.6:
			half = 1.45
		elif down > 8.0:
			half = maxf(1.9 * (12.6 - down) / 4.6, 0.12)
		var groove: bool = absf(down - 2.8) < 0.3 or absf(down - 7.6) < 0.3
		for x: int in range(roundi(top.x - half * cell.x), roundi(top.x + half * cell.x)):
			var over: float = (float(x) + 0.5 - top.x) / (half * cell.x)
			var tone: float = 0.95 - absf(over + 0.35) * 0.75 - (0.45 if groove else 0.0)
			layer.dot(x, int(top.y) + y, PixelCanvas.blend(BRASS, tone, x, y))


## Puts the letters down with a lit edge, a thick dark side under them and a line around all.
static func _shade(canvas: PixelCanvas, layer: PixelCanvas, corner: Vector2i, thick: int) -> void:
	var size: Vector2i = layer.image.get_size()
	for y: int in range(-2, size.y + thick + 2):
		for x: int in range(-2, size.x + 2):
			if _near(layer, x, y, thick):
				canvas.dot(corner.x + x, corner.y + y, DARK)
	for y: int in size.y:
		for x: int in size.x:
			if layer.filled(x, y) and not layer.filled(x, y + 1):
				for down: int in range(1, thick + 1):
					if not layer.filled(x, y + down):
						canvas.dot(corner.x + x, corner.y + y + down, SIDE)
	for y: int in size.y:
		for x: int in size.x:
			if not layer.filled(x, y):
				continue
			var tone: Color = layer.image.get_pixel(x, y)
			if not layer.filled(x, y - 1):
				tone = tone.lerp(Color.WHITE, 0.75)
			elif not layer.filled(x, y + 1):
				tone = tone.darkened(0.22)
			canvas.dot(corner.x + x, corner.y + y, tone)


static func _near(layer: PixelCanvas, x: int, y: int, thick: int) -> bool:
	for down: int in range(-2, thick + 3):
		for over: int in range(-2, 3):
			if layer.filled(x + over, y - down) and absi(over) + maxi(-down, down - thick) < 4:
				return true
	return false
