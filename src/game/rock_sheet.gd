class_name RockSheet
extends Node2D
## The rock of a mine on screen: tile chunks that are painted when the camera comes near them.
## MineView gives it the shader that lights them.

## Chunks painted for the first time in one frame, at most.
const PER_FRAME: int = 10

var sim: MineSim

var _chunks: Dictionary[Vector2i, MineChunk] = {}
var _shown_rows: Vector2i = Vector2i(1, 0)
## Chunks that should be on screen and wait for their turn to be painted, nearest first.
var _to_show: Array[Vector2i] = []


## Shows a (new) mine. Every chunk is drawn anew when the camera comes near, see follow.
func bind(mine: MineSim, atlas: ImageTexture, hosts: PackedByteArray) -> void:
	sim = mine
	if _chunks.is_empty():
		_make_chunks(atlas)
	var beds: PackedInt32Array = sim.world.beds().map()
	for chunk: MineChunk in _chunks.values():
		chunk.sim = sim
		chunk.beds = beds
		chunk.hosts = hosts
		chunk.visible = false
		chunk.queue_redraw()
	_shown_rows = Vector2i(1, 0)


## The same chunks serve every mine: all mines have the same size.
func _make_chunks(atlas: ImageTexture) -> void:
	var first: int = -MineView.MARGIN_TILES / MineChunk.SIZE
	var last_x: int = (MineWorld.WIDTH + MineView.MARGIN_TILES) / MineChunk.SIZE
	var last_y: int = (MineWorld.HEIGHT + 8) / MineChunk.SIZE
	for chunk_y: int in range(0, last_y + 1):
		for chunk_x: int in range(first, last_x + 1):
			var chunk: MineChunk = MineChunk.new()
			chunk.atlas = atlas
			chunk.origin = Vector2i(chunk_x, chunk_y) * MineChunk.SIZE
			chunk.use_parent_material = true
			add_child(chunk)
			_chunks[Vector2i(chunk_x, chunk_y)] = chunk


## Opens the lift shaft from the winch the cable hangs on up to the sky, or closes it.
func open_lift(open: bool) -> void:
	for chunk: MineChunk in _chunks.values():
		chunk.lift_row = sim.anchor.y if open else -1
		if (
			chunk.origin.x <= MineWorld.SHAFT_X
			and chunk.origin.x + MineChunk.SIZE >= MineWorld.SHAFT_X
		):
			chunk.queue_redraw()


## Only rows of chunks near the screen are shown, and so drawn: painting all of a deep mine
## at once would stop the game for a moment. One row ahead, so nothing pops up. A chunk is
## painted when it is first shown, so a new mine shows a few per frame, nearest first.
func follow(camera: Vector2, height: float) -> void:
	var span: float = MineView.CELL * float(MineChunk.SIZE)
	var rows: Vector2i = Vector2i(
		floori((camera.y - height * 0.5) / span) - 1, floori((camera.y + height * 0.5) / span) + 1
	)
	if rows != _shown_rows:
		_shown_rows = rows
		_to_show.clear()
		for key: Vector2i in _chunks:
			var wanted: bool = key.y >= rows.x and key.y <= rows.y
			if not wanted:
				_chunks[key].visible = false
			elif not _chunks[key].visible:
				_to_show.append(key)
		var middle: Vector2 = camera / span
		_to_show.sort_custom(
			func(a: Vector2i, b: Vector2i) -> bool:
				return (
					Vector2(a).distance_squared_to(middle) < Vector2(b).distance_squared_to(middle)
				)
		)
	# A row that is still below the screen has time: two of it a frame.
	var most: int = PER_FRAME if _to_show.size() > PER_FRAME else 2
	for key: Vector2i in _to_show.slice(0, most):
		_chunks[key].visible = true
	_to_show = _to_show.slice(most)


## A tile changed: its picture and the edges of the ones beside it.
func redraw_around(cell: Vector2i) -> void:
	for offset: Vector2i in [
		Vector2i.ZERO, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT
	]:
		var at: Vector2i = cell + offset
		var key: Vector2i = Vector2i(
			floori(float(at.x) / float(MineChunk.SIZE)), floori(float(at.y) / float(MineChunk.SIZE))
		)
		if _chunks.has(key):
			_chunks[key].queue_redraw()
