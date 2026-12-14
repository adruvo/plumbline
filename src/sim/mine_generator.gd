class_name MineGenerator
extends RefCounted
## Digs layers 1 to 3 of a MineWorld out of a seed, VaultGenerator and DeepGenerator add the
## rest: strata, caves, set-piece rooms, veins, hazards, relic chests, the two seals and the
## open halls under them. Same seed, same world.

const NOISE_CELL: int = 4
const WIDTH: int = MineWorld.WIDTH
## Rows this generator works on. The contracts are fixed mines: changing it, or the order in
## which random numbers are drawn here, changes every one of them.
const HEIGHT: int = 124
const SHAFT_X: int = MineWorld.SHAFT_X
## First rows of the hot seams that cross the Kiln.
const SEAM_ROWS: PackedInt32Array = [74, 86, 98, 109]
const SEAM_GAPS: int = 2
const GAP_WIDTH: int = 4
const LOOT_PIECES: int = 4

var world: MineWorld = MineWorld.new()
var rng: SimRng
## set_if_soft leaves this row and everything under it alone.
var last_soft_row: int = MineWorld.GATE_ROW

var _wanted: PackedInt32Array
var _strongbox: bool


func _init(
	world_seed: int, wanted_rooms: PackedInt32Array = PackedInt32Array(), strongbox: bool = false
) -> void:
	world.seed_value = world_seed
	rng = SimRng.new(world_seed)
	_wanted = wanted_rooms.duplicate()
	_strongbox = strongbox


func build() -> MineWorld:
	_fill_strata()
	_hot_seams()
	_carve_caves()
	_place_lumps()
	_place_rooms()
	_place_ores()
	_place_hazards()
	_place_relics()
	_finish()
	return world


func _fill_strata() -> void:
	var rock: PackedFloat32Array = _noise()
	var vein: PackedFloat32Array = _noise()
	var loose: PackedFloat32Array = _noise()
	for y: int in HEIGHT:
		for x: int in WIDTH:
			var at: int = y * WIDTH + x
			world.tiles[at] = _stratum(y, rock[at], vein[at], loose[at])


func _stratum(y: int, rock: float, vein: float, loose: float) -> int:
	if y >= MineWorld.LAYER3_ROW:
		return _deep_stratum(y, vein, loose)
	if y >= MineWorld.SEAL_ROW:
		return Tiles.SEAL
	if y >= MineWorld.LAYER2_ROW:
		if vein > 0.66:
			return Tiles.HARDROCK
		return Tiles.GRAVEL if loose > 0.78 and y > MineWorld.LAYER2_ROW + 2 else Tiles.SHALE
	var stone_share: float = clampf(float(y - 3) / 22.0, 0.0, 0.8)
	return Tiles.STONE if rock < stone_share else Tiles.DIRT


## The Ember Hall, the Kiln under it, the gate and the open hall behind the gate.
func _deep_stratum(y: int, vein: float, loose: float) -> int:
	if y < MineWorld.KILN_ROW:
		return Tiles.EMPTY
	if y >= MineWorld.LAYER4_ROW:
		return Tiles.EMPTY if y < MineWorld.LAYER4_ROW + MineWorld.HALL_ROWS else Tiles.EMBER
	if y >= MineWorld.GATE_ROW:
		return Tiles.GATE
	if vein > 0.7 and y > MineWorld.KILN_ROW + 2:
		return Tiles.OBSIDIAN
	return Tiles.SLAG if loose > 0.76 else Tiles.BASALT


## Smooth random field in 0..1, one value per tile.
func _noise() -> PackedFloat32Array:
	var cols: int = WIDTH / NOISE_CELL + 2
	var rows: int = HEIGHT / NOISE_CELL + 2
	var lattice: PackedFloat32Array = PackedFloat32Array()
	lattice.resize(cols * rows)
	for at: int in lattice.size():
		lattice[at] = rng.next_float()
	var field: PackedFloat32Array = PackedFloat32Array()
	field.resize(WIDTH * HEIGHT)
	for y: int in HEIGHT:
		for x: int in WIDTH:
			var fx: float = float(x) / float(NOISE_CELL)
			var fy: float = float(y) / float(NOISE_CELL)
			var x0: int = int(fx)
			var y0: int = int(fy)
			var tx: float = smoothstep(0.0, 1.0, fx - float(x0))
			var ty: float = smoothstep(0.0, 1.0, fy - float(y0))
			var top: float = lerpf(lattice[y0 * cols + x0], lattice[y0 * cols + x0 + 1], tx)
			var low: float = lerpf(
				lattice[(y0 + 1) * cols + x0], lattice[(y0 + 1) * cols + x0 + 1], tx
			)
			field[y * WIDTH + x] = lerpf(top, low, ty)
	return field


## Value noise in 0..1 over this many rows, for the generators of the lower layers.
static func noise_field(numbers: SimRng, rows: int) -> PackedFloat32Array:
	var step: int = NOISE_CELL
	var cols: int = WIDTH / step + 2
	var lattice: PackedFloat32Array = PackedFloat32Array()
	lattice.resize(cols * (rows / step + 2))
	for at: int in lattice.size():
		lattice[at] = numbers.next_float()
	var field: PackedFloat32Array = PackedFloat32Array()
	field.resize(WIDTH * rows)
	for y: int in rows:
		for x: int in WIDTH:
			var corner: int = (y / step) * cols + x / step
			var tx: float = smoothstep(0.0, 1.0, float(x % step) / float(step))
			var ty: float = smoothstep(0.0, 1.0, float(y % step) / float(step))
			var top: float = lerpf(lattice[corner], lattice[corner + 1], tx)
			var low: float = lerpf(lattice[corner + cols], lattice[corner + cols + 1], tx)
			field[y * WIDTH + x] = lerpf(top, low, ty)
	return field


## Glowing seams across the whole width of the Kiln, each with cool gaps: a straight shaft
## goes through the heat, a cool route needs bends.
func _hot_seams() -> void:
	for first_row: int in SEAM_ROWS:
		var gaps: PackedInt32Array = PackedInt32Array()
		for gap: int in SEAM_GAPS:
			var half: int = (WIDTH - 4) / SEAM_GAPS
			gaps.append(2 + gap * half + rng.range_int(0, half - GAP_WIDTH))
		for x: int in range(1, WIDTH - 1):
			var cool: bool = false
			for gap: int in gaps:
				cool = cool or (x >= gap and x < gap + GAP_WIDTH)
			if cool:
				continue
			var dip: int = roundi(sin(float(x) * 0.6 + float(first_row)) * 1.2)
			for row: int in rng.range_int(2, 3):
				world.set_tile(x, first_row + dip + row, Tiles.HOTROCK)


func _carve_caves() -> void:
	for cave: int in 10:
		var first_row: int = 9
		var last_row: int = MineWorld.LAYER2_ROW - 3
		if cave >= 6:
			first_row = MineWorld.KILN_ROW + 5
			last_row = MineWorld.GATE_ROW - 3
		elif cave >= 2:
			first_row = MineWorld.LAYER2_ROW + 3
			last_row = MineWorld.SEAL_ROW - 3
		var x: int = rng.range_int(3, WIDTH - 4)
		var y: int = rng.range_int(first_row, last_row)
		for step: int in rng.range_int(7, 15):
			if absi(x - SHAFT_X) > 1 or y > 6:
				set_if_soft(x, y, Tiles.EMPTY)
			if rng.chance(0.7):
				x = clampi(x + rng.range_int(-1, 1), 2, WIDTH - 3)
			else:
				y = clampi(y + rng.range_int(-1, 1), first_row, last_row)


func _place_lumps() -> void:
	for lump: int in 18:
		var x: int = rng.range_int(2, WIDTH - 4)
		var y: int = rng.range_int(7, MineWorld.SEAL_ROW - 3)
		if lump >= 11:
			y = rng.range_int(MineWorld.KILN_ROW + 4, MineWorld.GATE_ROW - 3)
		if absi(x - SHAFT_X) <= 2 and y < 12:
			continue
		for dy: int in 2:
			for dx: int in rng.range_int(1, 2):
				set_if_soft(x + dx, y + dy, Tiles.BEDROCK)


func _place_rooms() -> void:
	var rows: Array[Vector2i] = [
		Vector2i(9, MineWorld.LAYER2_ROW - 2),
		Vector2i(MineWorld.LAYER2_ROW + 3, MineWorld.SEAL_ROW - 2),
		Vector2i(MineWorld.KILN_ROW + 3, MineWorld.GATE_ROW - 2),
	]
	for layer: int in 3:
		var pool: Array = RoomTable.BY_LAYER[layer].duplicate()
		rng.shuffle(pool)
		for kind: int in range(_wanted.size() - 1, -1, -1):
			if pool.has(_wanted[kind]):
				pool.erase(_wanted[kind])
				pool.push_front(_wanted[kind])
				_wanted.remove_at(kind)
		if layer == 2:
			pool.erase(RoomTable.FURNACE)
			pool.push_front(RoomTable.FURNACE)
		for pick: int in RoomTable.PER_LAYER[layer]:
			var kind: int = pool[pick]
			try_room(kind, layer, rows[layer])
	world.rooms.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return a.z < b.z)


func try_room(kind: int, layer: int, rows: Vector2i) -> void:
	var size: Vector2i = RoomTable.size(kind)
	for attempt: int in 60:
		var x: int = rng.range_int(2, WIDTH - 2 - size.x)
		var y: int = rng.range_int(rows.x, rows.y - size.y)
		var here: Rect2i = Rect2i(x, y, size.x, size.y)
		var free: bool = true
		for room: Vector4i in world.rooms:
			var other: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
			free = free and not here.grow(1).intersects(other)
		if not free:
			continue
		_stamp(kind, layer, Vector2i(x, y))
		world.rooms.append(Vector4i(kind, x, y, 0))
		return


func _stamp(kind: int, layer: int, origin: Vector2i) -> void:
	var size: Vector2i = RoomTable.size(kind)
	var pair: Vector2i = RoomTable.ITEMS[kind]
	for dy: int in size.y:
		for dx: int in size.x:
			var x: int = origin.x + dx
			var y: int = origin.y + dy
			var at: int = MineWorld.index(x, y)
			var mark: String = RoomTable.mark(kind, dx, dy)
			world.set_tile(x, y, _room_tile(mark, layer, world.tile(x, y)))
			match mark:
				"w":
					world.water.append(at)
				"x":
					world.items[at] = pair.x
				"y":
					world.items[at] = pair.y
				"v":
					world.valves.append(Vector2i(x, y))
				"s":
					if _strongbox:
						_strongbox = false
						world.items[at] = RoomTable.Item.STRONGBOX
				"L":
					var pile: PackedInt32Array = PackedInt32Array()
					pile.resize(Tiles.ORE_COUNT)
					pile[Tiles.ore_index(RoomTable.GOOD_ORE[layer])] = LOOT_PIECES / 2
					pile[Tiles.ore_index(RoomTable.GOOD_ORE[layer]) - 1] = LOOT_PIECES / 2
					world.loot[at] = pile


func _room_tile(mark: String, layer: int, ground: int) -> int:
	match mark:
		"#":
			return ground if ground != Tiles.EMPTY else plain(layer)
		"a":
			return RoomTable.GOOD_ORE[layer]
		"b":
			return RoomTable.BEST_ORE[layer]
	return RoomTable.MARKS.get(mark, Tiles.EMPTY)


static func plain(layer: int) -> int:
	return [Tiles.DIRT, Tiles.SHALE, Tiles.BASALT, Tiles.FERRITE, Tiles.BONE][layer]


func _place_ores() -> void:
	var layer2: int = MineWorld.LAYER2_ROW
	var kiln: int = MineWorld.KILN_ROW
	veins(Tiles.COPPER, 44, 1, layer2 - 1, 5)
	veins(Tiles.SILVER, 22, 9, layer2 + 8, 4)
	veins(Tiles.GOLD, 30, layer2, MineWorld.SEAL_ROW - 1, 4)
	veins(Tiles.AZURITE, 18, layer2 + 8, MineWorld.SEAL_ROW - 1, 3)
	veins(Tiles.STARGLASS, 8, layer2 + 18, MineWorld.SEAL_ROW - 1, 2)
	veins(Tiles.AZURITE, 12, kiln, kiln + 18, 3)
	veins(Tiles.STARGLASS, 12, kiln + 2, kiln + 34, 2)
	veins(Tiles.OPAL, 30, kiln + 6, MineWorld.GATE_ROW - 1, 3)
	veins(Tiles.SUNSTONE, 13, kiln + 22, MineWorld.GATE_ROW - 1, 2)


func veins(kind: int, count: int, first_row: int, last_row: int, size: int) -> void:
	for vein: int in count:
		var x: int = rng.range_int(1, WIDTH - 2)
		var y: int = rng.range_int(first_row, last_row)
		for step: int in rng.range_int(maxi(size - 2, 1), size):
			set_if_soft(x, y, kind)
			if rng.chance(0.5):
				x = clampi(x + (1 if rng.chance(0.5) else -1), 1, WIDTH - 2)
			else:
				y = clampi(y + (1 if rng.chance(0.5) else -1), first_row, last_row)


func _place_hazards() -> void:
	for boulder: int in 42:
		var x: int = rng.range_int(1, WIDTH - 2)
		var y: int = rng.range_int(6, MineWorld.SEAL_ROW - 2)
		if boulder >= 30:
			y = rng.range_int(MineWorld.KILN_ROW + 3, MineWorld.GATE_ROW - 3)
		if absi(x - SHAFT_X) <= 1 and y < 14:
			continue
		set_if_soft(x, y, Tiles.BOULDER)
	for pocket: int in 10:
		var x: int = rng.range_int(1, WIDTH - 2)
		var y: int = rng.range_int(MineWorld.LAYER2_ROW + 1, MineWorld.SEAL_ROW - 2)
		set_if_soft(x, y, Tiles.GAS)
	for pocket: int in 13:
		var x: int = rng.range_int(2, WIDTH - 3)
		var y: int = rng.range_int(MineWorld.KILN_ROW + 5, MineWorld.GATE_ROW - 4)
		set_if_soft(x, _off_the_seams(y), Tiles.MAGMA)
	for vent: int in 11:
		var x: int = rng.range_int(2, WIDTH - 3)
		var y: int = rng.range_int(MineWorld.KILN_ROW + 7, MineWorld.GATE_ROW - 3)
		set_if_soft(x, y, Tiles.VENT)


## Moves a row out of the hot seams, so nothing hot lands in their cool gaps.
func _off_the_seams(row: int) -> int:
	for first_row: int in SEAM_ROWS:
		if row >= first_row - 2 and row <= first_row + 4:
			return first_row - 3 - row % 4
	return row


func _place_relics() -> void:
	for chest: int in 6:
		var first_row: int = 12
		var last_row: int = MineWorld.LAYER2_ROW - 2
		if chest >= 4:
			first_row = MineWorld.KILN_ROW + 4
			last_row = MineWorld.GATE_ROW - 3
		elif chest >= 2:
			first_row = MineWorld.LAYER2_ROW + 5
			last_row = MineWorld.SEAL_ROW - 2
		for attempt: int in 20:
			var x: int = rng.range_int(2, WIDTH - 3)
			var y: int = rng.range_int(first_row, last_row)
			if [Tiles.DIRT, Tiles.STONE, Tiles.SHALE, Tiles.BASALT].has(world.tile(x, y)):
				if not in_room(x, y):
					world.set_tile(x, y, Tiles.RELIC)
					break


## Borders, the start shaft and the guaranteed first ore next to it, the halls.
func _finish() -> void:
	for y: int in HEIGHT:
		world.tiles[y * WIDTH] = Tiles.BEDROCK
		world.tiles[y * WIDTH + WIDTH - 1] = Tiles.BEDROCK
	for x: int in WIDTH:
		world.tiles[(HEIGHT - 1) * WIDTH + x] = Tiles.BEDROCK
		world.tiles[(HEIGHT - 2) * WIDTH + x] = Tiles.BEDROCK
	for y: int in 6:
		for x: int in range(SHAFT_X - 1, SHAFT_X + 2):
			var kind: int = world.tile(x, y)
			if kind != Tiles.DIRT and kind != Tiles.STONE:
				world.set_tile(x, y, Tiles.DIRT)
	world.set_tile(SHAFT_X, 0, Tiles.EMPTY)
	world.set_tile(SHAFT_X, 1, Tiles.EMPTY)
	var side: int = 1 if rng.chance(0.5) else -1
	world.set_tile(SHAFT_X + side, 2, Tiles.COPPER)
	world.set_tile(SHAFT_X + side, 3, Tiles.COPPER)
	world.set_tile(SHAFT_X - side, 4, Tiles.COPPER)
	world.set_tile(SHAFT_X, 5, Tiles.COPPER)
	# Stumps of rock on the floor of the Ember Hall, away from the lower winch.
	for stump: int in 6:
		var x: int = rng.range_int(2, WIDTH - 3)
		if absi(x - SHAFT_X) < 4:
			continue
		world.set_tile(x, MineWorld.KILN_ROW - 1, Tiles.BASALT)
		if rng.chance(0.4):
			world.set_tile(x, MineWorld.KILN_ROW - 2, Tiles.BASALT)
	for x: int in range(SHAFT_X - 2, SHAFT_X + 3):
		world.set_tile(x, MineWorld.KILN_ROW, Tiles.BASALT)


func in_room(x: int, y: int) -> bool:
	for room: Vector4i in world.rooms:
		var area: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
		if area.has_point(Vector2i(x, y)):
			return true
	return false


## Replaces only plain ground outside the rooms, so features never overwrite each other,
## a set piece, the seals or the halls.
func set_if_soft(x: int, y: int, kind: int) -> void:
	if x < 1 or x >= WIDTH - 1 or y < 0 or y >= last_soft_row or in_room(x, y):
		return
	var current: int = world.tile(x, y)
	var soft: bool = (
		current == Tiles.DIRT
		or current == Tiles.STONE
		or current == Tiles.SHALE
		or current == Tiles.HARDROCK
		or current == Tiles.GRAVEL
		or current == Tiles.BASALT
		or current == Tiles.OBSIDIAN
		or current == Tiles.SLAG
		or current == Tiles.FERRITE
		or current == Tiles.STEELROCK
		or current == Tiles.RUST
		or current == Tiles.BONE
		or current == Tiles.SINEW
		or current == Tiles.MARROW
	)
	if soft:
		world.set_tile(x, y, kind)
