class_name LivingGenerator
extends RefCounted
## Lays the Living Rock down in beds, like TopsoilGenerator does near the surface: muscle, gills,
## nerves, a comb and old bone, three of them in a mine. Every bed has hollows of its own, and
## most have something in the rock that answers the drill (MineLiving.open_pocket). It draws from
## its own random numbers, so ore, rooms and vessels stay where the seed put them. The
## contracts are fixed mines and never see it.

const SEED_SALT: int = 0x11F3B
## Hollows in each bed, half their size, and what sits in the rock of a bed.
const HOLLOWS: int = 3
## How far the ore of a hollow is moved into its rim.
const RIM: int = 4
const HALF_WIDE: Vector2 = Vector2(2.4, 5.2)
const HALF_HIGH: Vector2 = Vector2(1.2, 2.4)
const POCKETS: Dictionary[int, int] = {
	BedTable.Bed.GILLS: Tiles.AIRSAC,
	BedTable.Bed.NERVES: Tiles.KNOT,
	BedTable.Bed.COMB: Tiles.RESIN,
}
const POCKETS_EACH: int = 15
const TRIES: int = 240
const ROWS: Vector2i = Vector2i(MineWorld.LIVING_ROW + 1, MineWorld.HEART_ROW - 3)
## Marrow is soft and the same in all of them; it stays where the rock is flesh and bone.
const WITH_MARROW: PackedInt32Array = [BedTable.Bed.OSSUARY, BedTable.Bed.MUSCLE]

var world: MineWorld
var beds: MineBeds
var rng: SimRng

var _tools: MineGenerator


func _init(mine: MineWorld) -> void:
	world = mine
	beds = mine.beds()
	rng = SimRng.new(mine.seed_value ^ SEED_SALT)
	_tools = MineGenerator.new(mine.seed_value)
	_tools.world = world
	_tools.rng = rng


func build() -> MineWorld:
	_lay_beds()
	_dig_hollows()
	_place_pockets()
	return world


func _lay_beds() -> void:
	for y: int in range(ROWS.x - 1, MineWorld.HEART_ROW + 9):
		for x: int in range(1, MineWorld.WIDTH - 1):
			if _tools.in_room(x, y):
				continue
			var kind: int = world.tile(x, y)
			var bed: int = beds.at(x, y)
			if kind == Tiles.BONE or (kind == Tiles.MARROW and not WITH_MARROW.has(bed)):
				world.set_tile(x, y, BedTable.GROUND[bed])


## Lungs, wombs and halls of bone: open places nobody dug, so they never close.
func _dig_hollows() -> void:
	var rows: int = (ROWS.y - ROWS.x) / beds.living.size()
	for part: int in beds.living.size():
		for hollow: int in HOLLOWS:
			var half: Vector2 = Vector2(
				rng.range_float(HALF_WIDE.x, HALF_WIDE.y), rng.range_float(HALF_HIGH.x, HALF_HIGH.y)
			)
			var size: Vector2i = Vector2i((half * 2.0).ceil())
			var first: int = ROWS.x + 2 + part * rows
			var at: Vector2i = RoomSpot.find(world, rng, size, Vector2i(first, first + rows - 1))
			if at.x >= 0:
				_dig(at, size, half)


func _dig(corner: Vector2i, size: Vector2i, half: Vector2) -> void:
	var middle: Vector2 = Vector2(corner) + Vector2(size) * 0.5
	var phase: float = rng.range_float(0.0, TAU)
	var ore: PackedInt32Array = PackedInt32Array()
	for y: int in size.y:
		for x: int in size.x:
			var cell: Vector2i = corner + Vector2i(x, y)
			var gap: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5) - middle) / half
			if gap.length() < 1.0 + 0.16 * sin(gap.angle() * 3.0 + phase):
				if Tiles.ore_index(world.tile(cell.x, cell.y)) >= 0:
					ore.append(world.tile(cell.x, cell.y))
				world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	_move_ore(ore, Rect2i(corner, size))


## No ore is lost to a hollow: it sits in the rock around it.
func _move_ore(ore: PackedInt32Array, hollow: Rect2i) -> void:
	for wide: int in range(1, RIM + 1):
		var rim: Rect2i = hollow.grow(wide)
		for y: int in range(rim.position.y, rim.end.y):
			for x: int in range(rim.position.x, rim.end.x):
				if ore.is_empty():
					return
				var at: Vector2i = Vector2i(x, y)
				if hollow.grow(wide - 1).has_point(at) or (x + y * 2) % 5 == 0:
					continue
				var bed: int = beds.at(x, y)
				if bed == BedTable.NONE or _tools.in_room(x, y):
					continue
				if world.tile(x, y) == BedTable.GROUND[bed] and y < MineWorld.HEART_ROW - 3:
					world.set_tile(x, y, ore[-1])
					ore.resize(ore.size() - 1)


func _place_pockets() -> void:
	for bed: int in beds.living:
		if not POCKETS.has(bed):
			continue
		var left: int = POCKETS_EACH
		for attempt: int in TRIES:
			if left == 0:
				break
			var x: int = rng.range_int(2, MineWorld.WIDTH - 3)
			var y: int = rng.range_int(ROWS.x + 1, ROWS.y)
			if world.tile(x, y) == BedTable.GROUND[bed] and not _tools.in_room(x, y):
				world.set_tile(x, y, POCKETS[bed])
				left -= 1
