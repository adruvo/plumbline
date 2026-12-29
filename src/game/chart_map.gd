class_name ChartMap
extends Control
## The cross-section of a mine as an old survey drawing, one dot per tile: where it is open,
## wet, hot, magnetic or alive. Ore and chests are not on it, and a room is one dark chamber: its
## walls and floors drawn dot by dot looked like letters.

const DOT: float = 3.0
const PAPER: Color = Color("2a211c")
const OPEN: Color = Color("0d0b0c")
const WATER: Color = Color("3f9fd0")
const FRAME: Color = Color("b8862b")
## Rock by layer, from the surface down.
const ROCK: Array[Color] = [
	Color("5d4634"), Color("3f5555"), Color("463a44"), Color("3d4056"), Color("5c3c44")
]
const MARKS: Dictionary[int, Color] = {
	Tiles.BEDROCK: Color("b3a391"),
	Tiles.STEELROCK: Color("98a3b5"),
	Tiles.SEAL: Color("ffd66b"),
	Tiles.GATE: Color("ffd66b"),
	Tiles.LOCK: Color("ffd66b"),
	Tiles.HOTROCK: Color("ff7a1e"),
	Tiles.MAGMA: Color("ffb35c"),
	Tiles.MAGNET: Color("a99aff"),
	Tiles.SPARK: Color("7df9ff"),
	Tiles.GLAND: Color("c9e052"),
	Tiles.NEST: Color("f3e3b8"),
	Tiles.SINEW: Color("a8506a"),
	Tiles.BUD: Color("ff9aa0"),
	Tiles.FLESH: Color("7a3640"),
	Tiles.GILL: Color("2f6a62"),
	Tiles.NERVE: Color("4a5290"),
	Tiles.COMB: Color("8a6424"),
	Tiles.WOUND: Color("5f7f7a"),
}

## Screen units per tile. A phone card is lower and draws the map smaller.
var dot: float = DOT

var _texture: ImageTexture
var _winches: Array[Vector2i] = MineWorld.STATIONS.duplicate()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(MineWorld.WIDTH, MineWorld.HEIGHT) * dot
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func show_world(world: MineWorld) -> void:
	_texture = ImageTexture.create_from_image(draw_world(world))
	_winches = MineWorld.STATIONS.duplicate()
	if world.has_landing:
		_winches.append(MineWorld.LANDING)
	queue_redraw()


## Runs on any thread: touches nothing but the world.
static func draw_world(world: MineWorld) -> Image:
	var image: Image = Image.create_empty(
		MineWorld.WIDTH, MineWorld.HEIGHT, false, Image.FORMAT_RGB8
	)
	for y: int in MineWorld.HEIGHT:
		var rock: Color = ROCK[clampi(MineWorld.layer_of(y), 1, ROCK.size()) - 1]
		for x: int in MineWorld.WIDTH:
			var kind: int = world.tile(x, y)
			var color: Color = MARKS.get(kind, rock)
			if kind == Tiles.EMPTY:
				color = OPEN
			elif not MARKS.has(kind) and (x * 7 + y * 13) % 5 == 0:
				color = color.lightened(0.05)
			image.set_pixel(x, y, color)
	for key: int in world.water:
		var at: Vector2i = MineWorld.cell_of(key)
		image.set_pixel(at.x, at.y, WATER)
	for room: Vector4i in world.rooms:
		_draw_room(image, Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x)))
	return image


## Dark, with the corners rounded off.
static func _draw_room(image: Image, area: Rect2i) -> void:
	image.fill_rect(area.grow_individual(-1, 0, -1, 0), OPEN)
	image.fill_rect(area.grow_individual(0, -1, 0, -1), OPEN)


func _draw() -> void:
	var sheet: Rect2 = Rect2(Vector2.ZERO, Vector2(MineWorld.WIDTH, MineWorld.HEIGHT) * dot)
	draw_rect(sheet.grow(5.0), FRAME.darkened(0.45))
	draw_rect(sheet.grow(2.0), PAPER)
	if _texture != null:
		draw_texture_rect(_texture, sheet, false)
	# The winches: a lamp in every hall.
	for station: Vector2i in _winches:
		var at: Vector2 = (Vector2(station) + Vector2(0.5, 0.0)) * dot
		draw_rect(Rect2(at - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), PAPER)
		draw_rect(Rect2(at - Vector2(2.5, 2.5), Vector2(5.0, 5.0)), Color("ffd66b"))
