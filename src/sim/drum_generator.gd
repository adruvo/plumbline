class_name DrumGenerator
extends RefCounted
## The last hand on the mine over the Old Drum: the Living Rock is wound out of cable already (it is
## a bed like the others, see MineBeds.Plan.DRUM); this lays a band of every other layer across it,
## each with the one thing that layer does to a cable.

const SEED_SALT: int = 0xD2C3
## Rows of a band, and rows of bare cable between two of them.
const BAND: int = 4
const GAP: int = 3
const FIRST_ROW: int = MineWorld.LIVING_ROW + 4
## Free columns in every band, so there is a way around what lies in it.
const LANE: int = 4
const SHARE: float = 0.5

## Not a const: packed arrays made by name are no constant expression.
static var bands: Array[PackedInt32Array] = [
	PackedInt32Array([Tiles.BOULDER, Tiles.DIRT]),
	PackedInt32Array([Tiles.SHALE, Tiles.HARDROCK]),
	PackedInt32Array([Tiles.HOTROCK, Tiles.BASALT]),
	PackedInt32Array([Tiles.MAGNET, Tiles.FERRITE]),
	PackedInt32Array([Tiles.GLAND, Tiles.FLESH]),
]

var world: MineWorld
var rng: SimRng
var _tools: MineGenerator


func _init(mine: MineWorld) -> void:
	world = mine
	rng = SimRng.new(mine.seed_value ^ SEED_SALT)
	_tools = MineGenerator.new(mine.seed_value)
	_tools.world = world
	_tools.rng = rng


func build() -> MineWorld:
	for y: int in range(MineWorld.LIVING_ROW, MineWorld.HEART_ROW - 1):
		for x: int in range(1, MineWorld.WIDTH - 1):
			var kind: int = world.tile(x, y)
			if [Tiles.SINEW, Tiles.BONE, Tiles.MARROW].has(kind) and not _tools.in_room(x, y):
				world.set_tile(x, y, Tiles.WOUND)
	var order: Array = range(bands.size())
	rng.shuffle(order)
	for number: int in order.size():
		_lay_band(bands[order[number]], FIRST_ROW + number * (BAND + GAP))
	return world


func _lay_band(kinds: PackedInt32Array, top: int) -> void:
	var lane: int = rng.range_int(3, MineWorld.WIDTH - 4 - LANE)
	for y: int in range(top, top + BAND):
		for x: int in range(1, MineWorld.WIDTH - 1):
			if x >= lane and x < lane + LANE or world.tile(x, y) != Tiles.WOUND:
				continue
			if _tools.in_room(x, y):
				continue
			world.set_tile(x, y, kinds[0] if rng.chance(SHARE) else kinds[1])
