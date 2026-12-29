class_name BackWall
extends Node2D
## The rock behind the tunnels, drawn as one layer under the tile chunks that moves a little
## slower than they do, so the mine has depth when the camera follows the miner. Drawn at
## world positions, so the lamp shader on the material lights it where it is seen.

## How much slower than the rock in front it moves: 0 not at all, 1 stands still.
const DEPTH: float = 0.12
## Art pixels per world unit: the layer moves in whole art pixels and never shimmers.
const ART: float = 28.0 / 16.0
## Color its tiles are drawn with, by which the shader knows them.
const MARK: Color = Color(2.0, 1.0, 1.0)
## Cells painted past every side of the screen.
const AHEAD: int = 4

var atlas: Texture2D
## The part of the world on screen, in world units.
var view_rect: Rect2 = Rect2()
## How far the layer is moved against the world, in world units.
var shift: Vector2 = Vector2.ZERO

## The part of the wall that is painted, in cells of the moved grid. It reaches past the screen, so
## most frames only move the layer.
var _painted: Rect2i = Rect2i()
## Rows of the world the wall is behind its place: which layer a cell belongs to hangs on it.
var _rows_off: int = 0
## Where the wall is cut off at the ground, INF while the ground is out of sight.
var _cut: float = INF


## Follows the camera: center of the picture and its size, both in world units.
func follow(camera: Vector2, visible_size: Vector2) -> void:
	var moved: Vector2 = (camera * DEPTH * ART).round() / ART
	view_rect = Rect2(camera - visible_size * 0.5, visible_size).grow(MineView.CELL)
	if moved != shift:
		shift = moved
		position = moved
		if material != null:
			(material as ShaderMaterial).set_shader_parameter("moved_by", moved)
	var first: Vector2i = cell_at(view_rect.position)
	var last: Vector2i = cell_at(view_rect.end)
	var wanted: Rect2i = Rect2i(first, last - first + Vector2i.ONE)
	var rows_off: int = floori((shift.y + MineView.CELL * 0.5) / MineView.CELL)
	var cut: float = shift.y if float(first.y) * MineView.CELL + shift.y < 0.0 else INF
	if _painted.encloses(wanted) and rows_off == _rows_off and cut == _cut:
		return
	_painted = wanted.grow_individual(AHEAD, AHEAD, AHEAD, AHEAD)
	_rows_off = rows_off
	_cut = cut
	queue_redraw()


## Back wall cell (in the moved grid) that covers a world point.
func cell_at(world: Vector2) -> Vector2i:
	return Vector2i(((world - shift) / MineView.CELL).floor())


func _draw() -> void:
	if atlas == null or not _painted.has_area():
		return
	var cell: float = MineView.CELL
	for y: int in range(_painted.position.y, _painted.end.y):
		var top: float = float(y) * cell
		# Nothing over the sky: the part above the ground is cut off.
		var top_cut: float = maxf(-(top + shift.y), 0.0)
		if top_cut >= cell:
			continue
		var back: int = MineChunk.back_of(maxi(y + _rows_off, 0))
		var kind: int = TileAtlas.BACK_FIRST + back * TileAtlas.VARIANTS
		for x: int in range(_painted.position.x, _painted.end.x):
			var rect: Rect2 = Rect2(float(x) * cell, top, cell, cell)
			var source: Rect2 = TileAtlas.region(kind + TileAtlas.variant_at(x, y))
			if top_cut > 0.0:
				var art_cut: float = top_cut / cell * source.size.y
				source = Rect2(
					source.position + Vector2(0.0, art_cut), source.size - Vector2(0, art_cut)
				)
				rect = Rect2(rect.position + Vector2(0.0, top_cut), rect.size - Vector2(0, top_cut))
			draw_texture_rect_region(atlas, rect, source, MARK)
