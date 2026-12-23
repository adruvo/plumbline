class_name VerbGenerator
extends RefCounted
## Puts work for the runner and for the tuning hammer into a finished mine: bunkers with more
## ore than one bag holds, and hollows behind a skin that only a struck cable opens. It draws
## from its own random numbers; the contracts are fixed mines and never see it.

const SEED_SALT: int = 0x51D35
## Rows of every layer, clear of the halls and seals.
const BANDS: Array[Vector2i] = [
	Vector2i(9, 25), Vector2i(31, 57), Vector2i(68, 113), Vector2i(124, 165), Vector2i(177, 215)
]
const BUNKERS: PackedInt32Array = [0, 0, 2, 1, 1]
const DRUMS: PackedInt32Array = [0, 0, 0, 0, 3]
## Where the rock lives in every layer there are skins in every layer.
const DRUMS_ALIVE: PackedInt32Array = [0, 1, 1, 1, 3]


static func build(world: MineWorld) -> MineWorld:
	var rng: SimRng = SimRng.new(world.seed_value ^ SEED_SALT)
	var tools: MineGenerator = MineGenerator.new(world.seed_value)
	tools.world = world
	tools.rng = rng
	var drums: PackedInt32Array = DRUMS
	if world.nature == NatureTable.LIVING:
		drums = DRUMS_ALIVE
	for layer: int in BANDS.size():
		for count: int in BUNKERS[layer]:
			_lay(world, tools, RoomTable.BUNKER, layer)
		for count: int in drums[layer]:
			_lay(world, tools, RoomTable.DRUM, layer)
	world.has_skin = world.tiles.has(Tiles.SKIN)
	world.rooms.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return a.z < b.z)
	return world


static func _lay(world: MineWorld, tools: MineGenerator, kind: int, layer: int) -> void:
	var at: Vector2i = RoomSpot.find(world, tools.rng, RoomTable.size(kind), BANDS[layer])
	if at.x < 0:
		return
	tools.stamp(kind, layer, at)
	world.rooms.append(Vector4i(kind, at.x, at.y, 0))
