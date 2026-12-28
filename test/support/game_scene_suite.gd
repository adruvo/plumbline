class_name GameSceneSuite
extends GdUnitTestSuite
## Base of the suites that run the real game scene with simulated input: own save and settings
## files, a fixed mine and the helpers to walk in it.

const GAME: String = "res://src/game/game.tscn"
const X: int = MineWorld.SHAFT_X
const ACTIONS: Array[StringName] = [
	&"move_down", &"move_up", &"move_left", &"move_right", &"action_primary"
]

var _dir: String


func before() -> void:
	_dir = create_temp_dir("game_flow")
	DevTools.force_automated = true


func before_test() -> void:
	Settings.use_path(_dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	var save_path: String = _dir.path_join("save.json")
	for path: String in [save_path, save_path + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Save.use_path(save_path)
	Game.forced_seed = 11
	Game.daily_next = false
	Game.contract_next = -1
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func after_test() -> void:
	get_tree().paused = false
	for action: StringName in ACTIONS:
		Input.action_release(action)
	Engine.time_scale = 1.0
	TouchControls.force_visible = false


func after() -> void:
	DevTools.force_automated = false
	Game.forced_seed = -1
	Settings.set_reduced_motion(false)
	Save.data = SaveMigrations.defaults()
	# Nobody waits for the toasts here, and only a few fit into the queue of the next suite.
	SceneRouter._toast._queue.clear()


func _start() -> GdUnitSceneRunner:
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	# The HUD is laid out in the second frame, what opens over the mine in the frames after it.
	await runner.simulate_frames(4)
	return runner


func _game(runner: GdUnitSceneRunner) -> Game:
	var game: Game = runner.scene()
	return game


func _key(runner: GdUnitSceneRunner, key: Key) -> void:
	runner.simulate_key_pressed(key)
	await runner.await_input_processed()
	await runner.simulate_frames(3)


func _saved_profile() -> Profile:
	var mine: Dictionary = Save.data["mine"]
	return Profile.from_dict(mine)


## Lets the game run until the sim has done this many more ticks.
func _ticks(runner: GdUnitSceneRunner, count: int) -> void:
	var game: Game = _game(runner)
	var goal: int = game.sim.ticks + count
	Engine.time_scale = 4.0
	for frame: int in 4000:
		if game.sim.ticks >= goal or game.sim.state != MineSim.State.PLAYING:
			break
		if game.overlay() != null or game.is_pause_open():
			break
		await runner.simulate_frames(1)
	Engine.time_scale = 1.0


## Plays on until the check is true, half a minute at most: the voice says one thing at a time.
func _until(runner: GdUnitSceneRunner, check: Callable) -> void:
	for round: int in 360:
		var is_true: bool = check.call()
		if is_true:
			return
		await _ticks(runner, 5)


## Holds a direction until the miner steps into the wanted cell, then lets go so it
## stops there (or the time runs out).
func _walk_to(runner: GdUnitSceneRunner, action: StringName, cell: Vector2i) -> void:
	var game: Game = _game(runner)
	Input.action_press(action)
	for frame: int in 6000:
		if game.sim.cell == cell or game.overlay() != null:
			break
		if game.sim.state != MineSim.State.PLAYING:
			break
		await runner.simulate_frames(1)
	Input.action_release(action)
	for frame: int in 600:
		if game.sim.move_left == 0:
			break
		await runner.simulate_frames(1)
	await runner.simulate_frames(1)


## An open shaft so tests reach a depth fast.
func _open_shaft(game: Game, rows: int) -> void:
	for y: int in rows:
		game.sim.world.set_tile(X, y, Tiles.EMPTY)


func _hud_labels(game: Game) -> Array:
	var labels: Array = []
	for node: Node in game.hud.find_children("*", "Label", true, false):
		labels.append((node as Label).text)
	return labels
