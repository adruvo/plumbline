class_name MineBeds
extends RefCounted
## Where the beds of a mine lie: worked out of its seed alone, so the view and the sim agree
## without a word in the save. Beds run across the whole mine and dip to one side, and a fault
## lets one half of them hang lower than the other. Near the surface and in the Living Rock.

## How the beds over the Kiln are laid. Mines of 0.17.0 have all nine of them in thin layers:
## too many colors in one picture. Newer ones have two of the topsoil and two of the shale,
## each thicker than a screen is high. A descent keeps the plan it was begun with.
## The mine over the Old Drum is like those, but wound out of cable under the last hall.
enum Plan { THIN, THICK, DRUM }

const FIRST_ROWS: PackedInt32Array = [3, 5, 5]
const SEED_SALT: int = 0x3BED5
## Last row of the beds over the Kiln, and of the bed picture: the Living Rock goes to the end.
const UPPER_ROWS: int = MineWorld.SEAL_ROW
const ROWS: int = MineWorld.HEIGHT
## Rows one half of the mine sank along the fault, and where that may run.
const DROP: Vector2i = Vector2i(2, 4)
const FAULT_X: Vector2i = Vector2i(9, 21)
const DIP: float = 0.13
## Beds of each part in a mine with thick ones.
const THICK: int = 2
const LIVING: int = 3

var plan: Plan = Plan.THICK
## From top to bottom, the first is always the humus.
var topsoil: PackedInt32Array = PackedInt32Array()
var shale: PackedInt32Array = PackedInt32Array()
var living: PackedInt32Array = PackedInt32Array()
var lens: int = BedTable.NONE
var lens_area: Rect2 = Rect2()

var _under: PackedInt32Array = PackedInt32Array()
var _fault: int = 0
var _drop: float = 0.0
var _dip: float = 0.0
var _phase: float = 0.0


func _init(world_seed: int, laid: Plan = Plan.THICK) -> void:
	plan = laid
	var rng: SimRng = SimRng.new(world_seed ^ SEED_SALT)
	# Array(a constant) is one array for all calls: taking from it would change it for good.
	var upper: Array = Array(BedTable.TOPSOIL).duplicate()
	rng.shuffle(upper)
	lens = upper.pop_back()
	var lower: Array = Array(BedTable.SHALE).duplicate()
	rng.shuffle(lower)
	_fault = rng.range_int(FAULT_X.x, FAULT_X.y)
	_drop = float(rng.range_int(DROP.x, DROP.y)) * (1.0 if rng.chance(0.5) else -1.0)
	_dip = rng.range_float(-DIP, DIP)
	_phase = rng.range_float(0.0, TAU)
	var half: Vector2 = Vector2(rng.range_float(4.5, 6.5), rng.range_float(2.2, 3.4))
	var middle: Vector2 = Vector2(
		rng.range_float(6.0, float(MineWorld.WIDTH) - 7.0), rng.range_float(9.0, 21.0)
	)
	var alive: Array = Array(BedTable.LIVING).duplicate()
	rng.shuffle(alive)
	living = PackedInt32Array(alive.slice(0, LIVING))
	if plan == Plan.DRUM:
		living = PackedInt32Array([BedTable.Bed.WINDING])
	if plan != Plan.THIN:
		upper = upper.slice(0, THICK)
		lower = lower.slice(0, THICK)
		lens = BedTable.NONE
	else:
		lens_area = Rect2(middle - half, half * 2.0)
	_under = PackedInt32Array(upper)
	shale = PackedInt32Array(lower)
	topsoil.append(BedTable.Bed.HUMUS)
	topsoil.append_array(_under)


## The bed a place belongs to, NONE between the shale and the Living Rock.
func at(x: int, y: int) -> int:
	if y < 0 or y >= ROWS or (y >= UPPER_ROWS and y < MineWorld.LAYER5_ROW):
		return BedTable.NONE
	var row: float = float(y) + _dip * float(x - MineWorld.SHAFT_X)
	if plan != Plan.THIN:
		# One long wave: a border of two beds is one calm line across the screen.
		row += 1.1 * sin(float(x) * 0.27 + _phase)
	else:
		row += 0.9 * sin(float(x) * 0.55 + _phase) + 0.6 * sin(float(x) * 0.23 + _phase * 2.0)
	if x >= _fault:
		row += _drop
	if y >= MineWorld.LAYER5_ROW:
		var first: int = MineWorld.LIVING_ROW
		return _of(living, row - float(first), MineWorld.HEART_ROW - first)
	if y >= MineWorld.LAYER2_ROW:
		return _of(shale, row - float(MineWorld.LAYER2_ROW), UPPER_ROWS - MineWorld.LAYER2_ROW)
	var humus: int = FIRST_ROWS[plan]
	if row < float(humus) or y < 2:
		return BedTable.Bed.HUMUS
	if lens != BedTable.NONE:
		var gap: Vector2 = (Vector2(x, y) - lens_area.get_center()) / (lens_area.size * 0.5)
		if gap.length() < 1.0 + 0.12 * sin(float(x) * 1.9 + float(y) * 2.3):
			return lens
	return _of(_under, row - float(humus), MineWorld.LAYER2_ROW - humus)


static func _of(beds: PackedInt32Array, row: float, rows: int) -> int:
	var share: float = clampf(row / float(rows), 0.0, 0.999)
	return beds[int(share * float(beds.size()))]


## The bed of every tile, row by row.
func map() -> PackedInt32Array:
	var beds: PackedInt32Array = PackedInt32Array()
	beds.resize(MineWorld.WIDTH * ROWS)
	beds.fill(BedTable.NONE)
	for rows: Vector2i in [Vector2i(0, UPPER_ROWS), Vector2i(MineWorld.LAYER5_ROW, ROWS)]:
		for y: int in range(rows.x, rows.y):
			for x: int in MineWorld.WIDTH:
				beds[y * MineWorld.WIDTH + x] = at(x, y)
	return beds
