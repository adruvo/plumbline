class_name MenuPost
extends Control
## What the menu hangs on: a board on two chains that carries the name of the game, and the
## post to which the planks of the menu are nailed. Drawn behind the column it belongs to.

const CHAIN: float = 6.0
const LINK: float = 15.0
const POST: float = 34.0
const ROOM: Vector2 = Vector2(34.0, 4.0)

## The labels on the board, from the first to the last.
var board: Array[Control] = []
## The planks, from the first to the last.
var planks: Array[Control] = []

var _wood: MaterialBox = MaterialBox.create(MaterialBox.Kind.PLANK, 0.0, 0.0)
var _dark: MaterialBox = MaterialBox.create(
	MaterialBox.Kind.PLANK, 0.0, 0.0, Color(0.62, 0.6, 0.62)
)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


## Around everything visible in a list, in the space of this node.
func reach_of(parts: Array[Control]) -> Rect2:
	var found: Rect2 = Rect2()
	var to_here: Transform2D = get_global_transform().affine_inverse()
	for part: Control in parts:
		if not part.is_visible_in_tree():
			continue
		var box: Rect2 = to_here * part.get_global_rect()
		found = box if found.size == Vector2.ZERO else found.merge(box)
	return found


func _draw() -> void:
	var sign_board: Rect2 = reach_of(board)
	var menu: Rect2 = reach_of(planks)
	if menu.size == Vector2.ZERO or sign_board.size == Vector2.ZERO:
		return
	for share: float in [0.16, 0.84]:
		var x: float = menu.position.x + menu.size.x * share - POST * 0.5
		var top: float = sign_board.end.y - 8.0
		draw_style_box(_dark, Rect2(x, top, POST, size.y * 2.0 - top))
	sign_board = sign_board.grow_individual(ROOM.x, ROOM.y, ROOM.x, ROOM.y + 8.0)
	for x: float in [sign_board.position.x + 70.0, sign_board.end.x - 70.0]:
		_draw_chain(x, sign_board.position.y + 8.0)
	draw_rect(
		Rect2(sign_board.position + Vector2(8.0, 12.0), sign_board.size), Color(0.0, 0.0, 0.0, 0.4)
	)
	draw_style_box(_wood, sign_board)


func _draw_chain(x: float, low: float) -> void:
	var y: float = low
	var flat: bool = false
	while y > -LINK * 6.0:
		if flat:
			draw_rect(Rect2(x - 2.0, y - LINK, 4.0, LINK), Color("7d8791"))
		else:
			var link: Rect2 = Rect2(x - CHAIN, y - LINK - 3.0, CHAIN * 2.0, LINK + 6.0)
			draw_rect(link, Color("14161a"), false, 7.0)
			draw_rect(link, Color("5b6570"), false, 3.0)
		flat = not flat
		y -= LINK
