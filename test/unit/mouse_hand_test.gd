extends GdUnitTestSuite
## A mine dug with nothing but a mouse.

const MIDDLE: Vector2 = Vector2(800.0, 450.0)

var _touch: TouchControls
var _mouse: MouseHand


func before_test() -> void:
	var view: MineView = auto_free(MineView.new())
	var hud: GameHud = auto_free(GameHud.new())
	add_child(hud)
	view.sim = MineSim.new(4)
	view.position = MIDDLE - view.miner_position() * MineView.CELL * view.zoom
	_touch = auto_free(TouchControls.new())
	add_child(_touch)
	_mouse = _touch.mouse
	_mouse.serve(view, hud)


func after_test() -> void:
	_mouse.release_all()


func _press(button: MouseButton, at: Vector2, down: bool = true) -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = button
	click.pressed = down
	click.position = at
	_mouse._input(click)


func test_the_left_button_leads_him_to_the_pointer() -> void:
	assert_object(_mouse.way_to(MIDDLE + Vector2(0.0, 300.0))).is_equal(Vector2i.DOWN)
	assert_object(_mouse.way_to(MIDDLE + Vector2(-300.0, 100.0))).is_equal(Vector2i.LEFT)
	assert_object(_mouse.way_to(MIDDLE + Vector2(3.0, 3.0))).is_equal(Vector2i.ZERO)
	_press(MOUSE_BUTTON_LEFT, MIDDLE + Vector2(300.0, 0.0))
	assert_bool(Input.is_action_pressed(&"move_right")).is_true()
	_press(MOUSE_BUTTON_LEFT, MIDDLE, false)
	assert_bool(Input.is_action_pressed(&"move_right")).is_false()


func test_the_right_button_reels_until_a_screen_opens() -> void:
	_press(MOUSE_BUTTON_RIGHT, MIDDLE)
	assert_bool(Input.is_action_pressed(&"action_primary")).is_true()
	_touch.listens = false
	assert_bool(Input.is_action_pressed(&"action_primary")).is_false()
	_press(MOUSE_BUTTON_RIGHT, MIDDLE)
	assert_bool(Input.is_action_pressed(&"action_primary")).is_false()
	_touch.listens = true
	_press(MOUSE_BUTTON_MIDDLE, MIDDLE)
	assert_bool(Input.is_action_pressed(&"action_secondary")).is_true()
	_press(MOUSE_BUTTON_MIDDLE, MIDDLE, false)
	assert_bool(Input.is_action_pressed(&"action_secondary")).is_false()
