class_name NatureGenerator
extends RefCounted
## Goes over a finished mine: puts in the newer rooms and the nests, then gives the rock its
## nature (see NatureTable). It draws from its own random numbers and replaces only plain
## ground, so the mine under it stays the one the seed made, with its halls, seals and
## cool gaps.

const WIDTH: int = MineWorld.WIDTH
const SHAFT_X: int = MineWorld.SHAFT_X
const SEED_SALT: int = 0x2C4A7
## Rows of each layer this works on, clear of the halls, the seals and the first shaft.
const BANDS: Array[Vector2i] = [
	Vector2i(9, 25), Vector2i(31, 57), Vector2i(68, 113), Vector2i(124, 165), Vector2i(177, 215)
]
const CAVERNS: PackedInt32Array = [2, 4, 5, 5, 4]
const LAKES: PackedInt32Array = [2, 3, 5, 4, 3]
## Rows of the hard plates of a faulted mine, clear of the hot seams.
const PLATES: PackedInt32Array = [
	14, 21, 34, 42, 50, 71, 82, 94, 105, 128, 137, 146, 156, 181, 192, 203
]
const PLATE_GAP: int = 4
const RIB_ROWS: PackedInt32Array = [33, 45, 68, 79, 91, 103]
const RIB_STEP: int = 5
const SEAM_ROWS: PackedInt32Array = [36, 48, 131, 143, 157]
const SEAM_GAP: int = 5
const NESTS: PackedInt32Array = [2, 5, 6, 4, 0]

var world: MineWorld
var rng: SimRng

var _tools: MineGenerator
var _wanted: PackedInt32Array


func _init(
	mine: MineWorld, nature: int, wanted_rooms: PackedInt32Array = PackedInt32Array()
) -> void:
	world = mine
	world.nature = nature
	_wanted = wanted_rooms
	rng = SimRng.new(mine.seed_value ^ SEED_SALT)
	_tools = MineGenerator.new(mine.seed_value)
	_tools.world = world
	_tools.rng = rng
	_tools.last_soft_row = MineWorld.HEART_ROW - 3


func build() -> MineWorld:
	_place_rooms()
	match world.nature:
		NatureTable.HOLLOW:
			_hollow()
		NatureTable.FAULTED:
			_fault()
		NatureTable.DROWNED:
			_drown()
		NatureTable.IRON:
			_magnetize()
		NatureTable.BURNING:
			_kindle()
		NatureTable.LIVING:
			_wake()
	_place_nests()
	return world


func _place_rooms() -> void:
	for layer: int in BANDS.size():
		var pool: Array = RoomTable.NEW_BY_LAYER[layer].duplicate()
		rng.shuffle(pool)
		for kind: int in _wanted:
			if pool.has(kind):
				pool.erase(kind)
				pool.push_front(kind)
		for pick: int in RoomTable.NEW_PER_LAYER[layer]:
			var kind: int = pool[pick]
			var rows: Vector2i = BANDS[layer]
			_tools.try_room(kind, layer, Vector2i(rows.x, rows.y + 2))
	world.rooms.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return a.z < b.z)
	# A room may have been stamped over an open vessel and its valve.
	var open: Array[Vector2i] = []
	for valve: Vector2i in world.valves:
		if not world.is_solid(valve.x, valve.y):
			open.append(valve)
	world.valves = open


func _open(x: int, y: int) -> void:
	_tools.set_if_soft(x, y, Tiles.EMPTY)


## Cells of a rounded cavern around a point.
func _cavern(layer: int) -> Array[Vector2i]:
	var half: Vector2i = Vector2i(rng.range_int(4, 7), rng.range_int(2, 3))
	var middle: Vector2i = Vector2i(
		rng.range_int(half.x + 1, WIDTH - 2 - half.x),
		rng.range_int(BANDS[layer].x + half.y, BANDS[layer].y - half.y)
	)
	var cells: Array[Vector2i] = []
	for dy: int in range(-half.y, half.y + 1):
		for dx: int in range(-half.x, half.x + 1):
			var spread: Vector2 = Vector2(dx, dy) / (Vector2(half) + Vector2(0.4, 0.4))
			if spread.length() <= 1.0:
				cells.append(middle + Vector2i(dx, dy))
	return cells


## Caverns with loose rock in their ceilings and ore on their floors.
func _hollow() -> void:
	for layer: int in BANDS.size():
		for cave: int in CAVERNS[layer]:
			var cells: Array[Vector2i] = _cavern(layer)
			for cell: Vector2i in cells:
				_open(cell.x, cell.y)
			for cell: Vector2i in cells:
				if not cells.has(cell + Vector2i.UP) and rng.chance(0.16):
					_tools.set_if_soft(cell.x, cell.y - 1, Tiles.BOULDER)
				elif not cells.has(cell + Vector2i.DOWN) and rng.chance(0.2):
					_tools.set_if_soft(cell.x, cell.y + 1, RoomTable.GOOD_ORE[layer])


## Plates across the whole width. The gap is on the other side every time, so the way down
## swings from side to side and the cable gets a bend at each of them.
func _fault() -> void:
	var left: bool = rng.chance(0.5)
	for row: int in PLATES:
		var gap: int = rng.range_int(4, 9) if left else rng.range_int(WIDTH - 13, WIDTH - 8)
		left = not left
		gap = _free_gap(gap, row)
		if gap < 0:
			continue
		var layer: int = MineWorld.layer_of(row) - 1
		for x: int in range(1, WIDTH - 1):
			if x >= gap and x < gap + PLATE_GAP:
				continue
			var dip: int = (x / 7 + row) % 2
			_tools.set_if_soft(x, row + dip, Tiles.BEDROCK)
		# The way to the gap pays.
		for piece: int in 2:
			_tools.set_if_soft(gap + piece * 3, row + 2, RoomTable.GOOD_ORE[layer])


## The nearest place for the gap that no room shuts, -1 for none.
func _free_gap(wanted: int, row: int) -> int:
	for away: int in WIDTH:
		for gap: int in [wanted - away, wanted + away]:
			if (
				gap >= 1
				and gap + PLATE_GAP < WIDTH
				and PlateGap.leads_on(world, gap, PLATE_GAP, row, 2)
			):
				return gap
	return -1


func _drown() -> void:
	for layer: int in BANDS.size():
		for lake: int in LAKES[layer]:
			var cells: Array[Vector2i] = _cavern(layer)
			var top: int = cells[0].y + 1
			for cell: Vector2i in cells:
				_open(cell.x, cell.y)
				if cell.y >= top and not world.is_solid(cell.x, cell.y):
					world.water.append(MineWorld.index(cell.x, cell.y))
			for cell: Vector2i in cells:
				if not cells.has(cell + Vector2i.DOWN) and rng.chance(0.35):
					var rich: bool = rng.chance(0.25)
					var ore: int = (RoomTable.BEST_ORE if rich else RoomTable.GOOD_ORE)[layer]
					_tools.set_if_soft(cell.x, cell.y + 1, ore)


## Magnet ribs like those of the Vault, with a free lane beside each of them.
func _magnetize() -> void:
	for first_row: int in RIB_ROWS:
		var x: int = rng.range_int(2, 1 + RIB_STEP)
		while x < WIDTH - 2:
			for step: int in rng.range_int(4, 7):
				_tools.set_if_soft(x, first_row + step, Tiles.MAGNET)
			x += RIB_STEP
	for vein: int in 10:
		var layer: int = 1 if vein < 4 else 2
		var y: int = rng.range_int(BANDS[layer].x, BANDS[layer].y)
		_tools.set_if_soft(rng.range_int(2, WIDTH - 3), y, Tiles.SPARK)
	_tools.veins(Tiles.AZURITE, 8, BANDS[1].x, BANDS[1].y, 3)
	_tools.veins(Tiles.STARIRON, 9, BANDS[2].x, BANDS[2].y, 2)


func _kindle() -> void:
	for first_row: int in SEAM_ROWS:
		var gaps: Array[int] = [
			rng.range_int(2, SHAFT_X - SEAM_GAP), rng.range_int(SHAFT_X + 1, WIDTH - 2 - SEAM_GAP)
		]
		for x: int in range(1, WIDTH - 1):
			var cool: bool = false
			for gap: int in gaps:
				cool = cool or (x >= gap and x < gap + SEAM_GAP)
			if cool:
				continue
			for row: int in rng.range_int(1, 2):
				_tools.set_if_soft(x, first_row + row, Tiles.HOTROCK)
	_tools.veins(Tiles.STARGLASS, 8, BANDS[1].x, BANDS[1].y, 2)
	_tools.veins(Tiles.SUNSTONE, 10, BANDS[3].x, BANDS[3].y, 2)


## Glands far above the Living Rock. The healing itself is a rule, see MineLiving.
func _wake() -> void:
	for gland: int in 20:
		var layer: int = 1 + gland % 3
		var y: int = rng.range_int(BANDS[layer].x, BANDS[layer].y)
		_tools.set_if_soft(rng.range_int(2, WIDTH - 3), y, Tiles.GLAND)
	_tools.veins(Tiles.STARGLASS, 7, BANDS[1].x, BANDS[1].y, 2)
	_tools.veins(Tiles.SUNSTONE, 7, BANDS[2].x, BANDS[2].y, 2)


## Nests sit beside the straight way down, where the cable lies most of the time.
func _place_nests() -> void:
	for layer: int in BANDS.size():
		for nest: int in NESTS[layer]:
			var x: int = SHAFT_X + rng.range_int(-9, 9)
			var y: int = rng.range_int(BANDS[layer].x + 2, BANDS[layer].y)
			_tools.set_if_soft(x, y, Tiles.NEST)
