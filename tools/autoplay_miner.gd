extends "res://tools/autoplay_moments.gd"
## Everything the miner does as strips of frames: each state is staged in a chamber dug for it,
## held through the same input actions a player uses and filmed frame by frame. Run it with
## "--fixed-fps 60" in front of the "--", then two versions of the game give the same frames.
## "miner" films all of them, "miner_hang,walk" only those.

const STRIP_COLUMNS: int = 8
## Row of the tunnel in the chamber, and the seed of its mine.
const TUNNEL: int = 40
const STAGE_SEED: int = 43
const STAGES: Array[String] = [
	"idle",
	"walk",
	"loaded",
	"dig_side",
	"dig_down",
	"dig_up",
	"lower",
	"land",
	"hang",
	"hang_side",
	"reel",
	"reel_side",
	"climb",
	"danger",
	"low_air",
	"low_air_walk",
	"hurt",
	"faint",
	"faint_hang",
	"joy"
]


func _miner(only: String) -> void:
	await _expect_scene("MainMenu")
	for stage: String in STAGES:
		if only.is_empty() or only.split(",").has(stage):
			print("AUTOPLAY: miner %s" % stage)
			await call("_stage_%s" % stage)


## A shaft with a tunnel across it and a wide pit at its right end, the miner at this cell.
func _chamber(cell: Vector2i, bag: int = 4) -> Game:
	var sim: MineSim = MineSim.new(STAGE_SEED, LATE_LEVELS, null, CableTable.LINE)
	sim.goal_layer = 9
	var middle: int = MineWorld.SHAFT_X
	for y: int in range(TUNNEL - 9, TUNNEL + 11):
		for x: int in range(middle - 8, middle + 10):
			sim.world.set_tile(x, y, Tiles.SHALE)
	for y: int in range(0, TUNNEL + 7):
		sim.world.set_tile(middle, y, Tiles.EMPTY)
	for x: int in range(middle - 5, middle + 8):
		sim.world.set_tile(x, TUNNEL, Tiles.EMPTY)
	for y: int in range(TUNNEL, TUNNEL + 5):
		for x: int in range(middle + 4, middle + 8):
			sim.world.set_tile(x, y, Tiles.EMPTY)
	sim.water.clear()
	sim.cell = cell
	sim.prev_cell = cell
	sim.cargo[2] = bag
	sim.max_depth = 60
	sim.deepest_layer = 2
	MineCable.restring(sim, sim.anchor)
	var game: Game = await _continue_with(sim, _look_profile(CableTable.LINE))
	if game != null:
		game.sim.air = float(game.sim.gear.air_ticks)
		await _wait(0.4)
	return game


func _at(x: int, y: int) -> Vector2i:
	return Vector2i(MineWorld.SHAFT_X + x, TUNNEL + y)


## count crops of the miner, one every step frames, as one picture.
func _strip(game: Game, label: String, count: int, step: int) -> void:
	_sheet.clear()
	for number: int in count:
		for frame: int in step:
			await get_tree().process_frame
		await _pose_shot(game)
		if number == count / 2:
			# One whole screen of every state, to see him where he stands.
			await _shot("whole_%s" % label)
	_save_sheet("miner_%s" % label, STRIP_COLUMNS)


func _act(
	label: String, cell: Vector2i, action: StringName, count: int, step: int, bag: int = 4
) -> void:
	var game: Game = await _chamber(cell, bag)
	if game == null:
		return
	if not action.is_empty():
		Input.action_press(action)
	await _strip(game, label, count, step)
	if not action.is_empty():
		Input.action_release(action)
	await _leave_to_menu()


func _stage_idle() -> void:
	await _act("idle", _at(2, 0), &"", 24, 14)


func _stage_walk() -> void:
	await _act("walk", _at(-4, 0), &"move_right", 24, 2)


func _stage_loaded() -> void:
	await _act("loaded", _at(-4, 0), &"move_right", 24, 2, 12)


func _stage_dig_side() -> void:
	await _act("dig_side", _at(-5, 0), &"move_left", 32, 2)


func _stage_dig_down() -> void:
	await _act("dig_down", _at(2, 0), &"move_down", 32, 2)


func _stage_dig_up() -> void:
	await _act("dig_up", _at(2, 0), &"move_up", 32, 2)


func _stage_lower() -> void:
	await _act("lower", _at(0, -7), &"move_down", 24, 2)


func _stage_land() -> void:
	await _act("land", _at(0, 4), &"move_down", 24, 2)


func _stage_hang() -> void:
	var game: Game = await _chamber(_at(0, -6))
	Input.action_press(&"move_down")
	await _hold(&"move_down", 0.35)
	await _strip(game, "hang", 24, 6)
	await _leave_to_menu()


func _stage_hang_side() -> void:
	await _act("hang_side", _at(6, 1), &"", 16, 8)


func _stage_reel() -> void:
	await _act("reel", _at(0, 5), &"action_primary", 24, 2)


func _stage_reel_side() -> void:
	await _act("reel_side", _at(7, 2), &"action_primary", 24, 2)


func _stage_climb() -> void:
	var game: Game = await _chamber(_at(0, 5))
	game.sim.sheath_left = 0
	game.sim.cut_cable(_at(0, 0))
	await _wait(0.5)
	Input.action_press(&"move_up")
	await _strip(game, "climb", 24, 3)
	Input.action_release(&"move_up")
	await _leave_to_menu()


## A boulder over the next tile that is about to come down.
func _stage_danger() -> void:
	var game: Game = await _chamber(_at(-2, 0))
	for at: Vector2i in [_at(-3, -1), _at(-3, -2)]:
		game.sim.world.set_tile(at.x, at.y, Tiles.BOULDER)
		game.sim.dirty_cells.append(at)
	game.sim.wobbles.append(Vector3i(_at(-3, -1).x, _at(-3, -1).y, 40))
	await _strip(game, "danger", 24, 4)
	await _leave_to_menu()


func _stage_low_air() -> void:
	await _gasping("low_air", &"")


func _stage_low_air_walk() -> void:
	await _gasping("low_air_walk", &"move_right")


func _gasping(label: String, action: StringName) -> void:
	var game: Game = await _chamber(_at(-4 if not action.is_empty() else 2, 0))
	game.sim.air = float(game.sim.gear.air_ticks) * 0.07
	await _wait(0.8)
	if not action.is_empty():
		Input.action_press(action)
	await _strip(game, label, 16, 4)
	if not action.is_empty():
		Input.action_release(action)
	await _leave_to_menu()


func _stage_hurt() -> void:
	var game: Game = await _chamber(_at(2, 0))
	game.feedback.handle(Vector4i(MineSim.Ev.ROCK_HIT, game.sim.cell.x, game.sim.cell.y, 0))
	await _strip(game, "hurt", 16, 3)
	await _leave_to_menu()


func _stage_faint() -> void:
	await _fainting("faint", _at(2, 0))


func _stage_faint_hang() -> void:
	await _fainting("faint_hang", _at(0, 2))


func _fainting(label: String, cell: Vector2i) -> void:
	var game: Game = await _chamber(cell)
	game.sim.air = 20.0
	await _strip(game, label, 24, 5)
	await _wait(2.5)
	await _end_to_menu()


func _stage_joy() -> void:
	var game: Game = await _chamber(_at(2, 0))
	var below: Vector2i = _at(2, 1)
	game.sim.world.set_tile(below.x, below.y, Tiles.RELIC)
	game.sim.dirty_cells.append(below)
	Input.action_press(&"move_down")
	await _strip(game, "joy", 32, 4)
	Input.action_release(&"move_down")
	for wait: int in 30:
		if game.overlay() == null:
			await _wait(0.1)
	# The choice takes no key in its first moments, and needs one to close.
	for wait: int in 12:
		if game.overlay() != null:
			await _wait(0.5)
			await _key(KEY_ENTER)
	_check(game.overlay() == null, "the relic is taken")
	await _wait(0.5)
	await _leave_to_menu()
