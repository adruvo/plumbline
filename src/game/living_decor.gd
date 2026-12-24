class_name LivingDecor
extends RefCounted
## Things on the wall and on the floor of the hollows in the beds of the Living Rock, three for
## each bed that has none of its own yet: bones, gills that hang, nerves that branch, combs that
## drip. The muscle keeps what BackDecor paints for the layer. Static functions on a TileAtlas.

const SIDE: int = TileAtlas.CELL
const BONE: PackedColorArray = [Color("4f4a50"), Color("a59c8e"), Color("e6dcc0")]
const GILL: PackedColorArray = [Color("14474c"), Color("3fa08c"), Color("a8f0cc")]
const NERVE: PackedColorArray = [Color("3a3f8c"), Color("7f8cf0"), Color("dfe6ff")]
const WAX: PackedColorArray = [Color("5a3a10"), Color("936722"), Color("c4984a")]


## first: the cell of the first picture of the old bone.
static func paint(atlas: TileAtlas, first: int, rng: RandomNumberGenerator) -> void:
	_ribs(atlas, first)
	_skull(atlas, first + 1)
	_teeth(atlas, first + 2, rng)
	_fans(atlas, first + 3)
	_polyps(atlas, first + 4, rng)
	_bubbles(atlas, first + 5, rng)
	_tree(atlas, first + 6, rng, false)
	_tree(atlas, first + 7, rng, true)
	_star(atlas, first + 8)
	_cells(atlas, first + 9)
	BackDecor.drips(atlas, first + 10, rng, WAX[0], WAX[1], 0.35)
	_stalks(atlas, first + 11, rng)


static func _put(
	atlas: TileAtlas, cell: int, x: int, y: int, tone: Color, glow: float = 0.0
) -> void:
	atlas.put_glow(cell, Vector2i(x, y), tone, glow)


static func _ribs(atlas: TileAtlas, cell: int) -> void:
	for y: int in range(1, SIDE - 1):
		_put(atlas, cell, 13, y, BONE[2 if y % 5 < 3 else 0])
		_put(atlas, cell, 14, y, BONE[1])
	for rib: int in 5:
		for step: int in 11:
			var drop: int = roundi(float(step * step) * 0.06)
			for side: int in [-1, 1]:
				var x: int = 13 + side * (step + 1)
				_put(atlas, cell, x, 3 + rib * 5 + drop, BONE[2] if step < 8 else BONE[1])
				_put(atlas, cell, x, 4 + rib * 5 + drop, BONE[0])


static func _skull(atlas: TileAtlas, cell: int) -> void:
	for y: int in range(11, SIDE):
		for x: int in range(5, 24):
			var far: float = Vector2(float(x) - 14.0, (float(y) - 19.0) * 1.1).length()
			if far > 9.0 or (y > 24 and x % 3 == 0):
				continue
			var tone: Color = BONE[2] if x + y < 30 else BONE[1]
			var socket: bool = absf(absf(float(x) - 14.0) - 4.0) < 2.1 and absi(y - 19) < 3
			if socket or (absi(x - 14) < 1 and y > 21 and y < 24):
				tone = Color("17131a")
			_put(atlas, cell, x, y, tone)


static func _teeth(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for tooth: int in 5:
		var tall: int = rng.randi_range(6, 13)
		for y: int in tall:
			var half: int = roundi(2.6 * (1.0 - float(y) / float(tall)))
			for x: int in range(-half, half + 1):
				_put(atlas, cell, 3 + tooth * 5 + x, y, BONE[2] if x < 0 else BONE[1])


## Fans of gill, one over the other.
static func _fans(atlas: TileAtlas, cell: int) -> void:
	for fan: Vector3i in [Vector3i(14, 25, 12), Vector3i(8, 16, 8), Vector3i(21, 14, 7)]:
		for y: int in range(-fan.z, 1):
			for x: int in range(-fan.z, fan.z + 1):
				var way: Vector2 = Vector2(x, y)
				if way.length() > float(fan.z):
					continue
				var blade: int = posmod(roundi(way.angle() * 11.0), 3)
				var tone: Color = GILL[0] if blade == 0 else GILL[1]
				if way.length() > float(fan.z) - 1.4:
					tone = GILL[2]
				_put(atlas, cell, fan.x + x, fan.y + y, tone, 0.3 if tone == GILL[2] else 0.0)


static func _polyps(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for polyp: int in 5:
		var tall: int = rng.randi_range(6, 16)
		var x: int = 3 + polyp * 5
		for y: int in tall:
			var sway: int = roundi(sin(float(y) * 0.35 + float(polyp)) * 1.2)
			_put(atlas, cell, x + sway, SIDE - 1 - y, GILL[1])
			_put(atlas, cell, x + sway + 1, SIDE - 1 - y, GILL[0])
		for arm: int in range(-2, 3):
			_put(atlas, cell, x + arm, SIDE - 2 - tall - absi(arm) % 2, GILL[2], 0.6)


static func _bubbles(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for bubble: int in 7:
		var at: Vector2 = Vector2(rng.randf_range(4.0, 24.0), rng.randf_range(4.0, 24.0))
		var reach: float = rng.randf_range(1.6, 3.8)
		for y: int in range(-4, 5):
			for x: int in range(-4, 5):
				var far: float = Vector2(x, y).length()
				if far <= reach and far > reach - 1.2:
					_put(atlas, cell, roundi(at.x) + x, roundi(at.y) + y, GILL[1], 0.15)
		_put(atlas, cell, roundi(at.x - reach * 0.4), roundi(at.y - reach * 0.4), GILL[2], 0.6)


## A nerve that branches as it goes, up from the floor or down from the ceiling.
static func _tree(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator, hangs: bool) -> void:
	var tips: Array[Vector3] = [Vector3(13.5, 0.0, PI * 0.5)]
	for step: int in 25:
		var next: Array[Vector3] = []
		for tip: Vector3 in tips:
			var turn: float = tip.z + rng.randf_range(-0.3, 0.3)
			var at: Vector3 = Vector3(tip.x + cos(turn), tip.y + maxf(sin(turn), 0.35), turn)
			var y: int = roundi(at.y) if hangs else SIDE - 1 - roundi(at.y)
			var bead: bool = rng.randf() < 0.12
			_put(atlas, cell, roundi(at.x), y, NERVE[2 if bead else 1], 0.9 if bead else 0.4)
			_put(atlas, cell, roundi(at.x) + 1, y, NERVE[0], 0.1)
			next.append(at)
			if step % 7 == 5 and next.size() < 7:
				next.append(Vector3(at.x, at.y, turn + (0.8 if rng.randf() < 0.5 else -0.8)))
		tips = next


static func _star(atlas: TileAtlas, cell: int) -> void:
	for arm: int in 7:
		var turn: float = float(arm) * TAU / 7.0 + 0.3
		for step: int in range(3, 13):
			var bend: float = turn + sin(float(step) * 0.5 + float(arm)) * 0.16
			var at: Vector2 = Vector2(13.5, 13.5) + Vector2.from_angle(bend) * float(step)
			_put(atlas, cell, roundi(at.x), roundi(at.y), NERVE[1], 0.45)
	for y: int in range(-3, 4):
		for x: int in range(-3, 4):
			if absi(x) + absi(y) < 5:
				var core: bool = absi(x) + absi(y) < 2
				_put(atlas, cell, 13 + x, 13 + y, NERVE[2 if core else 1], 1.0 if core else 0.6)


## Six-sided cells, some of them full.
static func _cells(atlas: TileAtlas, cell: int) -> void:
	var middles: Array[Vector2] = []
	for row: int in range(-1, 2):
		for column: int in range(-1, 2):
			if row == 0 or column < 1:
				var shift: float = 4.5 if row != 0 else 0.0
				middles.append(Vector2(14.0 + float(column) * 9.0 + shift, 14.0 + float(row) * 8.0))
	for y: int in SIDE:
		for x: int in SIDE:
			var at: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
			var near: int = 0
			var second: float = 99.0
			for number: int in range(1, middles.size()):
				if at.distance_to(middles[number]) < at.distance_to(middles[near]):
					second = at.distance_to(middles[near])
					near = number
				else:
					second = minf(second, at.distance_to(middles[number]))
			var far: float = at.distance_to(middles[near])
			if far > 5.4:
				continue
			if second - far < 1.8 or far > 4.3:
				_put(atlas, cell, x, y, WAX[1])
			elif near % 3 == 0:
				_put(atlas, cell, x, y, WAX[2] if y < int(middles[near].y) else WAX[1], 0.3)
			else:
				_put(atlas, cell, x, y, WAX[0])


static func _stalks(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for stalk: int in 4:
		var tall: int = rng.randi_range(8, 19)
		var x: int = 4 + stalk * 7
		for y: int in tall:
			var half: int = 2 if y < 3 else 1
			for wide: int in range(-half, half):
				_put(atlas, cell, x + wide, SIDE - 1 - y, WAX[1] if wide < 0 else WAX[0])
		for y: int in 4:
			for wide: int in range(-2, 2):
				_put(atlas, cell, x + wide, SIDE - 1 - tall - y, WAX[2] if y > 1 else WAX[1], 0.5)
