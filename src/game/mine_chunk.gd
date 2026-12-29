class_name MineChunk
extends Node2D
## Draws one block of tiles from the atlas. Redrawn only when a tile in it changes;
## the lighting shader on the material does the rest every frame.

## Pictures on the wall stay behind the ore and the dangers: darker and a little cool.
const DECOR_TINT: Color = Color(0.56, 0.58, 0.64)
## Small, so that a blast does not paint much rock that has not changed.
const SIZE: int = 4
## The rock around things that are painted into it.
const HOSTS: Dictionary[int, int] = {
	Tiles.GAS: Tiles.SHALE,
	Tiles.RELIC: Tiles.STONE,
	Tiles.CRYSTAL: Tiles.HARDROCK,
	Tiles.VENT: Tiles.BASALT,
	Tiles.MAGMA: Tiles.BASALT,
	Tiles.GLAND: Tiles.BONE,
}
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var sim: MineSim
var atlas: Texture2D
var origin: Vector2i = Vector2i.ZERO
## The bed of every tile, and the ground around ore that lies in one, see
## MineView.bind. Shared by all chunks.
var beds: PackedInt32Array = PackedInt32Array()
var hosts: PackedByteArray = PackedByteArray()
## Last row of the lift shaft the heart rides up in, drawn open. -1 for none.
var lift_row: int = -1


func _draw() -> void:
	if sim == null:
		return
	var cell: float = MineView.CELL
	for y: int in range(origin.y, origin.y + SIZE):
		for x: int in range(origin.x, origin.x + SIZE):
			var kind: int = _kind(x, y)
			var rect: Rect2 = Rect2(float(x) * cell, float(y) * cell, cell, cell)
			var variant: int = TileAtlas.variant_at(x, y)
			# The rock behind open cells is BackWall, a layer that moves slower than this one.
			if kind == Tiles.EMPTY:
				_draw_open(x, y, rect)
				continue
			var host: int = _host(x, y)
			if host == 0:
				_draw_rock(x, y, kind, rect)
			else:
				_tile(rect, host * TileAtlas.VARIANTS + variant)
			if kind != Tiles.BOULDER:
				_draw_rims(x, y, kind, rect)
			if host != 0:
				_tile(rect, _gem(kind, variant))
			var health: float = sim.tile_health(x, y) if MineWorld.in_grid(x, y) else 1.0
			if health < 1.0:
				_tile(rect, TileAtlas.CRACK_FIRST + clampi(int((1.0 - health) * 3.0), 0, 2))


## A tile that is its own rock. Glowing rock shows how far its patch goes at each of its corners.
func _draw_rock(x: int, y: int, kind: int, rect: Rect2) -> void:
	var piece: int = TileAtlas.GROWN_FIRST + GrownTiles.at(x, y)
	if kind == Tiles.NERVE:
		_tile(rect, piece + GrownTiles.EMBER_CELLS)
		return
	if kind == Tiles.EMBER:
		_tile(rect, piece + GrownTiles.COALS_FIRST)
		return
	if kind != Tiles.HOTROCK:
		_tile(rect, kind * TileAtlas.VARIANTS + TileAtlas.variant_at(x, y))
		return
	var half: float = float(GrownTiles.HALF)
	for corner: int in 4:
		var way: Vector2i = Vector2i(1 if corner % 2 == 1 else -1, 1 if corner > 1 else -1)
		var shape: int = GrownTiles.corner_of(
			_glows(x + way.x, y), _glows(x, y + way.y), _glows(x + way.x, y + way.y)
		)
		var part: Rect2 = Rect2(half * float(corner % 2), half * float(corner / 2), half, half)
		var source: Rect2 = TileAtlas.region(piece + shape * GrownTiles.TILES)
		_piece(rect, source, part, rect.size.x / float(TileAtlas.CELL))


func _glows(x: int, y: int) -> bool:
	var kind: int = _kind(x, y)
	return kind == Tiles.HOTROCK or kind == Tiles.MAGMA


## An open cell: a picture on the back wall now and then, the shadow of the rock around it
## and ore lying on the floor.
func _draw_open(x: int, y: int, rect: Rect2) -> void:
	var open: Array[bool] = []
	for side: int in 4:
		var next: Vector2i = Vector2i(x, y) + SIDES[side]
		open.append(_is_open(next.x, next.y))
	# The wall of a journey's place is painted, see JourneyView.
	if y > 0 and sim.journey.place_at(Vector2i(x, y)) < 0:
		var decor: int = BackDecor.pick(_decor_set(x, y), x, y, not open[0], not open[2])
		if decor >= 0:
			_tile(rect, decor, DECOR_TINT)
	for side: int in 4:
		if not open[side]:
			_tile(rect, TileAtlas.SHADE_FIRST + side)
	_draw_drops(x, y, rect)


## The rims of a rock toward open cells, its worn corners and the joints to other rock.
func _draw_rims(x: int, y: int, kind: int, rect: Rect2) -> void:
	var open: Array[bool] = []
	var own: int = _material_at(x, y)
	# The rock that can bite into this one from each side, -1 for none.
	var foreign: Array[int] = []
	for side: int in 4:
		var next: Vector2i = Vector2i(x, y) + SIDES[side]
		var beside: int = _kind(next.x, next.y)
		var is_open: bool = is_gap(beside)
		open.append(is_open)
		foreign.append(-1)
		if is_open:
			var shape: int = TileAtlas.variant_at(x * 3 + side, y * 5)
			_tile(rect, TileAtlas.EDGE_FIRST + side * TileAtlas.VARIANTS + shape)
			continue
		var other: int = _material_at(next.x, next.y)
		if other == own:
			continue
		if is_built(beside) or is_built(kind):
			_tile(rect, TileAtlas.SEAM_FIRST + side)
		elif other > own:
			_draw_teeth(x, y, side, other, rect)
		else:
			foreign[side] = other
	for corner: int in 4:
		var before: int = (corner + 3) % 4
		if open[corner] and open[before]:
			_tile(rect, TileAtlas.CORNER_FIRST + corner)
		elif foreign[corner] >= 0 and foreign[corner] == foreign[before]:
			_draw_worn(x, y, corner, foreign[corner], rect)


## What a tile beside a rock counts as an opening: air, and a boulder that lies in it. A heap
## of gravel fills its place.
static func is_gap(kind: int) -> bool:
	return kind == Tiles.EMPTY or kind == Tiles.BOULDER


## Made by people or by magnets, not grown: it keeps its straight edges and a joint round it.
static func is_built(kind: int) -> bool:
	match kind:
		Tiles.SEAL, Tiles.GATE, Tiles.LOCK, Tiles.TIMBER, Tiles.MAGNET, Tiles.SPARK, Tiles.PULSE:
			return true
	return false


## The outer corner of a vein is worn round: the rock beside it bites a few steps into it.
func _draw_worn(x: int, y: int, corner: int, beside: int, rect: Rect2) -> void:
	var source: Rect2 = TileAtlas.region(
		beside * TileAtlas.VARIANTS + TileAtlas.variant_at(x, y + corner)
	)
	var pixel: float = rect.size.x / float(TileAtlas.CELL)
	var roll: int = absi((x * 73856093) ^ (y * 19349663) ^ (corner * 83492791))
	var wide: int = 7 + roll % 5
	var row: int = 0
	while row < 9 and wide > 0:
		var high: int = 1 + (roll >> (row + 3)) % 2
		var at: Vector2i = Vector2i(0, row)
		if corner == 1 or corner == 2:
			at.x = TileAtlas.CELL - wide
		if corner >= 2:
			at.y = TileAtlas.CELL - row - high
		_piece(rect, source, Rect2(Vector2(at), Vector2(wide, high)), pixel)
		row += high
		wide -= 1 + (roll >> (row + 9)) % 3


## A part of a tile of another rock, laid over this one at the same place.
func _piece(rect: Rect2, source: Rect2, part: Rect2, pixel: float) -> void:
	draw_texture_rect_region(
		atlas,
		Rect2(rect.position + part.position * pixel, part.size * pixel),
		Rect2(source.position + part.position, part.size)
	)


## Two kinds of rock grow into each other: teeth of the neighbour reach over the border,
## so a vein has a grown shape and not the straight edge of the grid.
func _draw_teeth(x: int, y: int, side: int, beside: int, rect: Rect2) -> void:
	var source: Rect2 = TileAtlas.region(
		beside * TileAtlas.VARIANTS + TileAtlas.variant_at(x + side, y)
	)
	var pixel: float = rect.size.x / float(TileAtlas.CELL)
	var along: int = 0
	var roll: int = absi((x * 92837111) ^ (y * 689287499) ^ (side * 283923481))
	while along < TileAtlas.CELL:
		roll = (roll * 1103515245 + 12345) & 0x7fffffff
		var wide: int = mini(2 + (roll >> 8) % 5, TileAtlas.CELL - along)
		var deep: int = (roll >> 16) % 7
		if deep > 0:
			var part: Rect2 = Rect2(along, 0, wide, deep)
			match side:
				1:
					part = Rect2(TileAtlas.CELL - deep, along, deep, wide)
				2:
					part = Rect2(along, TileAtlas.CELL - deep, wide, deep)
				3:
					part = Rect2(0, along, deep, wide)
			_piece(rect, source, part, pixel)
		along += wide


## The rock a tile is made of: ore, gas, a chest or a gland lies in its host rock and has no
## joint to it.
static func material(kind: int) -> int:
	if HOSTS.has(kind):
		return HOSTS[kind]
	var ore: int = Tiles.ore_index(kind)
	return TilePalette.ORE_HOSTS[ore] if ore >= 0 else kind


func _material_at(x: int, y: int) -> int:
	var host: int = _host(x, y)
	return host if host != 0 else material(_kind(x, y))


## The bed ore or a chest lies in, 0 for what is painted with its own rock around it.
func _host(x: int, y: int) -> int:
	if y < 0 or x < 0 or x >= MineWorld.WIDTH:
		return 0
	var at: int = y * MineWorld.WIDTH + x
	if at >= hosts.size() or hosts[at] == 0:
		return 0
	return hosts[at] if _gem(_kind(x, y), 0) >= 0 else 0


## The cell of what lies in a bed, -1 for anything that is its own rock.
static func _gem(kind: int, variant: int) -> int:
	if kind == Tiles.RELIC:
		return TileAtlas.CHEST_CELL
	if kind == Tiles.GLAND:
		return TileAtlas.SAC_CELL
	var ore: int = TileAtlas.GEMS.find(Tiles.ore_index(kind))
	return TileAtlas.GEM_FIRST + ore * TileAtlas.VARIANTS + variant if ore >= 0 else -1


## The ground around every piece of ore, chest and gland in a bed: what most of its neighbours
## are.
static func hosts_of(world: MineWorld) -> PackedByteArray:
	var hosts: PackedByteArray = PackedByteArray()
	hosts.resize(MineWorld.WIDTH * MineBeds.ROWS)
	for at: int in hosts.size():
		var kind: int = world.tiles[at]
		if kind != Tiles.RELIC and kind != Tiles.GLAND and Tiles.ore_index(kind) < 0:
			continue
		var cell: Vector2i = MineWorld.cell_of(at)
		var in_bed: bool = cell.y < MineBeds.UPPER_ROWS or cell.y >= MineWorld.LAYER5_ROW
		if in_bed and _gem(kind, 0) >= 0:
			hosts[at] = _ground_around(world, cell)
	return hosts


static func _ground_around(world: MineWorld, cell: Vector2i) -> int:
	var votes: Dictionary[int, int] = {}
	var best: int = 0
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var kind: int = world.tile(cell.x + dx, cell.y + dy)
			if not BedTable.is_ground(kind, cell.y):
				continue
			var before: int = votes.get(kind, 0)
			votes[kind] = before + (3 if absi(dx) + absi(dy) == 1 else 1)
			if best == 0 or votes[kind] > votes[best]:
				best = kind
	return best


func _decor_set(x: int, y: int) -> int:
	var at: int = y * MineWorld.WIDTH + clampi(x, 0, MineWorld.WIDTH - 1)
	var bed: int = beds[at] if at < beds.size() else BedTable.NONE
	return BackDecor.set_of(back_of(y), bed)


func _is_open(x: int, y: int) -> bool:
	var beside: int = _kind(x, y)
	return is_gap(beside)


func _kind(x: int, y: int) -> int:
	if x == MineWorld.SHAFT_X and y <= lift_row:
		return Tiles.EMPTY
	return sim.world.tile(x, y)


## Which rock stands behind the open cells of a row, see TileAtlas.BACKS.
static func back_of(y: int) -> int:
	if y < MineWorld.LAYER2_ROW:
		return 0
	if y < MineWorld.LAYER3_ROW:
		return 1
	if y >= MineWorld.LAYER5_ROW:
		return 5
	if y < MineWorld.KILN_ROW:
		return 2
	return 3 if y < MineWorld.LAYER4_ROW else 4


func _tile(rect: Rect2, cell: int, tint: Color = Color.WHITE) -> void:
	draw_texture_rect_region(atlas, rect, TileAtlas.region(cell), tint)


func _draw_drops(x: int, y: int, rect: Rect2) -> void:
	if not MineWorld.in_grid(x, y):
		return
	var key: int = MineWorld.index(x, y)
	if not sim.drops.has(key):
		return
	var pile: PackedInt32Array = sim.drops[key]
	for ore: int in range(Tiles.ORE_COUNT - 1, -1, -1):
		if pile[ore] > 0:
			_tile(rect, TileAtlas.DROP_CELL, TileAtlas.ore_color(ore))
			return
