class_name HouseArt
extends RefCounted
## The winch house in its layers: the walls, the roof over them, the colored boards and the
## room under the roof. On the first day it is a shack with holes in the roof and planks before
## the window; every step of the town (YardPlan.town) mends a part of it, and whoever pays for
## paint gets it in a color. Painted once with YardArt.

enum Roof { WORN, PATCHED, WHOLE }

const WOOD: PackedColorArray = SurfaceArt.WOOD
const OLD: PackedColorArray = SurfaceArt.WOOD_OLD
const IRON: PackedColorArray = SurfaceArt.IRON
const STONE: PackedColorArray = SurfaceArt.STONE
const GLASS: PackedColorArray = SurfaceArt.GLASS
## Dark, body and light of every color the roof may have, the old red first.
const PAINTS: Array[PackedColorArray] = [
	SurfaceArt.WOOD_RED,
	[Color("1d3350"), Color("38628f"), Color("74a5c9")],
	[Color("1f3a2a"), Color("41704a"), Color("82ad69")],
	[Color("35203f"), Color("654280"), Color("a077b4")],
	[Color("5a3416"), Color("a9742c"), Color("dfb25a")]
]
const SIZE: Vector2i = Vector2i(124, 104)
const LEFT: int = 14
const WIDE: int = 88
const EAVES: int = 56
const WINDOW: Rect2i = Rect2i(27, 67, 22, 17)
const DOOR: Vector2i = Vector2i(67, 65)
## The window under the roof, where somebody lives once the town is a town.
const ATTIC: Rect2i = Rect2i(45, 31, 20, 17)

var poor_walls: ImageTexture
var walls: ImageTexture
var worn_roof: ImageTexture
var patched_roof: ImageTexture
## One for every paint.
var roofs: Array[ImageTexture] = []
var trims: Array[ImageTexture] = []
var attics: Array[ImageTexture] = []


func _init() -> void:
	poor_walls = _walls(true)
	walls = _walls(false)
	worn_roof = _roof(PAINTS[0], Roof.WORN)
	patched_roof = _roof(PAINTS[0], Roof.PATCHED)
	for paint: PackedColorArray in PAINTS:
		roofs.append(_roof(paint, Roof.WHOLE))
		trims.append(_trim(paint))
		attics.append(_attic(paint))


## Boards on a stone foot, a lit window, a door and a sign with a coin on an arm of its own.
func _walls(is_poor: bool) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(SIZE.x, SIZE.y, 9)
	var floor_row: int = SIZE.y - 1
	# Chimney first, the roof covers its foot.
	for row: int in 7:
		for brick: int in 3:
			if is_poor and (row == 0 or (row == 1 and brick > 0) or (row == 3 and brick == 2)):
				continue
			var tone: Color = STONE[1].lerp(STONE[canvas.rng.randi_range(0, 2)], 0.4)
			var shift: int = 2 if row % 2 == 0 else 0
			canvas.rect(80 + brick * 5 - shift, 10 + row * 4, 4, 3, tone)
	if not is_poor:
		canvas.rect(77, 7, 18, 3, STONE[2])
		canvas.rect(77, 9, 18, 1, STONE[0])
	for row: int in 8:
		canvas.board(LEFT, EAVES + row * 5, WIDE, 5, OLD if is_poor and row % 3 == 1 else WOOD)
	for nail: int in 8:
		canvas.dot(LEFT + 8, EAVES + 2 + nail * 5, WOOD[0])
		canvas.dot(LEFT + WIDE - 9, EAVES + 2 + nail * 5, WOOD[0])
	# Shade under the roof.
	for y: int in range(EAVES, EAVES + 7):
		for x: int in range(LEFT, LEFT + WIDE):
			if 1.0 - float(y - EAVES) / 8.0 > PixelCanvas.threshold(x, y):
				canvas.dot(x, y, canvas.image.get_pixel(x, y).darkened(0.45))
	canvas.post(LEFT, EAVES, 5, 41, WOOD)
	canvas.post(LEFT + WIDE - 5, EAVES, 5, 41, WOOD)
	for x: int in range(LEFT - 2, LEFT + WIDE + 2, 7):
		var tone: Color = STONE[1].lerp(STONE[canvas.rng.randi_range(0, 2)], 0.35)
		canvas.rect(x, floor_row - 6, 6, 6, tone)
		canvas.rect(x, floor_row - 6, 6, 1, STONE[2])
		canvas.rect(x + 6, floor_row - 6, 1, 6, STONE[0])
	_window(canvas)
	_door(canvas)
	_sign(canvas, LEFT - 3, EAVES + 6)
	if is_poor:
		# Two planks before the broken half of the window, a third one over a hole in the wall.
		var at: Vector2i = WINDOW.position
		canvas.beam(at + Vector2i(8, 1), at + Vector2i(25, 5), 4, OLD)
		canvas.beam(at + Vector2i(8, 12), at + Vector2i(25, 8), 4, OLD)
		canvas.beam(Vector2i(LEFT + 78, EAVES + 14), Vector2i(LEFT + 78, EAVES + 27), 4, OLD)
	canvas.outline()
	return canvas.texture()


func _window(canvas: PixelCanvas) -> void:
	var x: int = WINDOW.position.x
	var y: int = WINDOW.position.y
	var width: int = WINDOW.size.x
	var height: int = WINDOW.size.y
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


func _door(canvas: PixelCanvas) -> void:
	var x: int = DOOR.x
	var y: int = DOOR.y
	canvas.rect(x - 2, y - 2, 22, 34, WOOD[0])
	_door_boards(canvas, OLD)
	canvas.rect(x - 4, y + 32, 26, 3, STONE[2])
	canvas.rect(x - 4, y + 34, 26, 1, STONE[0])
	# A lamp over the door.
	canvas.rect(x + 6, y - 8, 6, 2, IRON[0])
	canvas.rect(x + 7, y - 6, 4, 3, GLASS[2])


func _door_boards(canvas: PixelCanvas, ramp: PackedColorArray) -> void:
	var x: int = DOOR.x
	var y: int = DOOR.y
	for plank: int in 3:
		canvas.post(x + plank * 6, y, 6, 32, ramp)
	canvas.rect(x, y + 5, 18, 2, IRON[0])
	canvas.rect(x, y + 23, 18, 2, IRON[0])
	canvas.rect(x + 6, y + 9, 6, 6, GLASS[1])
	canvas.rect(x + 6, y + 9, 6, 1, GLASS[2])
	canvas.rect(x + 14, y + 17, 2, 2, Color("e6b94e"))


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


## Eight rows of shingles. A worn roof has holes with the dark of the loft in them, a patched
## one has boards and odd shingles where the holes were.
func _roof(ramp: PackedColorArray, state: Roof) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(SIZE.x, SIZE.y, 9)
	var x: int = LEFT - 8
	var y: int = 22
	var width: int = WIDE + 16
	var rows: int = 8
	for row: int in rows:
		var inset: int = (rows - 1 - row) * 2
		var top: int = y + row * 4 + 2
		var at: int = x + inset - (4 if row % 2 == 0 else 0)
		var number: int = 0
		while at < x + width - inset:
			var from: int = maxi(at, x + inset)
			var to: int = mini(at + 7, x + width - inset)
			number += 1
			if to > from:
				var tone: Color = ramp[1].lerp(
					ramp[canvas.rng.randi_range(0, 2)], canvas.rng.randf() * 0.5
				)
				var gone: bool = state != Roof.WHOLE and _is_hole(row, number)
				if gone and state == Roof.WORN:
					canvas.rect(from, top, to - from, 5, Color("1b1218"))
					canvas.rect(from, top + 3, to - from, 1, WOOD[0])
				else:
					if gone:
						tone = OLD[1].lerp(OLD[2], canvas.rng.randf() * 0.5)
					canvas.rect(from, top, to - from, 5, tone)
					canvas.rect(from, top, to - from, 1, ramp[2].lerp(tone, 0.3))
					canvas.rect(to - 1, top, 1, 5, ramp[0])
					canvas.rect(from, top + 4, to - from, 1, ramp[0])
			at += 8
	var ridge: int = x + (rows - 1) * 2 - 2
	canvas.rect(ridge, y, width - (rows - 1) * 4 + 4, 3, ramp[2])
	canvas.rect(ridge, y + 2, width - (rows - 1) * 4 + 4, 1, ramp[0])
	if state == Roof.WORN:
		canvas.beam(Vector2i(x + 58, y + 14), Vector2i(x + 80, y + 18), 5, OLD)
		canvas.rect(ridge + 22, y, 11, 3, Color.TRANSPARENT)
	elif state == Roof.PATCHED:
		canvas.beam(Vector2i(x + 58, y + 14), Vector2i(x + 80, y + 14), 5, OLD)
	canvas.outline()
	return canvas.texture()


static func _is_hole(row: int, number: int) -> bool:
	return (
		(row == 1 and number == 3)
		or (row == 2 and (number == 3 or number == 4))
		or (row == 4 and number == 11)
		or (row == 5 and (number == 10 or number == 11 or number == 4))
		or (row == 6 and number == 4)
	)


## Shutters beside the window and the door, in the color of the roof.
func _trim(ramp: PackedColorArray) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(SIZE.x, SIZE.y, 10)
	for x: int in [WINDOW.position.x - 9, WINDOW.end.x + 3]:
		var y: int = WINDOW.position.y - 1
		canvas.rect(x, y, 6, WINDOW.size.y + 2, PixelCanvas.OUTLINE)
		canvas.rect(x + 1, y + 1, 4, WINDOW.size.y, ramp[1])
		canvas.rect(x + 1, y + 1, 1, WINDOW.size.y, ramp[2])
		for row: int in range(y + 3, y + WINDOW.size.y, 3):
			canvas.rect(x + 2, row, 3, 1, ramp[0])
	_door_boards(canvas, ramp)
	return canvas.texture()


## A gable with a lit window in the middle of the roof.
func _attic(ramp: PackedColorArray) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(SIZE.x, SIZE.y, 12)
	var x: int = ATTIC.position.x
	var y: int = ATTIC.position.y
	canvas.rect(x + 3, y + 5, 14, 12, WOOD[1])
	canvas.rect(x + 3, y + 5, 1, 12, WOOD[2])
	canvas.rect(x + 3, y + 16, 14, 1, WOOD[0])
	canvas.rect(x + 6, y + 6, 8, 8, WOOD[0])
	canvas.rect(x + 7, y + 7, 6, 6, GLASS[1])
	canvas.rect(x + 7, y + 7, 3, 3, GLASS[2])
	canvas.rect(x + 10, y + 7, 1, 6, WOOD[1])
	for row: int in 6:
		var inset: int = 8 - row * 2
		canvas.rect(x + maxi(inset, 0), y + row, ATTIC.size.x - maxi(inset, 0) * 2, 1, ramp[1])
		canvas.rect(x + maxi(inset, 0), y + row, 3, 1, ramp[2])
	canvas.rect(x, y + 6, 3, 1, ramp[0])
	canvas.rect(x + 17, y + 6, 3, 1, ramp[0])
	canvas.outline()
	return canvas.texture()
