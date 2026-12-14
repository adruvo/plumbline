class_name MineChunk
extends Node2D
## Draws one block of tiles from the atlas. Redrawn only when a tile in it changes;
## the lighting shader on the material does the rest every frame.

const SIZE: int = 8
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var sim: MineSim
var atlas: Texture2D
var origin: Vector2i = Vector2i.ZERO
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
			var tint: Color = TileAtlas.strata_tint(x, y)
			var see_through: bool = kind == Tiles.EMPTY or Tiles.falls(kind)
			if see_through:
				var back: int = back_of(y)
				_tile(rect, TileAtlas.BACK_FIRST + back * TileAtlas.VARIANTS + variant, tint)
			if kind == Tiles.EMPTY:
				for side: int in 4:
					var next: Vector2i = Vector2i(x, y) + SIDES[side]
					var beside: int = _kind(next.x, next.y)
					if beside != Tiles.EMPTY and not Tiles.falls(beside):
						_tile(rect, TileAtlas.SHADE_FIRST + side)
				_draw_drops(x, y, rect)
				continue
			_tile(
				rect,
				kind * TileAtlas.VARIANTS + variant,
				Color.WHITE if Tiles.falls(kind) else tint
			)
			if not Tiles.falls(kind):
				for side: int in 4:
					var next: Vector2i = Vector2i(x, y) + SIDES[side]
					var beside: int = _kind(next.x, next.y)
					if beside == Tiles.EMPTY or Tiles.falls(beside):
						_tile(rect, TileAtlas.EDGE_FIRST + side)
			var health: float = sim.tile_health(x, y) if MineWorld.in_grid(x, y) else 1.0
			if health < 1.0:
				_tile(rect, TileAtlas.CRACK_FIRST + clampi(int((1.0 - health) * 3.0), 0, 2))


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
