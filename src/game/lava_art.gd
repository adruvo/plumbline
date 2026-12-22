class_name LavaArt
extends RefCounted
## Liquid rock on the pixel grid: dark plates that drift on a bright flow. Four frames,
## painted once, that join left to right and top to bottom.

const SIDE: int = 28
const FRAMES: int = 4
const FRAMES_PER_SECOND: float = 2.6
const RAMP: PackedStringArray = ["6e1a0c", "a52c0d", "e2560f", "ff8a1e", "ffc24a", "fff0a8"]

static var _frames: Array[ImageTexture] = []


static func frame(clock: float, shift: int) -> ImageTexture:
	if _frames.is_empty():
		for number: int in FRAMES:
			_frames.append(_paint(number))
	var at: int = 0 if Juice.reduced_motion else int(clock * FRAMES_PER_SECOND)
	return _frames[posmod(at + shift, FRAMES)]


static func _paint(number: int) -> ImageTexture:
	var canvas: PixelCanvas = PixelCanvas.new(SIDE, SIDE)
	var ramp: PackedColorArray = PackedColorArray()
	for tone: String in RAMP:
		ramp.append(Color(tone))
	var turn: float = float(number) / float(FRAMES) * TAU
	for y: int in SIDE:
		for x: int in SIDE:
			var u: float = float(x) / float(SIDE) * TAU
			var v: float = float(y) / float(SIDE) * TAU
			# Waves with whole periods on the tile, so it joins its neighbours.
			var plate: float = sin(u + sin(v * 2.0 + turn) * 0.9) + sin(v * 2.0 - u + cos(u) * 1.3)
			plate += 0.7 * sin(u * 2.0 + v + turn)
			var seam: float = absf(plate) / 1.7
			var heat: float = clampf(1.0 - seam, 0.0, 1.0)
			canvas.dot(x, y, PixelCanvas.blend(ramp, 0.12 + heat * heat * 0.86, x, y))
	return canvas.texture()
