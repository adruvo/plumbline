class_name TouchArt
extends RefCounted
## The touch controls as things from the mine, painted once on the same pixel grid as the
## world: a steering wheel of old boards with a brass rim, a cable drum, iron lids.

## Canvas units per painted pixel, the same as a pixel of the world on a phone.
const ART: float = 4.0
const BRASS: PackedColorArray = [Color("5a3d18"), Color("9a6d2a"), Color("d6a445"), Color("ffe08a")]
const IRON: PackedColorArray = [Color("15181d"), Color("272d35"), Color("3d4652"), Color("5f6b7a")]
const WOOD: PackedColorArray = [Color("20150f"), Color("3a2619"), Color("5a3d26"), Color("7a5634")]

static var _cache: Dictionary[StringName, ImageTexture] = {}


static func pad(side: int) -> ImageTexture:
	return _kept(&"pad", side, _paint_pad)


static func knob(side: int) -> ImageTexture:
	return _kept(&"knob", side, _paint_knob)


static func lid(side: int) -> ImageTexture:
	return _kept(&"lid", side, _paint_lid)


## The drum from its side, without the cable on it: see wheel for what turns.
static func drum(side: int) -> ImageTexture:
	return _kept(&"drum", side, _paint_drum)


static func _kept(id: StringName, side: int, painter: Callable) -> ImageTexture:
	var key: StringName = &"%s_%d" % [id, side]
	if not _cache.has(key):
		var canvas: PixelCanvas = PixelCanvas.new(side, side, side)
		painter.call(canvas, side)
		_cache[key] = canvas.texture()
	return _cache[key]


## Calls paint(x, y, distance from the rim inwards, light 0..1) for every pixel of a disc.
static func _disc(side: int, paint: Callable) -> void:
	var middle: float = float(side) * 0.5
	for y: int in side:
		for x: int in side:
			var off: Vector2 = Vector2(float(x) + 0.5 - middle, float(y) + 0.5 - middle)
			var inside: float = middle - off.length()
			if inside < 0.0:
				continue
			# Light falls from the upper left.
			var light: float = 0.5 - (off.x * 0.45 + off.y * 0.9) / float(side)
			paint.call(x, y, inside, light)


## A ring of metal: light on its outer upper edge and on its inner lower one.
static func _rim(
	canvas: PixelCanvas, x: int, y: int, inside: float, light: float, width: float
) -> bool:
	if inside < 1.0:
		canvas.dot(x, y, Color(PixelCanvas.OUTLINE, 0.9))
		return true
	if inside > width + 1.0:
		return false
	var round_off: float = 1.0 - absf((inside - 1.0) / width * 2.0 - 1.0)
	var across: float = light if inside < width * 0.5 + 1.0 else 1.0 - light
	canvas.dot(x, y, PixelCanvas.blend(BRASS, across * 0.75 + round_off * 0.25, x, y))
	return true


static func _paint_pad(canvas: PixelCanvas, side: int) -> void:
	var middle: float = float(side) * 0.5
	_disc(
		side,
		func(x: int, y: int, inside: float, light: float) -> void:
			if _rim(canvas, x, y, inside, light, 4.0):
				return
			if inside < 6.0:
				canvas.dot(x, y, Color(0.03, 0.02, 0.02, 0.9))
				return
			# Boards with gaps between them.
			var plank: int = y / 9
			var tone: float = 0.3 + 0.16 * sin(float(plank) * 2.3)
			tone += 0.14 * sin(float(x) * 0.31 + float(plank) * 4.0 + sin(float(y) * 1.7) * 0.5)
			var color: Color = PixelCanvas.blend(WOOD, tone, x, y)
			if y % 9 == 0:
				color = WOOD[0]
			elif y % 9 == 1:
				color = color.lightened(0.07)
			canvas.dot(x, y, Color(color, 0.86))
	)
	# Rivets between the four ways.
	for corner: int in 4:
		var at: Vector2 = Vector2.from_angle(TAU * (0.125 + 0.25 * float(corner)))
		at = at * (middle - 3.5) + Vector2(middle, middle)
		canvas.rect(int(at.x) - 1, int(at.y) - 1, 3, 3, BRASS[0])
		canvas.rect(int(at.x) - 1, int(at.y) - 1, 2, 2, BRASS[3])


static func _paint_knob(canvas: PixelCanvas, side: int) -> void:
	var middle: float = float(side) * 0.5
	_disc(
		side,
		func(x: int, y: int, inside: float, light: float) -> void:
			if inside < 1.0:
				canvas.dot(x, y, PixelCanvas.OUTLINE)
			elif inside < 3.0:
				canvas.dot(x, y, PixelCanvas.blend(BRASS, light, x, y))
			else:
				# A leather cap, sunk in the middle where the thumb lies.
				var sunk: float = inside / middle
				var shade: float = lerpf(light, 1.0 - light, sunk) * 0.7 + 0.2
				canvas.dot(x, y, PixelCanvas.blend(WOOD, shade, x, y))
	)


static func _paint_lid(canvas: PixelCanvas, side: int) -> void:
	_disc(
		side,
		func(x: int, y: int, inside: float, light: float) -> void:
			if _rim(canvas, x, y, inside, light, 2.0):
				return
			var tone: float = light * 0.55 + (0.12 if inside < 4.5 else 0.0)
			canvas.dot(x, y, Color(PixelCanvas.blend(IRON, tone, x, y), 0.9))
	)


static func _paint_drum(canvas: PixelCanvas, side: int) -> void:
	_disc(
		side,
		func(x: int, y: int, inside: float, light: float) -> void:
			if _rim(canvas, x, y, inside, light, 3.0):
				return
			canvas.dot(x, y, Color(PixelCanvas.blend(IRON, light * 0.4, x, y), 0.92))
	)
