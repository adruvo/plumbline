extends Node
## One picture of every rock of the mine: a single tile, a patch of five by five and a strip of
## what lies beside it, drawn like in the mine. For the question whether a player would take
## something of it for an error.
##
##   godot --path . res://tools/rock_sheet.tscn -- --shots=E:/somewhere

const BLOCK: Vector2i = Vector2i(10, 7)
const ACROSS: int = 3
const ZOOM: float = 2.0
## What a rock mostly lies in, by the layer it comes from.
const GROUNDS: PackedInt32Array = [
	Tiles.DIRT, Tiles.SHALE, Tiles.BASALT, Tiles.FERRITE, Tiles.SINEW
]
const LAST: PackedInt32Array = [
	Tiles.SHALE - 1, Tiles.BASALT - 1, Tiles.FERRITE - 1, Tiles.BONE - 1
]


func _ready() -> void:
	var folder: String = DevTools.argument(DevTools.user_arguments(), "--shots")
	var sim: MineSim = MineSim.new(3)
	sim.world.tiles.fill(Tiles.BEDROCK)
	var kinds: PackedInt32Array = PackedInt32Array()
	for kind: int in range(1, Tiles.COUNT):
		kinds.append(kind)
	for index: int in kinds.size():
		_lay(sim.world, kinds[index], _corner(index))
	var rows: int = ceili(float(kinds.size()) / float(ACROSS)) * BLOCK.y
	var room: SubViewport = SubViewport.new()
	var units: Vector2 = Vector2(BLOCK.x * ACROSS, rows) * MineView.CELL
	room.size = Vector2i(units * ZOOM)
	room.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(ZOOM, ZOOM))
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room)
	var atlas: TileAtlas = TileAtlas.new()
	var picture: ImageTexture = ImageTexture.create_from_image(atlas.color_image)
	for y: int in ceili(float(rows) / MineChunk.SIZE):
		for x: int in ceili(float(BLOCK.x * ACROSS) / MineChunk.SIZE):
			var chunk: MineChunk = MineChunk.new()
			chunk.sim = sim
			chunk.atlas = picture
			chunk.origin = Vector2i(x, y) * MineChunk.SIZE
			chunk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			room.add_child(chunk)
	for index: int in kinds.size():
		var name_tag: Label = Label.new()
		name_tag.text = str(kinds[index])
		name_tag.position = Vector2(_corner(index)) * MineView.CELL
		name_tag.add_theme_font_size_override("font_size", 12)
		room.add_child(name_tag)
	for frame: int in 3:
		await RenderingServer.frame_post_draw
	room.get_texture().get_image().save_png(folder.path_join("rocks.png"))
	get_tree().quit()


func _corner(index: int) -> Vector2i:
	return Vector2i(index % ACROSS * BLOCK.x, index / ACROSS * BLOCK.y)


func _lay(world: MineWorld, kind: int, at: Vector2i) -> void:
	var ground: int = GROUNDS[4]
	for layer: int in LAST.size():
		if kind <= LAST[layer]:
			ground = GROUNDS[layer]
			break
	for y: int in BLOCK.y:
		for x: int in BLOCK.x:
			world.set_tile(at.x + x, at.y + y, ground)
	world.set_tile(at.x + 1, at.y + 2, kind)
	for y: int in 5:
		for x: int in 5:
			world.set_tile(at.x + 3 + x, at.y + 1 + y, kind)
	# The last two of the patch lie at a tunnel.
	world.set_tile(at.x + 8, at.y + 2, Tiles.EMPTY)
	world.set_tile(at.x + 8, at.y + 3, Tiles.EMPTY)
	world.set_tile(at.x + 1, at.y + 3, Tiles.EMPTY)
