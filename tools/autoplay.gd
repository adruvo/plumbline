extends Node
## Scripted visual playtest. Plays the real game through simulated input: menu, settings,
## a first dive by hand, the shop, pause, save and continue, a blackout, a full bot
## career to the Ember Hall, the daily dig and the demo end screen. Saves a PNG of every
## distinct screen to out/autoplay/ (out/autoplay_small/ for windows under 1500 px).
## Needs a real window (not --headless), screenshots come from the rendered viewport.
##
## Run: tools\autoplay.cmd            (or: godot --path . -- --autoplay=smoke)
## Exit code 0 means every step saw the screen it expected.

const SETTINGS_PATH: String = "user://autoplay_settings.cfg"
const SAVE_PATH: String = "user://autoplay_save.json"
const FAST: float = 4.0
const DIRECTIONS: Dictionary[Vector2i, StringName] = {
	Vector2i.UP: &"move_up",
	Vector2i.DOWN: &"move_down",
	Vector2i.LEFT: &"move_left",
	Vector2i.RIGHT: &"move_right",
}

## Scenario name from --autoplay=NAME. "smoke" is the whole tour, "quick" stops after
## the first dive and the shop.
var argument: String = "smoke"

var _out_dir: String = "res://out/autoplay"
var _shot_index: int = 0
var _failed: bool = false
var _bot: MineBot = MineBot.new()
var _slowest_frame_msec: float = 0.0
var _frame_sum_msec: float = 0.0
var _frames: int = 0
var _measuring: bool = false
var _pending_shot: String = ""
var _dives_seen: int = 0
var _relic_shot: bool = false
var _new_mine_shot: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_window().size.x < 1500:
		_out_dir = "res://out/autoplay_small"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	# Keeps Godot from importing the screenshots as project assets.
	FileAccess.open("res://out/.gdignore", FileAccess.WRITE).close()
	# Never touch the developer's real settings and save.
	for path: String in [SETTINGS_PATH, SAVE_PATH, SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_language("en")
	Save.use_path(SAVE_PATH)
	Game.forced_seed = 4
	await _tour()
	_release_all()
	Engine.time_scale = 1.0
	if _failed:
		get_tree().quit(1)
		return
	print("AUTOPLAY OK: %d screenshots in %s" % [_shot_index, _out_dir])
	if _frames > 0:
		print(
			(
				"AUTOPLAY FRAMES: %d frames at normal speed, average %.2f ms, slowest %.2f ms"
				% [_frames, _frame_sum_msec / float(_frames), _slowest_frame_msec]
			)
		)
	get_tree().quit(0)


func _process(delta: float) -> void:
	if _measuring:
		var msec: float = delta * 1000.0 / maxf(Engine.time_scale, 0.001)
		_frames += 1
		_frame_sum_msec += msec
		_slowest_frame_msec = maxf(_slowest_frame_msec, msec)


func _tour() -> void:
	await _wait(1.5)
	await _menu_and_settings()
	if argument == "daily":
		await _daily_dig()
		return
	await _first_dive()
	if argument == "quick" or _failed:
		return
	print("AUTOPLAY: pause, save and continue")
	await _pause_save_and_continue()
	print("AUTOPLAY: blackout")
	await _blackout()
	print("AUTOPLAY: career to the Ember Hall")
	await _career_to_the_hall()
	print("AUTOPLAY: daily dig")
	await _daily_dig()
	await _demo_screen()


func _menu_and_settings() -> void:
	_expect_scene("MainMenu")
	await _wait(0.8)
	await _shot("menu")
	await _key(KEY_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _shot("menu_gamepad_hints")
	await _key(KEY_ENTER)
	await _wait(0.5)
	_expect_node("SettingsScreen")
	await _shot("settings")
	for step: int in 6:
		await _key(KEY_DOWN)
	await _key(KEY_RIGHT)
	await _wait(0.3)
	await _shot("settings_slovak")
	await _key(KEY_LEFT)
	for step: int in 7:
		await _key(KEY_DOWN)
	await _wait(0.3)
	await _shot("settings_controls")
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	await _key(KEY_UP)
	await _key(KEY_UP)


## The first minutes as a new player: dig by hand, find ore, reel back, sell, shop.
func _first_dive() -> void:
	await _key(KEY_ENTER)
	await _wait(1.2)
	_expect_scene("Game")
	var game: Game = _game()
	if game == null:
		return
	await _shot("game_surface_start")
	_measuring = true
	await _hold(&"move_down", 2.2)
	await _shot("game_first_dig")
	await _hold(&"move_down", 1.6)
	await _hold(&"move_right", 1.4)
	await _hold(&"move_down", 1.2)
	await _hold(&"move_left", 2.0)
	await _shot("game_cable_bends")
	await _hold(&"action_primary", 0.7)
	await _shot("game_reeling")
	_measuring = false
	# The bot finishes the dive through the same input actions a player uses.
	Engine.time_scale = FAST
	await _bot_play(func() -> bool: return game.sim.banked > 0, 120.0)
	await _climb_out(game)
	Engine.time_scale = 1.0
	_check(game.sim.banked > 0, "first sale within the first dive")
	_check(game.sim.ticks < 5 * 60 * 60, "first reward within five minutes")
	await _wait(0.4)
	await _shot("game_sold_at_surface")
	await _key(KEY_E)
	await _wait(0.6)
	_expect_node("ShopScreen")
	await _shot("shop")
	await _buy_what_the_bot_would(game)
	await _shot("shop_after_buying")
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	_check(game.overlay() == null, "shop closed")


func _pause_save_and_continue() -> void:
	var game: Game = _game()
	Engine.time_scale = FAST
	await _bot_play(func() -> bool: return game.sim.depth() >= 6, 60.0)
	Engine.time_scale = 1.0
	_release_all()
	TouchControls.force_visible = true
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	_expect_node("PauseMenu")
	await _shot("pause")
	var dives: int = game.sim.dives
	var cell: Vector2i = game.sim.cell
	var money: int = game.profile.money
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.5)
	await _shot("pause_confirm")
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	await _wait(1.4)
	_expect_scene("MainMenu")
	await _shot("menu_continue")
	await _key(KEY_ENTER)
	await _wait(1.4)
	_expect_scene("Game")
	game = _game()
	_check(game.sim.dives == dives and game.sim.cell == cell, "descent restored from the save")
	_check(game.profile.money == money, "money restored from the save")
	await _shot("game_resumed_touch_controls")
	TouchControls.force_visible = false


## Stands at the end of the cable until the air is gone.
func _blackout() -> void:
	var game: Game = _game()
	Engine.time_scale = FAST
	await _bot_play(func() -> bool: return game.sim.depth() >= 9, 60.0)
	_release_all()
	var waited: float = 0.0
	var shot_taken: bool = false
	while game.sim.state == MineSim.State.PLAYING and waited < 90.0:
		await _wait(0.25)
		waited += 0.25
		if not shot_taken and game.sim.air_fraction() < 0.12:
			shot_taken = true
			Engine.time_scale = 1.0
			await _shot("game_low_air")
			Engine.time_scale = FAST
	Engine.time_scale = 1.0
	_check(game.sim.state == MineSim.State.LOST, "blackout when the air runs out")
	await _wait(2.2)
	_expect_node("RunEndScreen")
	await _shot("end_blackout")
	await _key(KEY_ENTER)
	await _wait(1.5)
	_expect_scene("Game")
	_check(_game().profile.descents == 1, "the lost descent is recorded")


## Descent after descent with the bot, buying in the shop, until the seal breaks.
func _career_to_the_hall() -> void:
	var shots: Dictionary[String, bool] = {}
	var budget: float = 60.0 * 30.0
	var used: float = 0.0
	while used < budget and not _failed:
		var game: Game = _game()
		if game == null:
			_fail("game scene lost during the career")
			return
		Engine.time_scale = FAST
		_dives_seen = game.sim.dives
		var start: int = Time.get_ticks_msec()
		await _bot_play(
			func() -> bool: return _career_stop(game, shots),
			120.0,
			func() -> void: _career_shots(game, shots)
		)
		used += float(Time.get_ticks_msec() - start) / 1000.0
		Engine.time_scale = 1.0
		_release_all()
		if game.sim.state == MineSim.State.WON:
			break
		if game.sim.state == MineSim.State.LOST:
			await _wait(2.2)
			await _key(KEY_ENTER)
			await _wait(1.5)
			continue
		await _climb_out(game)
		if not _standing_up(game):
			continue
		if game.sim.empty_dives >= Career.GIVE_UP_DIVES:
			await _open_new_mine(game)
			continue
		await _key(KEY_E)
		await _wait(0.5)
		if game.overlay() is ShopScreen:
			await _buy_what_the_bot_would(game)
			if not shots.has("shop_late") and game.profile.level(UpgradeTable.CABLE) >= 3:
				shots["shop_late"] = true
				await _shot("shop_late_game")
			await _key(KEY_ESCAPE)
			await _wait(0.3)
	var last: Game = _game()
	_check(last != null and last.sim.state == MineSim.State.WON, "the bot reaches the Ember Hall")
	await _wait(2.4)
	_expect_node("RunEndScreen")
	await _shot("end_win")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(1.5)
	_expect_scene("MainMenu")
	await _shot("menu_after_win")


func _career_stop(game: Game, _shots: Dictionary[String, bool]) -> bool:
	var sim: MineSim = game.sim
	if sim.state != MineSim.State.PLAYING:
		return true
	if sim.dives == _dives_seen:
		return false
	_dives_seen = sim.dives
	if sim.empty_dives >= Career.GIVE_UP_DIVES:
		return true
	var copy: Profile = Profile.from_dict(game.profile.to_dict())
	return not MineBot.shop(copy).is_empty()


## Pictures taken on the way down, each once.
func _career_shots(game: Game, shots: Dictionary[String, bool]) -> void:
	var sim: MineSim = game.sim
	var wanted: String = ""
	if sim.depth() >= 14 and sim.rope.total_corners() >= 3:
		wanted = "game_deep_layer1"
	if sim.depth() >= MineWorld.LAYER2_ROW + 1:
		wanted = "game_layer2_banner"
	if sim.depth() >= MineWorld.LAYER2_ROW + 8 and sim.rope.total_corners() >= 4:
		wanted = "game_layer2_deep"
	if not sim.bombs.is_empty() and sim.bombs[0].z < 8:
		wanted = "game_dynamite"
	if sim.cable_cut:
		wanted = "game_cable_cut"
	if not sim.gas.is_empty() and sim.in_gas():
		wanted = "game_gas"
	if sim.depth() >= MineWorld.SEAL_ROW - 1:
		wanted = "game_seal"
	if wanted.is_empty() or shots.has(wanted):
		return
	shots[wanted] = true
	_pending_shot = wanted


func _daily_dig() -> void:
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(1.5)
	_expect_scene("Game")
	var game: Game = _game()
	_check(game.daily, "the daily dig starts from the menu")
	await _shot("daily_start")
	Engine.time_scale = FAST
	await _bot_play(func() -> bool: return game.sim.dives >= 2, 240.0)
	await _climb_out(game)
	Engine.time_scale = 1.0
	_release_all()
	await _wait(0.3)
	await _shot("daily_back_at_surface")
	await _key(KEY_E)
	await _wait(0.8)
	_expect_node("RunEndScreen")
	await _shot("daily_board")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(1.5)
	_expect_scene("MainMenu")
	await _shot("menu_with_daily_score")


## The demo end screen needs a demo build to appear by itself, so it is shown directly.
func _demo_screen() -> void:
	var screen: RunEndScreen = RunEndScreen.new()
	screen.mode = RunEndScreen.Mode.DEMO
	screen.depth = MineWorld.LAYER3_ROW
	screen.banked = 2140
	screen.score = 2140 + MineWorld.LAYER3_ROW * 5
	screen.bonus = MineSim.WIN_BONUS
	screen.is_record = true
	get_tree().current_scene.add_child(screen)
	await _wait(0.8)
	await _shot("demo_end")
	await _key(KEY_ENTER)
	await _wait(0.3)
	await _shot("demo_end_thanks")
	screen.queue_free()
	await _wait(0.2)


## The bot heads straight back down after selling; this walks the miner back up and stops.
func _climb_out(game: Game) -> void:
	_release_all()
	var speed: float = Engine.time_scale
	Engine.time_scale = 1.0
	for frame: int in 600:
		if _standing_up(game) or game.sim.state != MineSim.State.PLAYING:
			break
		_set_action(&"move_up", not game.sim.at_surface())
		await get_tree().process_frame
	_release_all()
	Engine.time_scale = speed


func _standing_up(game: Game) -> bool:
	return game.sim.at_surface() and game.sim.move_left == 0


func _game() -> Game:
	var scene: Node = get_tree().current_scene
	if scene is Game:
		var game: Game = scene
		return game
	_fail("expected the game scene")
	return null


## Lets the bot hold the input actions until done says so. Returns false on a timeout.
func _bot_play(done: Callable, max_seconds: float, each_frame: Callable = Callable()) -> bool:
	var game: Game = _game()
	if game == null:
		return false
	_bot = MineBot.new()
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
			await _key(KEY_ENTER)
			await _wait(0.3)
			Engine.time_scale = speed
			continue
		var finished: bool = done.call()
		if finished:
			_release_all()
			return true
		_bot.decide(game.sim)
		_apply(_bot.move, _bot.reel, _bot.piton, _bot.dynamite)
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


func _apply(move: Vector2i, reel: bool, piton: bool, dynamite: bool) -> void:
	for direction: Vector2i in DIRECTIONS:
		_set_action(DIRECTIONS[direction], direction == move)
	_set_action(&"action_primary", reel)
	_set_action(&"action_secondary", piton)
	_set_action(&"use_dynamite", dynamite)


func _set_action(action: StringName, pressed: bool) -> void:
	if pressed and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not pressed and Input.is_action_pressed(action):
		Input.action_release(action)


func _release_all() -> void:
	_apply(Vector2i.ZERO, false, false, false)


## Buys through the shop screen, card by card, what MineBot.shop would buy.
func _buy_what_the_bot_would(game: Game) -> void:
	var shop: ShopScreen = game.overlay()
	if shop == null:
		_fail("shop is not open")
		return
	var copy: Profile = Profile.from_dict(game.profile.to_dict())
	for id: StringName in MineBot.shop(copy):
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


func _press(action: StringName) -> void:
	Input.action_press(action)
	await _wait(0.1)
	Input.action_release(action)
	await _wait(0.1)


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	_shot_index += 1
	var file: String = "%s/%02d_%s.png" % [_out_dir, _shot_index, label]
	var error: Error = image.save_png(ProjectSettings.globalize_path(file))
	if error != OK:
		_fail("cannot save %s" % file)


func _check(condition: bool, what: String) -> void:
	if not condition:
		_fail("expected: %s" % what)


func _expect_scene(scene_name: String) -> void:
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
