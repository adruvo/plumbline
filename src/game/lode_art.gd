class_name LodeArt
extends RefCounted
## The rooms of the lodes, see LodeTable: threads of ore run through the walls and all of them
## towards the lump, so that a glance along them tells where it lies. A seam has props of an old
## working in it. TaleArt keeps the pictures.

const TILE: int = TaleArt.TILE
## Tiles from the lump at which the threads end.
const REACH: float = 5.0
const WALLS: String = "B#HMGN"


static func furnish(canvas: PixelCanvas, kind: int) -> void:
	var layer: int = maxi(LodeTable.LUMP_ROOMS.find(kind) + 1, LodeTable.FIRST_LAYER)
	var good: Color = TileAtlas.ore_color(Tiles.ore_index(RoomTable.GOOD_ORE[layer - 1]))
	var is_seam: bool = kind == RoomTable.SEAM
	var size: Vector2i = RoomTable.size(kind)
	var heart: Vector2 = Vector2(size) * 0.5
	if not is_seam:
		heart = Vector2(LodeTable.LUMP_AT[layer - 1]) + Vector2(0.5, 0.5)
		var ramp: PackedColorArray = [good.darkened(0.5), good.darkened(0.15), good.lightened(0.3)]
		for y: int in size.y * TILE:
			for x: int in size.x * TILE:
				if WALLS.contains(RoomTable.mark(kind, x / TILE, y / TILE)):
					_thread(canvas, x, y, heart, ramp)
		return
	for x: int in [2, 6]:
		canvas.post(TILE * x + 4, TILE * 3 + 2, 4, TILE * 2 - 2, SurfaceArt.WOOD_OLD)
	canvas.board(TILE * 2 - 4, TILE * 3 + 1, TILE * 5, 4, SurfaceArt.WOOD_OLD)
	canvas.beam(
		Vector2i(TILE * 2 + 6, TILE * 4), Vector2i(TILE * 3 + 4, TILE * 3 + 4), 2, SurfaceArt.WOOD
	)


static func _thread(
	canvas: PixelCanvas, x: int, y: int, heart: Vector2, ramp: PackedColorArray
) -> void:
	var gap: Vector2 = Vector2(x, y) / float(TILE) - heart
	var far: float = gap.length() / REACH
	if far > 1.0:
		return
	# Rays that wander: thick at the lump, a hair at the end.
	var turn: float = gap.angle() + 0.35 * sin(gap.length() * 2.6) + 0.12 * sin(gap.length() * 7.0)
	var ray: float = absf(sin(turn * 4.0)) * gap.length()
	var wide: float = lerpf(0.13, 0.03, far)
	if ray < wide:
		canvas.dot(x, y, PixelCanvas.blend(ramp, 1.0 - ray / wide - far * 0.4, x, y))
