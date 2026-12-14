class_name PixelCanvas
extends RefCounted
## A small picture painted in code, pixel by pixel, on the same grid as the tiles and the
## miner. Shared by the surface and the heart. Painting is done once, the picture is kept.

## Ordered dither, so two colors blend in a pattern and never in a smooth smear.
const BAYER: PackedInt32Array = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const OUTLINE: Color = Color("120b14")

var image: Image
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(width: int, height: int, seed_value: int = 1) -> void:
	image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	rng.seed = seed_value


func texture() -> ImageTexture:
	return ImageTexture.create_from_image(image)


## 0..1, the threshold of the dither pattern at a pixel.
static func threshold(x: int, y: int) -> float:
	return (float(BAYER[posmod(y, 4) * 4 + posmod(x, 4)]) + 0.5) / 16.0


## The color at a place (0..1) of a ramp, dithered between its neighbours.
static func blend(ramp: PackedColorArray, at: float, x: int, y: int) -> Color:
	var place: float = clampf(at, 0.0, 1.0) * float(ramp.size() - 1)
	var low: int = int(place)
	if place - float(low) > threshold(x, y):
		low += 1
	return ramp[mini(low, ramp.size() - 1)]


func dot(x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < image.get_width() and y < image.get_height():
		image.set_pixel(x, y, color)


func filled(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
		return false
	return image.get_pixel(x, y).a > 0.5


func rect(x: int, y: int, width: int, height: int, color: Color) -> void:
	image.fill_rect(Rect2i(x, y, width, height), color)


## A board with a lit upper edge, a dark lower one and a grain. ramp: dark, body, light.
func board(x: int, y: int, width: int, height: int, ramp: PackedColorArray) -> void:
	var tone: Color = ramp[1].lerp(ramp[0], rng.randf() * 0.35)
	rect(x, y, width, height, tone)
	rect(x, y, width, 1, ramp[2].lerp(tone, 0.35))
	rect(x, y + height - 1, width, 1, ramp[0])
	for streak: int in maxi(width * height / 40, 1):
		var long: int = rng.randi_range(3, 9)
		var from: int = x + rng.randi_range(0, maxi(width - 2, 0))
		var row: int = y + rng.randi_range(1, maxi(height - 2, 1))
		rect(from, row, mini(long, x + width - from), 1, tone.lerp(ramp[0], 0.45))


## A standing board: light from the left.
func post(x: int, y: int, width: int, height: int, ramp: PackedColorArray) -> void:
	rect(x, y, width, height, ramp[1])
	rect(x, y, 1, height, ramp[2])
	rect(x + width - 1, y, 1, height, ramp[0])
	for knot: int in maxi(height / 9, 1):
		var row: int = y + rng.randi_range(1, maxi(height - 3, 1))
		rect(x + 1, row, maxi(width - 2, 1), 1, ramp[1].lerp(ramp[0], 0.5))


## A leaning beam between two points, width pixels wide.
func beam(from: Vector2i, to: Vector2i, width: int, ramp: PackedColorArray) -> void:
	var steps: int = maxi(absi(to.x - from.x), absi(to.y - from.y))
	var flat: bool = absi(to.x - from.x) > absi(to.y - from.y)
	for step: int in steps + 1:
		var at: Vector2 = Vector2(from).lerp(Vector2(to), float(step) / float(maxi(steps, 1)))
		var x: int = roundi(at.x)
		var y: int = roundi(at.y)
		for side: int in width:
			var tone: Color = ramp[1]
			if side == 0:
				tone = ramp[2]
			elif side == width - 1:
				tone = ramp[0]
			elif (step * 7 + side * 3) % 11 == 0:
				tone = ramp[1].lerp(ramp[0], 0.5)
			if flat:
				dot(x, y + side, tone)
			else:
				dot(x + side, y, tone)


func disc(center: Vector2, radius: float, color: Color) -> void:
	for y: int in range(floori(center.y - radius), ceili(center.y + radius) + 1):
		for x: int in range(floori(center.x - radius), ceili(center.x + radius) + 1):
			if Vector2(x, y).distance_squared_to(center) <= radius * radius:
				dot(x, y, color)


## A dark line around everything painted so far, as the miner has one.
func outline(color: Color = OUTLINE) -> void:
	var edge: Array[Vector2i] = []
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				continue
			if filled(x - 1, y) or filled(x + 1, y) or filled(x, y - 1) or filled(x, y + 1):
				edge.append(Vector2i(x, y))
	for at: Vector2i in edge:
		image.set_pixel(at.x, at.y, color)
