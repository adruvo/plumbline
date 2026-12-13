class_name TouchControls
extends Control
## On-screen buttons for phones and tablets: a four way pad on the left, reel and items
## on the right. Each button holds an input action, so the game reads touch like keys.

const PAD_SIZE: float = 132.0
const GAP: float = 10.0

## Tests and the screenshot tool show the controls on a desktop.
static var force_visible: bool = false

var _buttons: Dictionary[StringName, Button] = {}


func _ready() -> void:
	name = "TouchControls"
	SafeArea.keep(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = force_visible or DisplayServer.is_touchscreen_available()
	var step: float = PAD_SIZE + GAP
	_add(&"move_up", "", Vector2(60.0 + step, -3.0 * step - 110.0), false)
	_add(&"move_left", "", Vector2(60.0, -2.0 * step - 110.0), false)
	_add(&"move_right", "", Vector2(60.0 + 2.0 * step, -2.0 * step - 110.0), false)
	_add(&"move_down", "", Vector2(60.0 + step, -step - 110.0), false)
	_add(&"action_primary", "HINT_REEL", Vector2(-60.0 - 2.0 * step, -step - 110.0), true)
	_add(&"action_secondary", "HINT_PITON", Vector2(-60.0 - 2.0 * step, -2.0 * step - 110.0), true)
	_add(&"use_dynamite", "HINT_DYNAMITE", Vector2(-60.0 - 2.0 * step, -3.0 * step - 110.0), true)
	_add(&"open_shop", "HINT_SHOP", Vector2(-60.0 - 2.0 * step, -4.0 * step - 110.0), true)


func _exit_tree() -> void:
	for action: StringName in _buttons:
		Input.action_release(action)


func button(action: StringName) -> Button:
	return _buttons[action]


## The buttons as rectangles in canvas units, none while they are hidden.
func blockers() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for control: Button in _buttons.values():
		if control.is_visible_in_tree():
			rects.append(control.get_global_rect())
	return rects


func _add(action: StringName, text: String, offset: Vector2, right: bool) -> void:
	var control: Button = Button.new()
	control.text = text
	control.focus_mode = Control.FOCUS_NONE
	control.theme_type_variation = &"SmallButton"
	control.modulate.a = 0.82
	var width: float = PAD_SIZE * 2.0 + GAP if right else PAD_SIZE
	control.anchor_left = 1.0 if right else 0.0
	control.anchor_right = control.anchor_left
	control.anchor_top = 1.0
	control.anchor_bottom = 1.0
	control.offset_left = offset.x
	control.offset_top = offset.y
	control.offset_right = offset.x + width
	control.offset_bottom = offset.y + PAD_SIZE
	if text.is_empty():
		control.add_child(_arrow(action))
	control.button_down.connect(Input.action_press.bind(action))
	control.button_up.connect(Input.action_release.bind(action))
	add_child(control)
	_buttons[action] = control


## A triangle pointing the way the button moves the miner.
func _arrow(action: StringName) -> Polygon2D:
	var turns: Dictionary[StringName, float] = {
		&"move_up": 0.0, &"move_right": 0.25, &"move_down": 0.5, &"move_left": 0.75
	}
	var arrow: Polygon2D = Polygon2D.new()
	arrow.polygon = PackedVector2Array(
		[Vector2(0.0, -26.0), Vector2(26.0, 20.0), Vector2(-26.0, 20.0)]
	)
	arrow.color = Palette.TEXT
	arrow.position = Vector2(PAD_SIZE, PAD_SIZE) * 0.5
	arrow.rotation = turns[action] * TAU
	return arrow
