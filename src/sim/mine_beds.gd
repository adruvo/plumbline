class_name MineBeds
extends RefCounted
## Where the beds of a mine lie: worked out of its seed alone, so the view and the sim agree
## without a word in the save. Beds run across the whole mine, dip to one side, and a fault
## lets one half of them hang lower than the other. One more bed lies as a lens in another.

const FIRST_ROWS: int = 3
const SEED_SALT: int = 0x3BED5
const ROWS: int = MineWorld.SEAL_ROW
## Rows one half of the mine sank along the fault, and where that may run.
const DROP: Vector2i = Vector2i(2, 4)
const FAULT_X: Vector2i = Vector2i(9, 21)
const DIP: float = 0.13

## From top to bottom, the first is always the humus.
var topsoil: PackedInt32Array = PackedInt32Array()
var shale: PackedInt32Array = PackedInt32Array()
var lens: int = BedTable.NONE
var lens_area: Rect2 = Rect2()

var _under: PackedInt32Array = PackedInt32Array()
var _fault: int = 0
var _drop: float = 0.0
var _dip: float = 0.0
var _phase: float = 0.0


func _init(world_seed: int) -> void:
	var rng: SimRng = SimRng.new(world_seed ^ SEED_SALT)
	# Array(a constant) is one array for all calls: taking from it would change it for good.
	var upper: Array = Array(BedTable.TOPSOIL).duplicate()
	rng.shuffle(upper)
	lens = upper.pop_back()
	topsoil.append(BedTable.Bed.HUMUS)
	_under = PackedInt32Array(upper)
	topsoil.append_array(_under)
	var lower: Array = Array(BedTable.SHALE).duplicate()
	rng.shuffle(lower)
	shale = PackedInt32Array(lower)
	_fault = rng.range_int(FAULT_X.x, FAULT_X.y)
	_drop = float(rng.range_int(DROP.x, DROP.y)) * (1.0 if rng.chance(0.5) else -1.0)
	_dip = rng.range_float(-DIP, DIP)
	_phase = rng.range_float(0.0, TAU)
	var half: Vector2 = Vector2(rng.range_float(4.5, 6.5), rng.range_float(2.2, 3.4))
	var middle: Vector2 = Vector2(
		rng.range_float(6.0, float(MineWorld.WIDTH) - 7.0), rng.range_float(9.0, 21.0)
	)
	lens_area = Rect2(middle - half, half * 2.0)


## The bed a place belongs to, NONE under the shale.
func at(x: int, y: int) -> int:
	if y < 0 or y >= ROWS:
		return BedTable.NONE
	var row: float = float(y) + _dip * float(x - MineWorld.SHAFT_X)
	row += 0.9 * sin(float(x) * 0.55 + _phase) + 0.6 * sin(float(x) * 0.23 + _phase * 2.0)
	if x >= _fault:
		row += _drop
	if y >= MineWorld.LAYER2_ROW:
		return _of(shale, row - float(MineWorld.LAYER2_ROW), ROWS - MineWorld.LAYER2_ROW)
	if row < float(FIRST_ROWS) or y < 2:
		return BedTable.Bed.HUMUS
	var gap: Vector2 = (Vector2(x, y) - lens_area.get_center()) / (lens_area.size * 0.5)
	if gap.length() < 1.0 + 0.12 * sin(float(x) * 1.9 + float(y) * 2.3):
		return lens
	return _of(_under, row - float(FIRST_ROWS), MineWorld.LAYER2_ROW - FIRST_ROWS)


static func _of(beds: PackedInt32Array, row: float, rows: int) -> int:
	var share: float = clampf(row / float(rows), 0.0, 0.999)
	return beds[int(share * float(beds.size()))]


## The bed of every tile, row by row.
func map() -> PackedInt32Array:
	var beds: PackedInt32Array = PackedInt32Array()
	beds.resize(MineWorld.WIDTH * ROWS)
	for y: int in ROWS:
		for x: int in MineWorld.WIDTH:
			beds[y * MineWorld.WIDTH + x] = at(x, y)
	return beds
