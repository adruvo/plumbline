class_name KeeperSays
extends PanelContainer
## The old keeper on his bench says one thing before each of the first trips: what may wait
## down there. The words stand beside his head and stay readable while the miner goes down.

const SECONDS: float = 8.5
const WAIT: float = 0.7
const WIDTH: float = 430.0
## His head in tiles, from the mouth of the shaft.
const HEAD: Vector2 = Vector2(18.6, -1.75)
const TOP: float = 60.0
const GAP: float = 10.0
const TAIL: Vector2 = Vector2(22.0, 20.0)
const KEYS: PackedStringArray = [
	"KEEPER_MAP", "KEEPER_CHEST", "KEEPER_TREMOR", "KEEPER_KNOCK", "KEEPER_VEIN"
]

var _words: Label
var _age: float = -1.0
var _head_at: float = 70.0
## 0 beside his head .. 1 at the edge of the screen.
var _side: float = 0.0
var _points: bool = true


func _ready() -> void:
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_words = Label.new()
	_words.theme_type_variation = &"TipLabel"
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD
	_words.custom_minimum_size.x = WIDTH
	add_child(_words)
	add_to_group(Toast.AVOID)


func is_talking() -> bool:
	return visible


## Call every frame. quiet: something else is on the screen.
func refresh(delta: float, view: MineView, hud: GameHud, quiet: bool) -> void:
	var sim: MineSim = view.sim
	var trip: int = sim.first.opening - 1
	if _age < 0.0:
		var waits: bool = (
			trip >= 0 and trip < KEYS.size() and sim.at_surface() and sim.move_left == 0
		)
		if waits and not quiet and sim.away == 0 and hud.profile.claim_hint(KEYS[trip]):
			_words.text = tr(KEYS[trip])
			_age = 0.0
			_side = 0.0
		return
	_age += delta
	if _age > SECONDS or sim.state != MineSim.State.PLAYING:
		_age = -1.0
		visible = false
		return
	visible = _age > WAIT and not quiet
	modulate.a = clampf(minf((_age - WAIT) * 4.0, (SECONDS - _age) * 2.0), 0.0, 1.0)
	reset_size()
	var room: Vector2 = get_viewport_rect().size
	var head: Vector2 = view.to_screen(HEAD)
	# Under the purse and the goal.
	var top: float = TOP
	for panel: Rect2 in hud.blockers():
		if panel.get_center().x > room.x * 0.6 and panel.end.y < room.y * 0.5:
			top = maxf(top, panel.end.y + GAP)
	# Once he is out of sight his words go to the edge, away from the miner and the ore.
	var gone: bool = head.y < top
	_points = not gone
	var edge: float = room.x - size.x - 24.0
	var spot: Vector2 = Vector2(
		clampf(head.x - 70.0, 24.0, edge), maxf(head.y - size.y - TAIL.y, top)
	)
	if gone:
		_side = minf(_side + delta * 3.0, 1.0)
	position = spot.lerp(Vector2(edge - SafeArea.insets(self).z, top), smoothstep(0.0, 1.0, _side))
	_head_at = head.x - position.x
	queue_redraw()


## The corner that points at who speaks.
func _draw() -> void:
	if not _points:
		return
	var fill: Color = Color("10201f")
	var edge: Color = Color("c98a34")
	var x: float = clampf(_head_at, 30.0, size.x - 30.0)
	var foot: float = size.y - 3.0
	var tip: Vector2 = Vector2(x, foot + TAIL.y)
	var left: Vector2 = Vector2(x - TAIL.x * 0.5, foot)
	var right: Vector2 = Vector2(x + TAIL.x * 0.5, foot)
	draw_colored_polygon(PackedVector2Array([left, right, tip]), Color(fill, 1.0))
	draw_polyline(PackedVector2Array([left, tip, right]), edge, 3.0)
