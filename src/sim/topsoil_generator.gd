class_name TopsoilGenerator
extends RefCounted
## The last pass over a new mine: lays the ground over the Kiln down in beds (see BedTable),
## puts old workings and grottos into them and small finds for the shelf at home. It draws from
## its own random numbers, so ore, halls, seals and rooms stay where the seed put them. The
## contracts are fixed mines and never see it.

const SEED_SALT: int = 0x70B5
## Rooms of the topsoil and of the shale, how many of each a mine gets, and where they may lie.
const ROOMS: Array[Array] = [
	[
		RoomTable.SPRING,
		RoomTable.HEADING,
		RoomTable.GEODE,
		RoomTable.MUSHROOMS,
		RoomTable.WELL,
		RoomTable.HULL
	],
	[RoomTable.GLOWWORMS, RoomTable.WHALE]
]
const PER_LAYER: PackedInt32Array = [3, 1]
const BANDS: Array[Vector2i] = [Vector2i(3, 27), Vector2i(30, 58)]
const TRIES: int = 160
## Stone that stays stone in a bed: veins of it, for the drill to feel.
const STONE_STAYS: float = 0.7
const CURIOS: PackedInt32Array = [9, 6]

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
	_place_rooms()
	_lay_beds()
	_place_curios()
	return world


func _lay_beds() -> void:
	var veins: PackedFloat32Array = MineGenerator.noise_field(rng, MineWorld.LAYER2_ROW)
	for y: int in MineWorld.LAYER2_ROW:
		for x: int in range(1, MineWorld.WIDTH - 1):
			var kind: int = world.tile(x, y)
			if kind != Tiles.DIRT and kind != Tiles.STONE:
				continue
			if kind == Tiles.STONE and veins[y * MineWorld.WIDTH + x] > STONE_STAYS:
				continue
			world.set_tile(x, y, BedTable.GROUND[beds.at(x, y)])


func _place_rooms() -> void:
	for layer: int in ROOMS.size():
		var pool: Array = ROOMS[layer].duplicate()
		rng.shuffle(pool)
		for pick: int in PER_LAYER[layer]:
			var kind: int = pool[pick]
			var rows: Vector2i = BANDS[layer]
			if kind == RoomTable.WELL:
				# An old well was dug from the surface.
				rows.y = rows.x + 1 + RoomTable.size(kind).y
			var at: Vector2i = RoomSpot.find(world, rng, RoomTable.size(kind), rows)
			if at.x >= 0:
				_tools.stamp(kind, layer, at)
				world.rooms.append(Vector4i(kind, at.x, at.y, 0))
	world.rooms.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return a.z < b.z)


## They stick in whole ground, clear of the rooms and of the border.
func _place_curios() -> void:
	for layer: int in CURIOS.size():
		var rows: Vector2i = Vector2i(2, 27) if layer == 0 else BANDS[layer]
		var left: int = CURIOS[layer]
		for attempt: int in TRIES:
			if left == 0:
				break
			var at: Vector2i = Vector2i(
				rng.range_int(2, MineWorld.WIDTH - 3), rng.range_int(rows.x, rows.y)
			)
			var kind: int = world.tile(at.x, at.y)
			var plain: bool = kind == Tiles.SHALE or BedTable.is_soil(kind)
			var key: int = MineWorld.index(at.x, at.y)
			if plain and not world.items.has(key) and not _tools.in_room(at.x, at.y):
				world.items[key] = RoomTable.Item.CURIO
				left -= 1
