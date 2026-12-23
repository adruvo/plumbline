class_name MouseHand
extends Node
## Digging with nothing but the mouse: the left button leads the miner to the pointer, the right
## one reels, the middle one sets a piton, and a click on a tool or on what the winch offers
## uses it. Holds input actions like TouchControls, so the game reads a mouse like keys.

const BUTTONS: Dictionary[MouseButton, StringName] = {
	MOUSE_BUTTON_RIGHT: &"action_primary",
	MOUSE_BUTTON_MIDDLE: &"action_secondary",
}
## Half a tile and a bit: a pointer on the miner himself leads nowhere.
const REST: float = 0.6

var view: MineView
var hud: GameHud
## False while a screen lies over the game.
var listens: bool = true:
	set(value):
		listens = value
		if not value:
			release_all()

var _leads: bool = false
## Where the pointer was last.
var _at: Vector2 = Vector2.ZERO
var _way: Vector2i = Vector2i.ZERO
var _held: Dictionary[MouseButton, StringName] = {}


func serve(mine: MineView, panels: GameHud) -> void:
	view = mine
	hud = panels


func _exit_tree() -> void:
	release_all()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_all()


func _process(_delta: float) -> void:
	if _leads:
		_point(way_to(_at))


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_at = (event as InputEventMouseMotion).position
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or view == null or click.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if not click.pressed:
		_let_go(click.button_index)
		return
	if not listens or get_viewport().gui_get_hovered_control() is BaseButton:
		return
	if click.button_index == MOUSE_BUTTON_LEFT:
		var tool: StringName = hud.action_at(click.position)
		if not tool.is_empty():
			_hold(click.button_index, tool)
			return
		_leads = true
		_at = click.position
		_point(way_to(click.position))
	elif BUTTONS.has(click.button_index):
		_hold(click.button_index, BUTTONS[click.button_index])


func release_all() -> void:
	_leads = false
	_point(Vector2i.ZERO)
	for button: MouseButton in _held.keys():
		_let_go(button)


## The way from the miner to a point of the screen, in one of the four directions.
func way_to(at: Vector2) -> Vector2i:
	var tile: float = MineView.CELL * view.zoom
	var push: Vector2 = (at - view.to_screen(view.miner_position())) / tile
	if push.length() < REST:
		return Vector2i.ZERO
	return TouchControls.way_of(push, _way)


func _hold(button: MouseButton, action: StringName) -> void:
	_held[button] = action
	Input.action_press(action)


func _let_go(button: MouseButton) -> void:
	if button == MOUSE_BUTTON_LEFT and _leads:
		_leads = false
		_point(Vector2i.ZERO)
	if _held.has(button):
		Input.action_release(_held[button])
		_held.erase(button)


func _point(way: Vector2i) -> void:
	if way == _way:
		return
	if TouchControls.ACTIONS.has(_way):
		Input.action_release(TouchControls.ACTIONS[_way])
	_way = way
	if TouchControls.ACTIONS.has(way):
		Input.action_press(TouchControls.ACTIONS[way])
