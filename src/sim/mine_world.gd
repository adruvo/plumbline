class_name MineWorld
extends RefCounted
## The tile grid of one descent. Row 0 is the first row of ground, row -1 is the surface
## the miner walks on. Outside the grid everything is bedrock, above it everything is open
## sky. MineGenerator fills it from a seed.

## See MineRows.
const WIDTH: int = MineRows.WIDTH
const HEIGHT: int = MineRows.HEIGHT
const SHAFT_X: int = MineRows.SHAFT_X
const SURFACE_ROW: int = MineRows.SURFACE_ROW
const LAYER2_ROW: int = MineRows.LAYER2_ROW
const SEAL_ROW: int = MineRows.SEAL_ROW
const LAYER3_ROW: int = MineRows.LAYER3_ROW
const HALL_ROWS: int = MineRows.HALL_ROWS
const KILN_ROW: int = MineRows.KILN_ROW
const GATE_ROW: int = MineRows.GATE_ROW
const LAYER4_ROW: int = MineRows.LAYER4_ROW
const VAULT_ROW: int = MineRows.VAULT_ROW
const LOCK_ROW: int = MineRows.LOCK_ROW
const LAYER5_ROW: int = MineRows.LAYER5_ROW
const LIVING_ROW: int = MineRows.LIVING_ROW
const HEART_ROW: int = MineRows.HEART_ROW
const STATION: Vector2i = MineRows.STATION
const DEEP_STATION: Vector2i = MineRows.DEEP_STATION
const HEART_STATION: Vector2i = MineRows.HEART_STATION
const LANDING: Vector2i = MineRows.LANDING
const STATIONS: Array[Vector2i] = MineRows.STATIONS

var tiles: PackedByteArray = PackedByteArray()
## Counts every changed tile, so that answers about the rock can be kept until it changes.
var changes: int = 0
var seed_value: int = 0
## See NatureTable.
var nature: int = NatureTable.PLAIN
## Set pieces as (kind, x, y, 0) with the top left corner, from top to bottom.
var rooms: Array[Vector4i] = []
## Item kind by tile index.
var items: Dictionary[int, int] = {}
## Tile indices that start under water.
var water: PackedInt32Array = PackedInt32Array()
## Ore piles lying around by tile index.
var loot: Dictionary[int, PackedInt32Array] = {}
## Open cells that a valve shuts on a beat.
var valves: Array[Vector2i] = []
## Where the heart of the mine lies.
var heart: Vector2i = Vector2i(SHAFT_X, HEART_ROW)

## A skin is stretched over a hole somewhere, see MineFork.
var has_skin: bool = false

## There is a winch in a gallery at the top of layer 2, see CareerGenerator.
var has_landing: bool = false
## Magnet rock stands in layer 2 already, as in every iron mine.
var has_rib: bool = false

## How its beds are laid, see MineBeds.
var bed_plan: MineBeds.Plan = MineBeds.Plan.THICK

var _beds: MineBeds


func _init() -> void:
	tiles.resize(WIDTH * HEIGHT)


static func index(x: int, y: int) -> int:
	return y * WIDTH + x


static func cell_of(at: int) -> Vector2i:
	return Vector2i(at % WIDTH, at / WIDTH)


static func in_grid(x: int, y: int) -> bool:
	return x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT


## Layer number 1..5 of a row.
static func layer_of(y: int) -> int:
	return MineRows.layer_of(y)


## First row in which magnet rock grips a cable: none lies above it.
func magnets_from() -> int:
	return LAYER2_ROW if nature == NatureTable.IRON or has_rib else LAYER3_ROW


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
		changes += 1


## Rows a miner digs through from the winch at anchor: (first, last).
static func range_below(anchor: Vector2i) -> Vector2i:
	if anchor == HEART_STATION:
		return Vector2i(LAYER5_ROW, HEIGHT - 3)
	if anchor == DEEP_STATION:
		return Vector2i(LAYER4_ROW, LAYER5_ROW)
	if anchor == STATION:
		return Vector2i(LAYER3_ROW, LAYER4_ROW)
	if anchor == LANDING:
		return Vector2i(LAYER2_ROW, LAYER3_ROW)
	return Vector2i(0, LAYER3_ROW)


## True for a cell with a tile of this kind on one of its four sides.
func beside(x: int, y: int, kind: int) -> bool:
	return (
		tile(x - 1, y) == kind
		or tile(x + 1, y) == kind
		or tile(x, y - 1) == kind
		or tile(x, y + 1) == kind
	)


## True for a cell with hot rock on one of its four sides.
func beside_hot(x: int, y: int) -> bool:
	return (
		Tiles.is_hot(tile(x - 1, y))
		or Tiles.is_hot(tile(x + 1, y))
		or Tiles.is_hot(tile(x, y - 1))
		or Tiles.is_hot(tile(x, y + 1))
	)


## Where its beds lie. Worked out once, when somebody asks.
func beds() -> MineBeds:
	if _beds == null:
		_beds = MineBeds.new(seed_value, bed_plan)
	return _beds


func count_of(kind: int) -> int:
	return tiles.count(kind)


func cells_of(kind: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var at: int = tiles.find(kind)
	while at >= 0:
		cells.append(cell_of(at))
		at = tiles.find(kind, at + 1)
	return cells


func duplicate_world() -> MineWorld:
	var copy: MineWorld = MineWorld.new()
	copy.tiles = tiles.duplicate()
	copy.seed_value = seed_value
	copy.nature = nature
	copy.rooms = rooms.duplicate()
	copy.items = items.duplicate()
	copy.water = water.duplicate()
	copy.loot = loot.duplicate(true)
	copy.valves = valves.duplicate()
	copy.heart = heart
	copy.has_skin = has_skin
	copy.has_landing = has_landing
	copy.has_rib = has_rib
	copy.bed_plan = bed_plan
	return copy


## wanted_rooms are placed for sure (in the first layer that allows them), strongbox puts
## one into the first lost cargo tunnel. Contracts use both.
static func generate(
	world_seed: int, wanted_rooms: PackedInt32Array = PackedInt32Array(), strongbox: bool = false
) -> MineWorld:
	var upper: MineWorld = MineGenerator.new(world_seed, wanted_rooms, strongbox).build()
	return DeepGenerator.new(VaultGenerator.new(upper).build()).build()


## A mine of some nature, with the newer rooms and the nests in it: everything but the first
## contracts, which are fixed mines of the old kind. fixed: a later contract, which has the
## newer rooms but not the beds and rooms that came after them.
static func generate_charted(
	world_seed: int,
	kind: int = NatureTable.PLAIN,
	wanted_rooms: PackedInt32Array = PackedInt32Array(),
	fixed: bool = false
) -> MineWorld:
	var world: MineWorld = NatureGenerator.new(generate(world_seed), kind, wanted_rooms).build()
	if fixed:
		return world
	TopsoilGenerator.new(world).build()
	return VerbGenerator.build(LivingGenerator.new(world).build())


## A mine of a career: with Slate Landing, and a common one with something of the others in it.
static func generate_career(world_seed: int, kind: int = NatureTable.PLAIN) -> MineWorld:
	return CareerGenerator.new(generate_charted(world_seed, kind)).build()


## The mine over the Old Drum, see DrumRules.
static func generate_drum(world_seed: int) -> MineWorld:
	var world: MineWorld = NatureGenerator.new(generate(world_seed), NatureTable.PLAIN).build()
	world.bed_plan = MineBeds.Plan.DRUM
	TopsoilGenerator.new(world).build()
	VerbGenerator.build(LivingGenerator.new(world).build())
	return DrumGenerator.new(world).build()


## One round of the endless mine, see EndlessRules. Every round has another nature.
static func generate_endless(world_seed: int, number: int) -> MineWorld:
	var upper: MineWorld = VaultGenerator.new(MineGenerator.new(world_seed).build()).build()
	var world: MineWorld = DeepGenerator.new(upper).build(true)
	NatureGenerator.new(world, EndlessRules.nature(number)).build()
	EndlessRules.mix(world, number)
	return VerbGenerator.build(LivingGenerator.new(world).build())
