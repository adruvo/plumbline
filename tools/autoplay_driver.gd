extends Node
## The hands of the visual playtest: presses keys and buttons, lets the bot hold the input
## actions, saves screenshots and collects failures. The tour itself is in autoplay.gd.

const DIRECTIONS: Dictionary[Vector2i, StringName] = {
	Vector2i.UP: &"move_up",
	Vector2i.DOWN: &"move_down",
	Vector2i.LEFT: &"move_left",
	Vector2i.RIGHT: &"move_right",
}

const FAST: float = 4.0
## The buttons a pad presses for the actions of the game, when only a pad is used.
const PAD_ACTIONS: Dictionary[StringName, JoyButton] = {
	&"action_primary": JOY_BUTTON_A,
	&"action_secondary": JOY_BUTTON_X,
	&"use_dynamite": JOY_BUTTON_Y,
	MinerHands.SEND: JOY_BUTTON_LEFT_SHOULDER,
	&"open_shop": JOY_BUTTON_RIGHT_SHOULDER,
}

## Plays the same tour without taking a single picture, to tell the hitches of the game from
## those of the camera ("--no-shots").
var blind: bool = false

var _out_dir: String = "res://out/autoplay"
var _prefix: String = ""
var _shot_index: int = 0
var _failed: bool = false
var _bot: MineBot = MineBot.new()
var _overlaps: OverlapCheck = OverlapCheck.new()
var _pending_shot: String = ""
var _relic_shot: bool = false
var _new_mine_shot: bool = false
var _watch: FrameWatch
## True while the tour plays with a pad alone: every action goes in as a pad event.
var _pad_only: bool = false
var _pad_held: Dictionary[StringName, bool] = {}
## True while it plays with a mouse alone, and the actions that are held through it.
var _mouse_only: bool = false
var _mouse_held: Dictionary[StringName, bool] = {}


## The bot heads straight out again after selling; this reels the miner back and stops him.
func _climb_out(game: Game) -> void:
	_release_all()
	if _pad_only:
		# Pad events reach the game a frame later: a last step may still be on its way.
		for frame: int in 3:
			await get_tree().process_frame
	var speed: float = Engine.time_scale
	Engine.time_scale = 1.0
	for frame: int in 600:
		if game.overlay() is RelicPopup:
			await _say_yes(game)
			continue
		if _standing_at_base(game) or game.sim.state != MineSim.State.PLAYING:
			break
		var away: bool = not game.sim.at_base()
		_set_action(&"action_primary", away and not game.sim.cable_cut)
		_set_action(&"move_up", away and game.sim.cable_cut)
		await get_tree().process_frame
	_release_all()
	Engine.time_scale = speed


## Cards that wait for a yes: a chest that opened at the winch, the patent of a hall he passed.
func _say_yes(game: Game) -> void:
	for card: int in 3:
		if not game.overlay() is RelicPopup:
			return
		_release_all()
		await _wait(0.5)
		await _take_relic(game.overlay() as RelicPopup)
		await _wait(0.3)


func _standing_at_base(game: Game) -> bool:
	return game.sim.at_base() and game.sim.move_left == 0


func _game() -> Game:
	var scene: Node = get_tree().current_scene
	if scene is Game:
		var game: Game = scene
		return game
	_fail("expected the game scene")
	return null


## The way the device of this tour says yes to a find.
func _take_relic(_page: RelicPopup) -> void:
	if _pad_only:
		await _pad(JOY_BUTTON_A)
	else:
		await _key(KEY_ENTER)


## Lets the bot hold the input actions until done says so. Returns false on a timeout.
func _bot_play(done: Callable, max_seconds: float, each_frame: Callable = Callable()) -> bool:
	var game: Game = _game()
	if game == null:
		return false
	_bot = MineBot.new()
	# After a timer the game has read its keys of this frame already: a tap now would be lost.
	await get_tree().process_frame
	var thought: int = -1
	var deadline: int = Time.get_ticks_msec() + int(max_seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if get_tree().current_scene != game:
			return false
		if game.overlay() is RelicPopup:
			_release_all()
			var speed: float = Engine.time_scale
			Engine.time_scale = 1.0
			await _wait(0.5)
			if not _relic_shot:
				_relic_shot = true
				await _shot("relic_found")
			await _take_relic(game.overlay() as RelicPopup)
			await _wait(0.3)
			Engine.time_scale = speed
			continue
		var finished: bool = done.call()
		if finished:
			_release_all()
			return true
		var began: int = Time.get_ticks_usec()
		# More frames than ticks: the bot thinks once per tick, its path moves on with it.
		if game.sim.ticks != thought:
			thought = game.sim.ticks
			_bot.decide(game.sim)
		FrameWatch.exclude(began)
		# The bot thinks again when a tile is done, and the button follows a frame later: under
		# the heart he lets go in the middle of a tile, as a person does.
		var pulls: bool = not game.sim.carries_heart or game.sim.tension < _bot.strain_limit
		# A piton and the knot on it are two presses: the key goes up between them.
		var hammers: bool = _bot.piton and thought % 6 < 3
		_apply(_bot.move, _bot.reel and pulls, hammers, _bot.dynamite)
		_set_action(MinerHands.SEND, game.sim.send_now)
		_set_action(MinerHands.STRIKE, game.sim.strike_now)
		if each_frame.is_valid():
			each_frame.call()
		if not _pending_shot.is_empty():
			var label: String = _pending_shot
			_pending_shot = ""
			await _shot(label)
		await get_tree().process_frame
	_release_all()
	var sim: MineSim = game.sim
	print(
		(
			"AUTOPLAY bot timeout: cell %s state %d air %.0f cargo %d banked %d cut %s left %.1f move %s"
			% [
				sim.cell,
				sim.state,
				sim.air,
				sim.cargo_count(),
				sim.banked,
				sim.cable_cut,
				sim.cable_left(),
				_bot.move
			]
		)
	)
	return false


## Takes a picture with this name at the next chance, but only once per list.
func _want(label: String, shots: Dictionary[String, bool]) -> void:
	if label.is_empty() or shots.has(label):
		return
	shots[label] = true
	_pending_shot = label


func _apply(move: Vector2i, reel: bool, piton: bool, dynamite: bool) -> void:
	for direction: Vector2i in DIRECTIONS:
		_set_action(DIRECTIONS[direction], direction == move)
	_set_action(&"action_primary", reel)
	_set_action(&"action_secondary", piton)
	_set_action(&"use_dynamite", dynamite)


func _set_action(action: StringName, pressed: bool) -> void:
	if _pad_only:
		_pad_action(action, pressed)
		return
	if _mouse_only:
		_mouse_action(action, pressed)
		return
	if pressed and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not pressed and Input.is_action_pressed(action):
		Input.action_release(action)


## Holds an action through the pad: the left stick for moving, face buttons for the rest.
func _pad_action(action: StringName, pressed: bool) -> void:
	if _pad_held.get(action, false) == pressed:
		return
	_pad_held[action] = pressed
	if PAD_ACTIONS.has(action):
		var button: InputEventJoypadButton = InputEventJoypadButton.new()
		button.button_index = PAD_ACTIONS[action]
		button.pressed = pressed
		Input.parse_input_event(button)
		return
	if action == MinerHands.STRIKE:
		var trigger: InputEventJoypadMotion = InputEventJoypadMotion.new()
		trigger.axis = JOY_AXIS_TRIGGER_RIGHT
		trigger.axis_value = 1.0 if pressed else 0.0
		Input.parse_input_event(trigger)
		return
	var stick: Vector2 = Vector2(
		_held(&"move_right") - _held(&"move_left"), _held(&"move_down") - _held(&"move_up")
	)
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion.axis = axis
		motion.axis_value = stick.x if axis == JOY_AXIS_LEFT_X else stick.y
		Input.parse_input_event(motion)


## The left button beside the miner for the four ways, the right one for the winch, the middle
## one for a piton. Dynamite is a click on its dial.
func _mouse_action(action: StringName, pressed: bool) -> void:
	if _mouse_held.get(action, false) == pressed:
		return
	_mouse_held[action] = pressed
	var game: Game = get_tree().current_scene as Game
	if game == null:
		return
	var at: Vector2 = game.view.to_screen(game.view.miner_position())
	if action == &"action_primary":
		_mouse_button(MOUSE_BUTTON_RIGHT, at, pressed)
	elif action == &"action_secondary":
		_mouse_button(MOUSE_BUTTON_MIDDLE, at, pressed)
	for way: Vector2i in DIRECTIONS:
		if DIRECTIONS[way] == action:
			at += Vector2(way) * MineView.CELL * game.view.zoom * 2.5
			_mouse_move(at)
			_mouse_button(MOUSE_BUTTON_LEFT, at, pressed)


func _mouse_move(at: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = get_viewport().get_screen_transform() * at
	motion.global_position = motion.position
	Input.parse_input_event(motion)


func _mouse_button(button: MouseButton, at: Vector2, pressed: bool) -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = button
	click.pressed = pressed
	click.position = get_viewport().get_screen_transform() * at
	click.global_position = click.position
	Input.parse_input_event(click)


func _held(action: StringName) -> float:
	return 1.0 if _pad_held.get(action, false) else 0.0


func _release_all() -> void:
	_apply(Vector2i.ZERO, false, false, false)
	_set_action(MinerHands.SEND, false)
	_set_action(MinerHands.STRIKE, false)


## Buys through the shop screen, card by card, what ShopAdvice.shop would buy.
func _buy_what_the_bot_would(game: Game) -> void:
	var shop: ShopScreen = game.overlay()
	if shop == null:
		_fail("shop is not open")
		return
	var copy: Profile = Profile.from_dict(game.profile.to_dict())
	for id: StringName in ShopAdvice.shop(copy):
		shop.card(id).grab_focus()
		await _key(KEY_ENTER)
	_check(game.profile.money == copy.money, "shop purchases went through the screen")


func _open_new_mine(game: Game) -> void:
	await _key(KEY_E)
	await _wait(0.5)
	var shop: ShopScreen = game.overlay()
	if shop == null:
		return
	if not _new_mine_shot:
		_new_mine_shot = true
		await _shot("shop_new_mine_suggested")
	shop.new_mine_button().grab_focus()
	await _key(KEY_ENTER)
	await _wait(0.4)
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	await _wait(1.6)


## Pause, "main menu", confirm.
func _leave_to_menu() -> void:
	_release_all()
	if get_tree().current_scene is Game:
		await _say_yes(get_tree().current_scene as Game)
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.5)
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	await _wait(1.5)
	await _expect_scene("MainMenu")


func _focus_menu(button: String) -> void:
	await _expect_scene("MainMenu")
	var node: Node = get_tree().current_scene.find_child(button, true, false)
	if node is Button:
		var target: Button = node
		target.grab_focus()
	await _wait(0.1)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _key(keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(0.06)
	await _wait(0.12)


func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await _wait(0.06)
	await _wait(0.12)


func _hold(action: StringName, seconds: float) -> void:
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	if blind:
		_shot_index += 1
		FrameWatch.place = label
		return
	FrameWatch.note("~screenshot")
	for pair: String in _overlaps.look(_top_page()):
		print("AUTOPLAY OVERLAP: %s: %s" % [label, pair])
	var image: Image = get_viewport().get_texture().get_image()
	_shot_index += 1
	FrameWatch.place = label
	var file: String = "%s/%s%02d_%s.png" % [_out_dir, _prefix, _shot_index, label]
	var error: Error = image.save_png(ProjectSettings.globalize_path(file))
	if error != OK:
		_fail("cannot save %s" % file)


## The page that is open over the game, else everything.
func _top_page() -> Node:
	var game: Game = get_tree().current_scene as Game
	if game == null or game.overlay() == null:
		return get_tree().root
	var over_the_shop: Node = game.overlay().find_child("HomeScreen", false, false)
	return game.overlay() if over_the_shop == null else over_the_shop


func _check(condition: bool, what: String) -> void:
	if not condition:
		_fail("expected: %s" % what)


## Waits for the fade first: the router takes no input during it, and on a busy machine
## loading a scene takes longer than the usual pause. A fade that never ends still fails.
func _expect_scene(scene_name: String) -> void:
	var left: float = 8.0
	while SceneRouter.is_transitioning and left > 0.0:
		await _wait(0.05)
		left -= 0.05
	if SceneRouter.is_transitioning:
		_fail("the change to scene %s does not end" % scene_name)
	var scene: Node = get_tree().current_scene
	if scene == null or scene.name != scene_name:
		_fail("expected scene %s, got %s" % [scene_name, scene.name if scene != null else "null"])


func _expect_node(node_name: String) -> void:
	var scene: Node = get_tree().current_scene
	if scene == null or scene.find_child(node_name, true, false) == null:
		_fail("expected node %s on screen" % node_name)


func _fail(message: String) -> void:
	_failed = true
	printerr("AUTOPLAY FAIL: %s" % message)
