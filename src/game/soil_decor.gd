class_name SoilDecor
extends RefCounted
## Things on the wall and on the floor of the tunnels in the beds over the Kiln, three for each
## bed that has a wall of its own (BackDecor.set_of): shards and shells, fish of an old sea,
## ferns, mushrooms and glow-worms. Static functions on a TileAtlas, like BackDecor.

const SIDE: int = TileAtlas.CELL
const MUSHROOM: PackedColorArray = [Color("2c7f86"), Color("58d6c4"), Color("d6fff0")]
const WORM: Color = Color("8dfff0")
const VINE: PackedColorArray = [Color("1d4a2c"), Color("3f8a3f"), Color("8fd05a")]
const SHELL: PackedColorArray = [Color("8c6a5a"), Color("e0b49a"), Color("fff0dc")]
const CHALK: PackedColorArray = [Color("6d7488"), Color("b8bccb"), Color("eef0f6")]
const MALACHITE: PackedColorArray = [Color("0f4a34"), Color("1f8a5a"), Color("6fe0a0")]
const VIOLET: PackedColorArray = [Color("4a2a86"), Color("9a64e0"), Color("e6ccff")]
const RUST: PackedColorArray = [Color("5a2014"), Color("b0482a"), Color("ff9a5a")]


## first: the cell of the first picture of the clay.
static func paint(atlas: TileAtlas, first: int, rng: RandomNumberGenerator) -> void:
	_jar(atlas, first)
	BackDecor.roots(atlas, first + 1, rng, Color("4a2418"), Color("9a6a44"))
	_ferns(atlas, first + 2, rng, VINE)
	_shells(atlas, first + 3)
	_trickle(atlas, first + 4, rng)
	_ribs(atlas, first + 5)
	_ammonite(atlas, first + 6)
	_fish(atlas, first + 7)
	BackDecor.drips(atlas, first + 8, rng, CHALK[0], CHALK[2], 0.0)
	_fern_print(atlas, first + 9)
	BackDecor.lantern(atlas, first + 10)
	_coal_heap(atlas, first + 11, rng)
	_mushrooms(atlas, first + 12, rng)
	_vines(atlas, first + 13, rng)
	_ferns(atlas, first + 14, rng, [Color("14524a"), Color("2f9a6a"), Color("b6ff9a")])
	BackDecor.cracks(atlas, first + 15, rng, RUST[2], 3, 0.35)
	BackDecor.drips(atlas, first + 16, rng, RUST[0], RUST[1], 0.0)
	_spikes(atlas, first + 17, rng, RUST, 0.12, false)
	_rings(atlas, first + 18)
	_glowworms(atlas, first + 19, rng)
	_spikes(atlas, first + 20, rng, MALACHITE, 0.3, false)
	_spikes(atlas, first + 21, rng, VIOLET, 0.5, false)
	_spikes(atlas, first + 22, rng, VIOLET, 0.45, true)
	_stars(atlas, first + 23, rng)


static func _put(
	atlas: TileAtlas, cell: int, x: int, y: int, tone: Color, glow: float = 0.0
) -> void:
	atlas.put_glow(cell, Vector2i(x, y), tone, glow)


## A broken jar that looks out of the clay.
static func _jar(atlas: TileAtlas, cell: int) -> void:
	var widths: PackedInt32Array = [5, 5, 3, 3, 5, 7, 8, 9, 9, 9, 8, 7, 5]
	for row: int in widths.size():
		var half: int = widths[row]
		for x: int in range(-half, half):
			# A piece is out of its side.
			if x > half - row / 2 and row > 5:
				continue
			var light: float = float(half - x) / float(half * 2)
			var tone: Color = Color("7a3a24").lerp(Color("e8a070"), light * light)
			if row == 0 or x == -half:
				tone = Color("f4c496")
			if row == 7 or row == 9:
				tone = Color("38465e")
			_put(atlas, cell, 14 + x, 9 + row, tone)


static func _ferns(
	atlas: TileAtlas, cell: int, rng: RandomNumberGenerator, ramp: PackedColorArray
) -> void:
	for frond: int in 5:
		var lean: float = float(frond - 2) * 0.42
		var tall: int = 15 - absi(frond - 2) * 3 + rng.randi_range(0, 2)
		for step: int in tall:
			var share: float = float(step) / float(tall)
			var x: int = roundi(14.0 + lean * float(step) * (0.6 + share))
			var y: int = 27 - step + roundi(absf(lean) * share * share * 7.0)
			_put(atlas, cell, x, y, ramp[1])
			if step % 2 == 1:
				var leaf: int = roundi(3.0 * (1.0 - share)) + 1
				for reach: int in range(1, leaf + 1):
					var tone: Color = ramp[2] if reach == leaf else ramp[1]
					_put(atlas, cell, x - reach, y - reach / 2, tone)
					_put(atlas, cell, x + reach, y - reach / 2, ramp[0] if reach < leaf else tone)


static func _shells(atlas: TileAtlas, cell: int) -> void:
	for shell: Vector3i in [Vector3i(8, 11, 5), Vector3i(19, 18, 6), Vector3i(18, 6, 3)]:
		for y: int in shell.z + 1:
			var half: int = roundi(sqrt(float(shell.z * shell.z - y * y)))
			for x: int in range(-half, half + 1):
				var rib: bool = posmod(x * 3 / maxi(y / 2 + 1, 1), 2) == 0
				var tone: Color = SHELL[2] if rib else SHELL[1]
				if y == 0 or absi(x) == half:
					tone = SHELL[0]
				_put(atlas, cell, shell.x + x, shell.y - y, tone)


## Sand that runs out of the ceiling, and the cone it makes.
static func _trickle(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for y: int in SIDE:
		_put(atlas, cell, 13 + int(rng.randf() < 0.3), y, Color("d9b159"))
		if y % 3 != 0:
			_put(atlas, cell, 14, y, Color("f6da92"))
	for y: int in range(22, SIDE):
		var half: int = (y - 21) * 2
		for x: int in range(-half, half + 1):
			var tone: Color = Color("f0cc7a") if x < 0 and (x + y) % 3 != 0 else Color("a87c34")
			_put(atlas, cell, 14 + x, y, tone)


## The ribs of something that lay down here long ago.
static func _ribs(atlas: TileAtlas, cell: int) -> void:
	for x: int in range(2, 26):
		_put(atlas, cell, x, 24 - roundi(sin(float(x) / 26.0 * PI) * 3.0), Color("d8c8a4"))
	for rib: int in 5:
		var tall: int = [9, 13, 15, 13, 8][rib]
		for step: int in tall:
			var bend: float = sin(float(step) / float(tall) * PI * 0.6)
			var x: int = 4 + rib * 5 + roundi(bend * 3.0)
			_put(atlas, cell, x, 23 - step, Color("f0e4c4"))
			_put(atlas, cell, x + 1, 23 - step, Color("7a6a50"))


static func _ammonite(atlas: TileAtlas, cell: int) -> void:
	var middle: Vector2 = Vector2(13.5, 14.0)
	for y: int in SIDE:
		for x: int in SIDE:
			var way: Vector2 = Vector2(x, y) - middle
			var far: float = way.length()
			if far > 11.0:
				continue
			var coil: float = fposmod(far / 3.4 - way.angle() / TAU, 1.0)
			var rib: bool = posmod(roundi(way.angle() * 9.0), 3) == 0
			var tone: Color = CHALK[1]
			if coil < 0.24:
				tone = CHALK[0]
			elif rib and far > 4.0:
				tone = CHALK[0].lerp(CHALK[1], 0.5)
			elif coil < 0.5:
				tone = CHALK[2]
			_put(atlas, cell, x, y, tone)


static func _fish(atlas: TileAtlas, cell: int) -> void:
	for x: int in range(3, 22):
		_put(atlas, cell, x, 14, CHALK[2])
		if x > 7 and x % 2 == 0:
			var tall: int = 5 - absi(x - 12) / 2
			for step: int in range(1, tall + 1):
				_put(atlas, cell, x + step / 2, 14 - step, CHALK[1])
				_put(atlas, cell, x + step / 2, 14 + step, CHALK[1])
	for y: int in range(-4, 5):
		_put(atlas, cell, 21 + absi(y) / 2 + 1, 14 + y, CHALK[2])
		_put(atlas, cell, 22 + absi(y) / 2 + 1, 14 + y, CHALK[1])
		var jaw: int = 4 - absi(y)
		for x: int in range(6 - jaw, 7):
			_put(atlas, cell, x, 14 + y, CHALK[1] if absi(y) < 3 else CHALK[2])
	_put(atlas, cell, 4, 13, Color("20242f"))


static func _fern_print(atlas: TileAtlas, cell: int) -> void:
	for step: int in 21:
		var x: int = 6 + roundi(float(step) * 0.75)
		var y: int = 24 - step
		_put(atlas, cell, x, y, Color("c89a5a"))
		var leaf: int = 1 + (21 - step) / 4
		for reach: int in range(1, leaf + 1):
			if step % 2 == 0:
				_put(atlas, cell, x - reach, y - reach / 3, Color("a87a44"))
				_put(atlas, cell, x + reach / 2, y + reach, Color("8a6236"))


static func _coal_heap(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for lump: int in 13:
		var at: Vector2 = Vector2(rng.randf_range(4.0, 24.0), 0.0)
		at.y = 27.0 - rng.randf_range(0.0, 8.0 - absf(at.x - 14.0) * 0.7)
		for y: int in range(-2, 3):
			for x: int in range(-2, 3):
				if absi(x) + absi(y) > 3:
					continue
				var tone: Color = Color("5b6880") if x + y < -1 else Color("161923")
				_put(atlas, cell, roundi(at.x) + x, roundi(at.y) + y, tone)


static func _mushrooms(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for cap: Vector3i in [Vector3i(8, 15, 5), Vector3i(18, 10, 6), Vector3i(24, 20, 3)]:
		for y: int in range(cap.y, SIDE):
			var sway: int = roundi(sin(float(y) * 0.3 + float(cap.x)))
			_put(atlas, cell, cap.x + sway, y, Color("cfe8d8"), 0.1)
			_put(atlas, cell, cap.x + 1 + sway, y, Color("5f8a86"))
		for y: int in cap.z:
			var half: int = roundi(sqrt(float(cap.z * cap.z - y * y)))
			for x: int in range(-half, half + 1):
				var tone: Color = MUSHROOM[1]
				if y == 0:
					tone = MUSHROOM[2]
				elif x > half / 2:
					tone = MUSHROOM[0]
				elif rng.randf() < 0.14:
					tone = MUSHROOM[2]
				_put(atlas, cell, cap.x + x, cap.y - y, tone, 0.75 if tone == MUSHROOM[2] else 0.4)


static func _vines(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for vine: int in 4:
		var tall: int = rng.randi_range(12, 25)
		for y: int in tall:
			var x: int = 4 + vine * 6 + roundi(sin(float(y) * 0.4 + float(vine)) * 1.4)
			_put(atlas, cell, x, y, VINE[0])
			if y % 4 == 2:
				var side: int = 1 if (y / 4) % 2 == 0 else -1
				_put(atlas, cell, x + side, y, VINE[1])
				_put(atlas, cell, x + side * 2, y, VINE[2])
				_put(atlas, cell, x + side * 2, y + 1, VINE[1])
		var tip: int = 4 + vine * 6 + roundi(sin(float(tall) * 0.4 + float(vine)) * 1.4)
		if vine % 2 == 0:
			for at: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
				_put(atlas, cell, tip + at.x, tall + at.y, Color("ffe08a"), 0.8)


## Bands of green stone around each other.
static func _rings(atlas: TileAtlas, cell: int) -> void:
	for eye: Vector3 in [Vector3(9.0, 10.0, 7.5), Vector3(19.0, 18.0, 6.5)]:
		for y: int in SIDE:
			for x: int in SIDE:
				var far: float = Vector2(float(x) - eye.x, (float(y) - eye.y) * 1.25).length()
				if far < eye.z:
					var band: int = int(far * 0.9) % 3
					_put(atlas, cell, x, y, MALACHITE[band], 0.12 if band == 2 else 0.0)


## Threads of silk with drops of light on them.
static func _glowworms(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for thread: int in 7:
		var x: int = 2 + thread * 4
		var tall: int = rng.randi_range(5, 21)
		for y: int in tall:
			_put(atlas, cell, x, y, Color("3a6a70"))
			if y % 5 == 4:
				_put(atlas, cell, x, y, WORM, 0.7)
		_put(atlas, cell, x, tall, WORM, 1.0)
		_put(atlas, cell, x, tall + 1, Color("dffff8"), 1.0)


## Crystals that stand on the floor or hang from the ceiling.
static func _spikes(
	atlas: TileAtlas,
	cell: int,
	rng: RandomNumberGenerator,
	ramp: PackedColorArray,
	glow: float,
	hangs: bool
) -> void:
	for spike: int in 6:
		var foot: float = 3.0 + float(spike) * 4.4
		var tall: int = rng.randi_range(6, 17)
		var lean: float = (foot - 14.0) * 0.03 + rng.randf_range(-0.1, 0.1)
		for step: int in tall:
			var half: float = 2.4 * minf(float(tall - step) / float(tall) * 2.2, 1.0)
			for x: int in range(-int(half), int(half) + 1):
				var tone: Color = ramp[2] if x == -int(half) else (ramp[1] if x <= 0 else ramp[0])
				var y: int = step if hangs else 27 - step
				var shine: float = glow if x <= 0 else glow * 0.3
				_put(atlas, cell, roundi(foot + lean * float(step)) + x, y, tone, shine)


static func _stars(atlas: TileAtlas, cell: int, rng: RandomNumberGenerator) -> void:
	for star: int in 9:
		var at: Vector2i = Vector2i(rng.randi_range(2, 25), rng.randi_range(2, 25))
		_put(atlas, cell, at.x, at.y, VIOLET[2], 0.9)
		if star % 3 == 0:
			for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				_put(atlas, cell, at.x + way.x, at.y + way.y, VIOLET[1], 0.5)
