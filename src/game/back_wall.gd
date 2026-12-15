class_name BackWall
extends Node2D
## The rock behind the tunnels, drawn as one layer under the tile chunks that moves a little
## slower than they do, so the mine has depth when the camera follows the miner. Drawn at
## world positions, so the lamp shader on the material lights it where it is seen.

## How much slower than the rock in front it moves: 0 not at all, 1 stands still.
const DEPTH: float = 0.12
## Art pixels per world unit: the layer moves in whole art pixels and never shimmers.
const ART: float = 28.0 / 16.0

var atlas: Texture2D
## The part of the world on screen, in world units.
var view_rect: Rect2 = Rect2()
## How far the layer is moved against the world, in world units.
var shift: Vector2 = Vector2.ZERO


## Follows the camera: center of the picture and its size, both in world units.
func follow(camera: Vector2, visible_size: Vector2) -> void:
	var moved: Vector2 = (camera * DEPTH * ART).round() / ART
	var rect: Rect2 = Rect2(camera - visible_size * 0.5, visible_size).grow(MineView.CELL)
	if moved == shift and rect.is_equal_approx(view_rect):
		return
	shift = moved
	view_rect = rect
	queue_redraw()


## Back wall cell (in the moved grid) that covers a world point.
func cell_at(world: Vector2) -> Vector2i:
	return Vector2i(((world - shift) / MineView.CELL).floor())


func _draw() -> void:
	if atlas == null or not view_rect.has_area():
		return
	var cell: float = MineView.CELL
	var first: Vector2i = cell_at(view_rect.position)
	var last: Vector2i = cell_at(view_rect.end)
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var rect: Rect2 = Rect2(Vector2(x, y) * cell + shift, Vector2(cell, cell))
			# Nothing over the sky: the part above the ground is cut off.
			var top_cut: float = maxf(-rect.position.y, 0.0)
			if top_cut >= cell:
				continue
			var row: int = floori((rect.position.y + cell * 0.5) / cell)
			var back: int = MineChunk.back_of(maxi(row, 0))
			var source: Rect2 = TileAtlas.region(
				TileAtlas.BACK_FIRST + back * TileAtlas.VARIANTS + TileAtlas.variant_at(x, y)
			)
			if top_cut > 0.0:
				var art_cut: float = top_cut / cell * source.size.y
				source = Rect2(
					source.position + Vector2(0.0, art_cut), source.size - Vector2(0, art_cut)
				)
				rect = Rect2(rect.position + Vector2(0.0, top_cut), rect.size - Vector2(0, top_cut))
			draw_texture_rect_region(atlas, rect, source, TileAtlas.strata_tint(x, y))
