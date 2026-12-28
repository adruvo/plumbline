extends PixelCanvas
## The canvas of the shop pictures: lamps that light rock in steps, a cable that lies on corners,
## and things of the game painted larger without soft edges. Used by tools/store/store_art.gd.

const ROCK: PackedColorArray = [
	Color("0b0a12"),
	Color("141a26"),
	Color("1c2e3c"),
	Color("28505a"),
	Color("3a8280"),
	Color("6cc0a8"),
	Color("c4f2d4")
]
const WALL: PackedColorArray = [
	Color("07070d"), Color("0e0d18"), Color("171524"), Color("221f33"), Color("332c44")
]
const STRAND: PackedColorArray = [Color("2c6f62"), Color("6fd3b4"), Color("d8ffe9")]
## How deep the light of an open edge goes into the rock, in pixels.
const RIM: int = 7


class Lamp:
	extends RefCounted
	var at: Vector2
	var reach: float
	var power: float
	var tint: Color

	func _init(place: Vector2, far: float, strength: float, color: Color) -> void:
		at = place
		reach = far
		power = strength
		tint = color

	func on(x: int, y: int) -> float:
		var share: float = 1.0 - Vector2(x, y).distance_to(at) / reach
		return power * share * share if share > 0.0 else 0.0


var lamps: Array[Lamp] = []
var wide: int
var tall: int
## 1 where there is rock.
var solid: PackedByteArray = PackedByteArray()

var _depth: PackedByteArray = PackedByteArray()


func _init(width: int, height: int, seed_value: int = 1) -> void:
	super(width, height, seed_value)
	wide = width
	tall = height
	solid.resize(width * height)


func is_solid(x: int, y: int) -> bool:
	return solid[clampi(y, 0, tall - 1) * wide + clampi(x, 0, wide - 1)] == 1


## Rock inside this outline, its edge broken up in small steps.
func rock(outline_points: PackedVector2Array, rough: float = 2.0) -> void:
	for y: int in tall:
		for x: int in wide:
			var shake: Vector2 = Vector2(
				_noise(x / 5, y / 3, 11) + _noise(x / 2, y / 2, 12) * 0.5,
				_noise(x / 4, y / 5, 13) + _noise(x / 2, y / 2, 14) * 0.5
			)
			var at: Vector2 = Vector2(x, y) + (shake - Vector2(0.75, 0.75)) * rough
			if Geometry2D.is_point_in_polygon(at, outline_points):
				solid[y * wide + x] = 1


## Everything that is rock, and the wall behind it, in the light of the lamps.
func light_up() -> void:
	_measure()
	for y: int in tall:
		for x: int in wide:
			var shine: float = 0.0
			var tint: Color = Color.BLACK
			for lamp: Lamp in lamps:
				var part: float = lamp.on(x, y)
				shine += part
				tint += lamp.tint * part
			if shine > 0.001:
				tint /= shine
			if is_solid(x, y):
				_stone(x, y, shine, tint)
			else:
				_back(x, y, shine, tint)


func _stone(x: int, y: int, shine: float, tint: Color) -> void:
	var stone: Vector3 = _cell(x, y, 11.0, 8.0, 3)
	var deep: float = float(_depth[y * wide + x]) / float(RIM)
	var tone: float = 0.17 + 0.14 * stone.z + 0.34 * (1.0 - deep) * (0.35 + shine) + 0.40 * shine
	if stone.x < 1.1:
		tone -= 0.12
	elif stone.y < 0.0:
		tone += 0.05
	if not is_solid(x, y - 1) and y > 0:
		tone += 0.16 + 0.35 * shine
	elif y + 1 < tall and not is_solid(x, y + 1):
		tone -= 0.10
	var color: Color = blend(ROCK, tone, x, y)
	image.set_pixel(x, y, color.lerp(color * tint * 1.7, clampf(shine * 0.55, 0.0, 0.6)))


func _back(x: int, y: int, shine: float, tint: Color) -> void:
	var stone: Vector3 = _cell(x, y, 19.0, 13.0, 5)
	var tone: float = 0.10 + 0.14 * stone.z + 0.70 * shine
	if stone.x < 1.0:
		tone -= 0.10
	var color: Color = blend(WALL, tone, x, y)
	color = color.lerp(color * tint * 2.4, clampf(shine * 0.8, 0.0, 0.8))
	color.a = 1.0
	image.set_pixel(x, y, color)


## Distance to the joint of the nearest two stones, side of the stone, and its own shade.
func _cell(x: int, y: int, width: float, height: float, salt: int) -> Vector3:
	var column: int = floori(float(x) / width)
	var row: int = floori(float(y) / height)
	var first: float = INF
	var second: float = INF
	var shade: float = 0.0
	var side: float = 0.0
	for down: int in range(-1, 2):
		for over: int in range(-1, 2):
			var a: int = column + over
			var b: int = row + down
			var middle: Vector2 = Vector2(
				(float(a) + 0.15 + 0.7 * _noise(a, b, salt)) * width,
				(float(b) + 0.15 + 0.7 * _noise(a, b, salt + 1)) * height
			)
			var away: Vector2 = Vector2(x, y) - middle
			var far: float = Vector2(away.x, away.y * width / height).length()
			if far < first:
				second = first
				first = far
				shade = _noise(a, b, salt + 2)
				side = away.x + away.y
			elif far < second:
				second = far
	return Vector3(second - first, side, shade)


static func _noise(x: int, y: int, salt: int) -> float:
	var mixed: int = (x * 374761393 + y * 668265263 + salt * 2147483647) & 0x7fffffff
	mixed = ((mixed ^ (mixed >> 13)) * 1274126177) & 0x7fffffff
	return float((mixed ^ (mixed >> 16)) & 0xffff) / 65535.0


## How far every stone pixel is from the open, up to RIM.
func _measure() -> void:
	_depth.resize(wide * tall)
	for at: int in wide * tall:
		_depth[at] = RIM if solid[at] == 1 else 0
	for turn: int in 2:
		for step: int in wide * tall:
			var at: int = step if turn == 0 else wide * tall - 1 - step
			var x: int = at % wide
			var y: int = at / wide
			var least: int = _depth[at]
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var there: Vector2i = Vector2i(x, y) + way
				if there.x >= 0 and there.y >= 0 and there.x < wide and there.y < tall:
					least = mini(least, _depth[there.y * wide + there.x] + 1)
			_depth[at] = least


## Two strands around each other with a dark line on both sides. half: half its width.
func cable(points: PackedVector2Array, half: float, ramp: PackedColorArray = STRAND) -> void:
	for pass_number: int in 2:
		var run: float = 0.0
		for at: int in points.size() - 1:
			var way: Vector2 = points[at + 1] - points[at]
			var long: float = way.length()
			var side: Vector2 = way.normalized().orthogonal()
			for step: int in ceili(long * 2.0) + 1:
				var along: float = minf(float(step) * 0.5, long)
				var middle: Vector2 = points[at] + way.normalized() * along
				if pass_number == 0:
					disc(middle, half + 1.2, OUTLINE)
					continue
				for over: int in ceili(half * 4.0) + 1:
					var off: float = -half + float(over) * 0.5
					if off > half:
						break
					var spin: float = fposmod(
						(run + along) / (half * 3.4) + off / (half * 4.0), 1.0
					)
					var tone: Color = (
						ramp[2] if spin < 0.36 else (ramp[1] if spin < 0.72 else ramp[0])
					)
					var spot: Vector2 = middle + side * off
					dot(roundi(spot.x), roundi(spot.y), tone)
			run += long


## A picture twice as large without soft edges and without stairs (the old 2x rule: a corner
## takes the color of its two neighbours when they agree).
static func grown(small: Image) -> Image:
	var width: int = small.get_width()
	var height: int = small.get_height()
	var large: Image = Image.create_empty(width * 2, height * 2, false, Image.FORMAT_RGBA8)
	for y: int in height:
		for x: int in width:
			var here: Color = small.get_pixel(x, y)
			var up: Color = small.get_pixel(x, maxi(y - 1, 0))
			var down: Color = small.get_pixel(x, mini(y + 1, height - 1))
			var left: Color = small.get_pixel(maxi(x - 1, 0), y)
			var right: Color = small.get_pixel(mini(x + 1, width - 1), y)
			var four: Array[Color] = [here, here, here, here]
			if up != down and left != right:
				four[0] = left if left == up else here
				four[1] = right if up == right else here
				four[2] = left if left == down else here
				four[3] = right if down == right else here
			for part: int in 4:
				large.set_pixel(x * 2 + part % 2, y * 2 + part / 2, four[part])
	return large


func put(picture: Image, corner: Vector2i) -> void:
	var from: Image = picture
	if from.get_format() != Image.FORMAT_RGBA8:
		from = from.duplicate()
		from.convert(Image.FORMAT_RGBA8)
	image.blend_rect(from, Rect2i(Vector2i.ZERO, from.get_size()), corner)


## Light in the air, in steps: it only makes brighter what is there.
func glow(center: Vector2, reach: float, tint: Color, power: float) -> void:
	for y: int in range(maxi(int(center.y - reach), 0), mini(int(center.y + reach) + 1, tall)):
		for x: int in range(maxi(int(center.x - reach), 0), mini(int(center.x + reach) + 1, wide)):
			var share: float = 1.0 - Vector2(x, y).distance_to(center) / reach
			if share <= 0.0:
				continue
			var step: float = floorf(share * share * power * 6.0 + threshold(x, y)) / 6.0
			_add(x, y, tint, step)


## The beam of a head lamp from a point, half: half its angle.
func beam_of_light(from: Vector2, way: Vector2, half: float, reach: float, power: float) -> void:
	for y: int in tall:
		for x: int in wide:
			var off: Vector2 = Vector2(x, y) - from
			var far: float = off.length()
			if far > reach or far < 2.0:
				continue
			var share: float = 1.0 - absf(way.angle_to(off)) / half
			if share <= 0.0:
				continue
			var step: float = minf(share * 2.0, 1.0) * (1.0 - far / reach) * power
			_add(x, y, Color("ffdf9a"), floorf(step * 6.0 + threshold(x, y)) / 6.0)


func _add(x: int, y: int, tint: Color, step: float) -> void:
	if step <= 0.0:
		return
	var here: Color = image.get_pixel(x, y)
	var lit: Color = here + tint * step
	image.set_pixel(x, y, Color(minf(lit.r, 1.0), minf(lit.g, 1.0), minf(lit.b, 1.0)))


## Sparks that fly from a point.
func sparks(from: Vector2, way: Vector2, count: int, reach: float) -> void:
	for spark: int in count:
		var turn: float = rng.randf_range(-1.0, 1.0)
		var line: Vector2 = way.rotated(turn * 1.1) * reach * rng.randf_range(0.35, 1.0)
		var at: Vector2 = from + line
		var tail: Vector2 = line.normalized() * rng.randf_range(2.0, 5.0)
		var hot: Color = Color("fff6c8") if absf(turn) < 0.45 else Color("ffb23e")
		for step: int in 6:
			var place: Vector2 = at - tail * float(step) / 5.0
			dot(roundi(place.x), roundi(place.y), hot if step < 3 else Color("e2622a"))


## A cluster of crystals that grows this way.
func crystals(at: Vector2, way: Vector2, size: float, ramp: PackedColorArray) -> void:
	for blade: int in 5:
		var lean: float = (float(blade) - 2.0) * 0.36 + rng.randf_range(-0.1, 0.1)
		var long: float = size * (1.0 - absf(float(blade) - 2.0) * 0.2)
		var tip: Vector2 = at + way.rotated(lean) * long
		var side: Vector2 = way.rotated(lean).orthogonal() * maxf(size * 0.13, 1.3)
		var base: Vector2 = at + way.orthogonal() * (float(blade) - 2.0) * size * 0.16
		var neck: Vector2 = base.lerp(tip, 0.7)
		_facet(PackedVector2Array([base - side, neck - side, tip, base]), ramp[2])
		_facet(PackedVector2Array([base + side, neck + side, tip, base]), ramp[1])
		for step: int in 12:
			var place: Vector2 = (base - side).lerp(neck - side, float(step) / 11.0)
			dot(roundi(place.x), roundi(place.y), ramp[3])


func _facet(points: PackedVector2Array, color: Color) -> void:
	var box: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		box = box.expand(point)
	for y: int in range(floori(box.position.y), ceili(box.end.y) + 1):
		for x: int in range(floori(box.position.x), ceili(box.end.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(x, y) + Vector2(0.01, 0.01), points):
				dot(x, y, color)
