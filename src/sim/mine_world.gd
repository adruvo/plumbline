class_name MineWorld
extends RefCounted
## The tile grid of one descent. Row 0 is the first row of ground, row -1 is the surface
## the miner walks on. Outside the grid everything is bedrock, above it everything is open
## sky. MineGenerator fills it from a seed.

const WIDTH: int = 31
const HEIGHT: int = 124
const SHAFT_X: int = 15
const SURFACE_ROW: int = -1
const LAYER2_ROW: int = 28
const SEAL_ROW: int = 60
## The Ember Hall, the open cavern at the top of layer 3.
const LAYER3_ROW: int = 62
const HALL_ROWS: int = 3
## First row of rock of the Kiln, under the hall.
const KILN_ROW: int = 65
const GATE_ROW: int = 116
const LAYER4_ROW: int = 118
## Where the lower winch stands in the Ember Hall.
const STATION: Vector2i = Vector2i(SHAFT_X, 64)

var tiles: PackedByteArray = PackedByteArray()
var seed_value: int = 0
## Set pieces as (kind, x, y, 0) with the top left corner, from top to bottom.
var rooms: Array[Vector4i] = []
## Item kind by tile index.
var items: Dictionary[int, int] = {}
## Tile indices that start under water.
var water: PackedInt32Array = PackedInt32Array()
## Ore piles lying around by tile index.
var loot: Dictionary[int, PackedInt32Array] = {}


func _init() -> void:
	tiles.resize(WIDTH * HEIGHT)


static func index(x: int, y: int) -> int:
	return y * WIDTH + x


static func cell_of(at: int) -> Vector2i:
	return Vector2i(at % WIDTH, at / WIDTH)


static func in_grid(x: int, y: int) -> bool:
	return x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT


## Layer number 1..4 of a row.
static func layer_of(y: int) -> int:
	if y >= LAYER4_ROW:
		return 4
	if y >= LAYER3_ROW:
		return 3
	return 2 if y >= LAYER2_ROW else 1


func tile(x: int, y: int) -> int:
	if y < 0:
		return Tiles.EMPTY if x >= 0 and x < WIDTH else Tiles.BEDROCK
	if x < 0 or x >= WIDTH or y >= HEIGHT:
		return Tiles.BEDROCK
	return tiles[y * WIDTH + x]


func is_solid(x: int, y: int) -> bool:
	return tile(x, y) != Tiles.EMPTY


func set_tile(x: int, y: int, kind: int) -> void:
	if in_grid(x, y):
		tiles[y * WIDTH + x] = kind


## True for a cell with hot rock on one of its four sides.
func beside_hot(x: int, y: int) -> bool:
	return (
		Tiles.is_hot(tile(x - 1, y))
		or Tiles.is_hot(tile(x + 1, y))
		or Tiles.is_hot(tile(x, y - 1))
		or Tiles.is_hot(tile(x, y + 1))
	)


func count_of(kind: int) -> int:
	return tiles.count(kind)


func duplicate_world() -> MineWorld:
	var copy: MineWorld = MineWorld.new()
	copy.tiles = tiles.duplicate()
	copy.seed_value = seed_value
	copy.rooms = rooms.duplicate()
	copy.items = items.duplicate()
	copy.water = water.duplicate()
	copy.loot = loot.duplicate(true)
	return copy


## wanted_rooms are placed for sure (in the first layer that allows them), strongbox puts
## one into the first lost cargo tunnel. Contracts use both.
static func generate(
	world_seed: int, wanted_rooms: PackedInt32Array = PackedInt32Array(), strongbox: bool = false
) -> MineWorld:
	return MineGenerator.new(world_seed, wanted_rooms, strongbox).build()
