extends "res://tools/autoplay_look.gd"
## The moments a player remembers, each as a row of whole screens in their order: the first
## descent, a relic, a new layer, a cut cable, the last air and the blackout, the heart and the
## ride home. For judging staging and motion, not single pictures.
## "moments" plays all of them, "moments_cut" and the like one alone.

var _film_frames: Array[Image] = []


func _moments(only: String) -> void:
	await _expect_scene("MainMenu")
	await _wait(0.8)
	for name: String in [
		"first", "dig", "sale", "relic", "water", "layer", "deep", "cut", "blackout", "heart"
	]:
		if only.is_empty() or only.split(",").has(name):
			print("AUTOPLAY: moment %s" % name)
			await call("_moment_%s" % name)


## Whole screens, one every step seconds of play, each a picture of its own. They are written
## to disk when all of them are taken, so that saving does not eat the moment.
func _screens(label: String, count: int, step: float) -> void:
	_film_frames.clear()
	var next: float = 0.0
	var played: float = 0.0
	while _film_frames.size() < count:
		if played < next:
			await get_tree().process_frame
			played += get_process_delta_time()
			continue
		next += step
		await RenderingServer.frame_post_draw
		if blind:
			_film_frames.append(null)
			continue
		FrameWatch.note("~film")
		_film_frames.append(get_viewport().get_texture().get_image())
	_shot_index += 1
	FrameWatch.place = label
	for at: int in count:
		if blind:
			break
		var file: String = "%s/%s%02d_%s_%02d.png" % [_out_dir, _prefix, _shot_index, label, at]
		if _film_frames[at].save_png(ProjectSettings.globalize_path(file)) != OK:
			_fail("cannot save %s" % file)
	_film_frames.clear()
	FrameWatch.note("~film")


## From the button in the menu to the first metres, on an empty save.
func _moment_first() -> void:
	Save.data["mine"] = {}
	Save.data["run"] = {}
	Game.forced_seed = 4
	await _focus_menu("Play")
	_key(KEY_ENTER)
	await _screens("first_arrival", 12, 0.4)
	Input.action_press(&"move_down")
	await _screens("first_descent", 12, 0.3)
	Input.action_release(&"move_down")
	await _shot("first_legend")
	await _leave_to_menu()


## Plain digging with a streak of ore, down and to the side: the picture may only follow him.
func _moment_dig() -> void:
	var game: Game = await _continue_with(_played(4, 0, 16), _look_profile(CableTable.LINE))
	if game == null:
		return
	var from: Vector2i = game.sim.cell
	for step: int in range(1, 9):
		var kind: int = Tiles.COPPER if step % 2 == 0 else Tiles.SHALE
		game.sim.world.set_tile(from.x, from.y + step, kind)
		game.sim.world.set_tile(from.x + step, from.y + 4, kind)
	Input.action_press(&"move_down")
	await _screens("dig_down", 24, 0.1)
	Input.action_release(&"move_down")
	Input.action_press(&"move_right")
	await _screens("dig_side", 24, 0.1)
	Input.action_release(&"move_right")
	await _leave_to_menu()


func _moment_relic() -> void:
	var game: Game = await _continue_with(_played(4, 0, 16), _look_profile(CableTable.LINE))
	if game == null:
		return
	var below: Vector2i = game.sim.cell + Vector2i.DOWN
	game.sim.world.set_tile(below.x, below.y, Tiles.RELIC)
	game.sim.dirty_cells.append(below)
	await _wait(0.3)
	Input.action_press(&"move_down")
	await _screens("relic", 12, 0.14)
	Input.action_release(&"move_down")
	await _wait(0.6)
	await _shot("relic_card")
	if game.overlay() != null:
		await _key(KEY_ENTER)
		await _wait(0.5)
	await _leave_to_menu()


## Home with a full bag: the ore goes into the cart and comes back as coins.
func _moment_sale() -> void:
	var sim: MineSim = _played(4, 0, 16)
	for y: int in 5:
		sim.world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
	sim.cell = Vector2i(MineWorld.SHAFT_X, 3)
	sim.prev_cell = sim.cell
	sim.cargo.fill(0)
	sim.cargo[0] = 6
	sim.cargo[1] = 4
	sim.cargo[2] = 3
	MineCable.restring(sim, sim.anchor)
	if await _continue_with(sim, _look_profile(CableTable.LINE)) == null:
		return
	Input.action_press(&"action_primary")
	await _screens("sale", 16, 0.11)
	Input.action_release(&"action_primary")
	await _leave_to_menu()


## A flooded room with a step, a deep end and an open side the water runs down from.
func _moment_water() -> void:
	var sim: MineSim = _played(7, 0, 40)
	var from: Vector2i = sim.cell
	for x: int in range(-1, 9):
		for y: int in range(0, 5):
			var at: Vector2i = from + Vector2i(x, y)
			var open: bool = y == 0 or (x > 1 and x < 8 and y < (3 if x < 5 else 5))
			sim.world.set_tile(at.x, at.y, Tiles.EMPTY if open else Tiles.SHALE)
			if open and y > 0:
				sim.water[MineWorld.index(at.x, at.y)] = 1
	MineCable.restring(sim, sim.anchor)
	var game: Game = await _continue_with(sim, _look_profile(CableTable.LINE))
	if game == null:
		return
	await _screens("water", 4, 0.3)
	await _shot("water_shore")
	await _hold(&"move_right", 1.3)
	await _shot("water_in")
	await _leave_to_menu()


## Through the border of the shale, and later into the Living Rock.
func _moment_layer() -> void:
	await _cross("layer", _played(4, 0, 16), MineWorld.LAYER2_ROW - 3)


func _moment_deep() -> void:
	await _cross("layer_living", _played(80, 3, MineWorld.LAYER5_ROW), MineWorld.LIVING_ROW - 2)


## Sets the miner over the border and lets him walk down through it.
func _cross(label: String, sim: MineSim, row: int) -> void:
	var column: int = MineWorld.SHAFT_X
	for y: int in range(maxi(sim.anchor.y, 0), row + 9):
		sim.world.set_tile(column, y, Tiles.EMPTY)
	sim.cell = Vector2i(column, row)
	sim.prev_cell = sim.cell
	MineCable.restring(sim, sim.anchor)
	sim.air = float(sim.gear.air_ticks)
	var game: Game = await _continue_with(sim, _look_profile(CableTable.LINE))
	if game == null:
		return
	Input.action_press(&"move_down")
	await _screens(label, 12, 0.3)
	Input.action_release(&"move_down")
	await _leave_to_menu()


func _moment_cut() -> void:
	var game: Game = await _continue_with(_played(7, 0, 40), _look_profile(CableTable.LINE))
	if game == null:
		return
	game.sim.air = float(game.sim.gear.air_ticks)
	game.sim.sheath_left = 0
	var at: Vector2i = game.sim.cell + Vector2i(0, -2)
	game.sim.cut_cable(at)
	# The next step clears what happened between two steps, so the cut is told here.
	game._on_event(Vector4i(MineSim.Ev.CUT, at.x, at.y, 0))
	await _screens("cut", 12, 0.12)
	await _wait(1.0)
	await _shot("cut_after")
	# Away from the broken end, and back to it.
	Input.action_press(&"move_down")
	await _screens("cut_away", 3, 0.4)
	Input.action_release(&"move_down")
	Input.action_press(&"move_up")
	await _screens("cut_back", 6, 0.3)
	Input.action_release(&"move_up")
	await _leave_to_menu()


## The last seconds of air, and what comes after them.
func _moment_blackout() -> void:
	var game: Game = await _continue_with(_played(7, 0, 40), _look_profile(CableTable.LINE))
	if game == null:
		return
	var second: float = float(Loadout.TICKS_PER_SECOND)
	game.sim.air = second * 7.0
	await _screens("near_blackout", 12, 0.5)
	game.sim.air = minf(game.sim.air, second * 0.5)
	await _screens("blackout", 12, 0.25)
	await _wait(1.0)
	await _shot("blackout_card")
	await _end_to_menu()


## The heart taken, the haul, the winch that takes it, the ride and the words.
func _moment_heart() -> void:
	var began: int = Time.get_ticks_usec()
	var sim: MineSim = MineSim.new(91, _deep_levels(), null, CableTable.CHAIN)
	sim.begin_at_station(3)
	var heart: Vector2i = sim.heart_home
	for y: int in range(MineWorld.LIVING_ROW, heart.y):
		sim.world.set_tile(heart.x, y, Tiles.EMPTY)
	sim.water.clear()
	sim.cell = heart + Vector2i(0, -3)
	sim.prev_cell = sim.cell
	MineCable.restring(sim, MineWorld.HEART_STATION)
	FrameWatch.exclude(began)
	var game: Game = await _continue_with(sim, _deep_profile(CableTable.CHAIN))
	if game == null:
		return
	await _wait(0.5)
	await _shot("heart_chamber")
	Input.action_press(&"move_down")
	await _screens("heart_taken", 12, 0.25)
	Input.action_release(&"move_down")
	await _bot_play(func() -> bool: return game.sim.tension > 0.6, 30.0)
	await _shot("heart_strain")
	Engine.time_scale = FAST
	await _bot_play(func() -> bool: return game.sim.state != MineSim.State.PLAYING, 90.0)
	Engine.time_scale = 1.0
	_release_all()
	_check(game.sim.state == MineSim.State.WON, "the heart is brought up")
	await _screens("heart_home", 12, 0.3)
	await _screens("ending", 21, 0.85)
	await _wait(3.0)
	await _shot("ending_card")
	await _end_to_menu()
