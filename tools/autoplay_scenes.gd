extends "res://tools/autoplay_driver.gd"
## Staged scenes of the visual playtest: descents that are set up by hand to look at one
## thing: the walls, the poses of the miner, layer 4, the harder modes.
## The played tour is in autoplay.gd.

const SHEET_CELL: Vector2i = Vector2i(300, 300)
const SHEET_COLUMNS: int = 4
const LATE_LEVELS: Dictionary = {
	"cable": 5,
	"drill": 4,
	"tank": 4,
	"bag": 1,
	"winch": 3,
	"grease": 2,
	"lamp": 2,
	"jacket": 1,
	"pitons": 2,
	"dynamite": 1
}

const VAULT_LEVELS: Dictionary = {
	"cable": 5,
	"drill": 4,
	"tank": 5,
	"bag": 3,
	"winch": 4,
	"grease": 3,
	"lamp": 3,
	"jacket": 2,
	"sheath": 1
}

var _sheet: Array[Image] = []


## A profile and a descent become the save, then the game continues them from the menu.
func _continue_with(sim: MineSim, profile: Profile) -> Game:
	FrameWatch.note("~a mine staged by the tool")
	profile.levels = sim.levels.duplicate()
	profile.hints_seen.assign(["TIP_START", "TIP_ORE", "TIP_CABLE", "HELP_GAUGES"])
	Save.data["mine"] = profile.to_dict()
	Save.data["run"] = MineSnapshot.save(sim)
	Save.data["trial"] = {}
	await _focus_menu("Play")
	await _key(KEY_ENTER)
	await _wait(1.6)
	return _game()


func _veteran(cable: int = CableTable.LINE) -> Profile:
	var profile: Profile = Profile.new()
	profile.descents = 4
	profile.money = 640
	profile.best_depth = 107
	profile.deepest_layer = 3
	profile.take_cable(cable)
	return profile


## Digs a shaft and a tunnel by hand and lets the miner walk to its end without drawing.
func _walked(from_row: int, row: int, column: int, cable: int = CableTable.LINE) -> MineSim:
	var began: int = Time.get_ticks_usec()
	var sim: MineSim = MineSim.new(43, LATE_LEVELS, null, cable)
	sim.goal_layer = 9
	if from_row > 0:
		sim.begin_at_station()
	for y: int in range(from_row, row + 1):
		sim.world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
	var side: int = signi(column - MineWorld.SHAFT_X)
	for x: int in range(MineWorld.SHAFT_X, column + side, side):
		sim.world.set_tile(x, row, Tiles.EMPTY)
	for tick: int in 6000:
		if sim.cell == Vector2i(column, row) and sim.move_left == 0:
			break
		sim.air = float(sim.gear.air_ticks)
		sim.heat = 0.0
		sim.fray = 0.0
		var down: bool = sim.cell.y < row
		sim.step(Vector2i.DOWN if down else Vector2i(side, 0), false, false, false)
	sim.rocks.clear()
	sim.wobbles.clear()
	_check(sim.cell == Vector2i(column, row), "the miner stands at the wall")
	FrameWatch.exclude(began)
	return sim


func _walls() -> void:
	TouchControls.force_visible = Mobile.is_phone()
	for place: Vector3i in [
		Vector3i(0, 14, 1),
		Vector3i(0, 14, MineWorld.WIDTH - 2),
		Vector3i(MineWorld.KILN_ROW, 96, 1),
		Vector3i(MineWorld.KILN_ROW, 96, MineWorld.WIDTH - 2)
	]:
		# Hemp has the longest list of gauges.
		var cable: int = CableTable.HEMP if place.x > 0 else CableTable.LINE
		var sim: MineSim = _walked(place.x, place.y, place.z, cable)
		sim.heat = 0.4 if place.x > 0 else 0.0
		sim.cargo[2] = 5
		var game: Game = await _continue_with(sim, _veteran(cable))
		if game == null:
			return
		var side: String = "left" if place.z == 1 else "right"
		game.hud.show_tip(tr("TIP_HEAT_HIGH").format({"key": "Space"}))
		# Out and back at full speed: the camera may never fall so far behind.
		var away: StringName = &"move_right" if place.z == 1 else &"move_left"
		var back: StringName = &"move_left" if place.z == 1 else &"move_right"
		await _hold_watched(game, away, 1.0)
		await _hold_watched(game, back, 1.3)
		for warning: int in 2:
			game.feedback.handle(
				Vector4i(MineSim.Ev.HEAT_WARN, game.sim.cell.x, game.sim.cell.y, 0)
			)
		_check(game.view.fx.texts().count(tr("GAME_HOT_CABLE")) == 1, "a warning is said once")
		await _hold_watched(game, back, 0.35)
		await _shot("wall_%s_row_%d" % [side, place.y])
		await _leave_to_menu()
	TouchControls.force_visible = false


## Holds an action and checks in every frame that no panel covers the miner.
func _hold_watched(game: Game, action: StringName, seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	Input.action_press(action)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		if game.covered_by() != Rect2():
			_fail("a panel covers the miner at %s" % game.sim.cell)
			break
	Input.action_release(action)


## Everything the miner does, in one picture.
func _poses() -> void:
	var sim: MineSim = _walked(MineWorld.KILN_ROW, 80, MineWorld.SHAFT_X + 6)
	for x: int in range(MineWorld.SHAFT_X + 1, MineWorld.SHAFT_X + 12):
		sim.world.set_tile(x, 81, Tiles.OBSIDIAN)
		sim.world.set_tile(x, 79, Tiles.BASALT)
	for y: int in range(76, 81):
		sim.world.set_tile(MineWorld.SHAFT_X + 7, y, Tiles.OBSIDIAN)
	var game: Game = await _continue_with(sim, _veteran())
	if game == null:
		return
	_sheet.clear()
	await _wait(0.5)
	await _pose_shot(game)
	Input.action_press(&"move_left")
	await _wait(0.2)
	await _pose_shot(game)
	await _wait(0.07)
	await _pose_shot(game)
	Input.action_release(&"move_left")
	await _wait(0.3)
	for action: StringName in [&"move_down", &"move_up"]:
		await _hold(action, 0.2)
		await _pose_shot(game)
	await _hold(&"move_right", 1.2)
	await _hold(&"move_right", 0.1)
	await _pose_shot(game)
	game.feedback.handle(Vector4i(MineSim.Ev.ROCK_HIT, game.sim.cell.x, game.sim.cell.y, 0))
	await _wait(0.1)
	await _pose_shot(game)
	game.sim.cargo[2] = game.sim.gear.bag_size
	await _wait(0.6)
	await _pose_shot(game)
	Input.action_press(&"move_left")
	await _wait(0.2)
	await _pose_shot(game)
	Input.action_release(&"move_left")
	Input.action_press(&"action_primary")
	await _wait(0.12)
	await _pose_shot(game)
	for frame: int in 400:
		if game.sim.cell.x == MineWorld.SHAFT_X and game.sim.cell.y < 78:
			break
		await get_tree().process_frame
	await _pose_shot(game)
	Input.action_release(&"action_primary")
	await _wait(0.4)
	await _pose_shot(game)
	Input.action_press(&"move_up")
	await _wait(0.15)
	await _pose_shot(game)
	Input.action_release(&"move_up")
	await _wait(0.2)
	await _hold(&"move_down", 0.6)
	Input.action_press(&"move_down")
	await _wait(0.2)
	Input.action_release(&"move_down")
	game.sim.cut_cable(game.sim.cell + Vector2i(0, -6))
	await _wait(0.5)
	await _pose_shot(game)
	game.sim.air = 1.0
	await _wait(0.4)
	await _pose_shot(game)
	_save_sheet("poses")
	await _wait(2.5)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(1.5)
	await _expect_scene("MainMenu")


## Cuts the miner out of the screen.
func _pose_shot(game: Game) -> void:
	await RenderingServer.frame_post_draw
	if blind:
		return
	FrameWatch.note("~contact sheet")
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var ratio: float = float(image.get_width()) / get_viewport().get_visible_rect().size.x
	var at: Vector2 = game.view.to_screen(game.view.miner_position()) * ratio
	var corner: Vector2i = Vector2i(at) - SHEET_CELL / 2
	_sheet.append(image.get_region(Rect2i(corner, SHEET_CELL)))


func _save_sheet(label: String, columns: int = SHEET_COLUMNS) -> void:
	if blind:
		_shot_index += 1
		FrameWatch.place = label
		return
	FrameWatch.note("~contact sheet")
	var rows: int = ceili(float(_sheet.size()) / float(columns))
	var all: Image = Image.create_empty(
		SHEET_CELL.x * columns, SHEET_CELL.y * rows, false, Image.FORMAT_RGBA8
	)
	for at: int in _sheet.size():
		var spot: Vector2i = Vector2i(at % columns, at / columns) * SHEET_CELL
		all.blit_rect(_sheet[at], Rect2i(Vector2i.ZERO, SHEET_CELL), spot)
	_shot_index += 1
	var file: String = "%s/%s%02d_%s.png" % [_out_dir, _prefix, _shot_index, label]
	if all.save_png(ProjectSettings.globalize_path(file)) != OK:
		_fail("cannot save %s" % file)


## Layer 4 with late equipment, from the winch in the Iron Hall to the lock.
func _vault(cable: int) -> void:
	var sim: MineSim = MineSim.new(60 + cable, VAULT_LEVELS, null, cable)
	sim.begin_at_station(2)
	var profile: Profile = _veteran(cable)
	profile.deepest_layer = 4
	var game: Game = await _continue_with(sim, profile)
	if game == null:
		return
	var label: String = CableTable.IDS[cable]
	await _shot("vault_station_%s" % label)
	var shots: Dictionary[String, bool] = {}
	var look: Callable = func() -> void: _vault_shots(game, shots, label)
	await _bot_play(func() -> bool: return game.sim.depth() > MineWorld.VAULT_ROW + 9, 40.0, look)
	Engine.time_scale = FAST
	await _bot_play(
		func() -> bool: return game.sim.stations == 3 or game.sim.state != MineSim.State.PLAYING,
		200.0,
		look
	)
	Engine.time_scale = 1.0
	if game.sim.stations == 3:
		await _wait(1.0)
		await _shot("living_hall_%s" % label)
	if game.sim.state == MineSim.State.PLAYING:
		await _leave_to_menu()
		return
	await _wait(2.4)
	_expect_node("RunEndScreen")
	await _shot("vault_end_%s" % label)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(1.5)
	await _expect_scene("MainMenu")


func _vault_shots(game: Game, shots: Dictionary[String, bool], label: String) -> void:
	var sim: MineSim = game.sim
	var wanted: String = ""
	if sim.depth() >= MineWorld.VAULT_ROW + 3:
		wanted = "vault_banner_"
	if sim.depth() >= MineWorld.VAULT_ROW + 14:
		wanted = "vault_deep_"
	if sim.held_cells.size() >= 4:
		wanted = "vault_grip_"
	if sim.fray > 0.6:
		wanted = "vault_fray_"
	if sim.cable_cut:
		wanted = "vault_cut_"
	if sim.depth() >= MineWorld.LOCK_ROW - 2:
		wanted = "vault_lock_"
	for event: Vector4i in sim.events:
		match event.x:
			MineSim.Ev.SPARK:
				wanted = "vault_spark_"
			MineSim.Ev.PULSE_HIT:
				wanted = "vault_pulse_"
			MineSim.Ev.SPILL:
				wanted = "vault_spill_"
			MineSim.Ev.ROOM:
				wanted = "vault_room_%d_" % event.w
	if not wanted.is_empty():
		_want(wanted + label, shots)


## The choice before a mine for an old hand, then a start in the Iron Hall on the last shift.
func _choices() -> void:
	var profile: Profile = _veteran()
	profile.money = 9000
	profile.deepest_layer = 5
	profile.shifts_open = ShiftTable.LAST
	profile.levels = VAULT_LEVELS.duplicate()
	profile.hints_seen.assign(["TIP_START", "TIP_ORE", "TIP_CABLE", "HELP_GAUGES"])
	Save.data["mine"] = profile.to_dict()
	Save.data["run"] = {}
	Save.data["trial"] = {}
	await _focus_menu("Play")
	await _key(KEY_ENTER)
	await _wait(1.6)
	var game: Game = _game()
	if game != null and game.overlay() is ChartScreen:
		# An old hand picks the mine first, then the cable for it.
		var charts: ChartScreen = game.overlay()
		charts.pick(0)
		await _wait(0.8)
	if game == null or not game.overlay() is CableScreen:
		_fail("the choice of cable is open")
		return
	var screen: CableScreen = game.overlay()
	await _shot("choice_day_shift")
	await _key(KEY_UP)
	await _shot("choice_options_focused")
	for step: int in ShiftTable.LAST:
		screen.next_shift()
	screen.next_start()
	screen.next_start()
	await _shot("choice_last_shift")
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.8)
	_check(game.sim.shift == ShiftTable.LAST, "the mine runs on the last shift")
	_check(game.sim.cell.y == MineWorld.DEEP_STATION.y, "the miner starts in the Iron Hall")
	_check(game.profile.money < 9000, "the start is paid")
	await _shot("last_shift_start")
	await _leave_to_menu()


func _weekly_dig() -> void:
	await _focus_menu("Weekly")
	await _shot("menu_weekly")
	for attempt: int in 2:
		await _focus_menu("Weekly")
		await _key(KEY_ENTER)
		await _wait(1.2)
		var game: Game = _game()
		if game == null:
			return
		_check(game.weekly, "the weekly dig starts from the menu")
		if attempt == 0:
			await _shot("weekly_start")
		Engine.time_scale = FAST
		await _bot_play(func() -> bool: return game.sim.dives >= 1, 90.0)
		await _climb_out(game)
		Engine.time_scale = 1.0
		await _wait(0.3)
		if game.sim.state == MineSim.State.PLAYING:
			await _key(KEY_E)
		else:
			await _wait(2.0)
		await _wait(0.8)
		_expect_node("RunEndScreen")
		await _shot("weekly_board_%d" % (attempt + 1))
		await _key(KEY_DOWN)
		await _key(KEY_ENTER)
		await _wait(1.5)
		await _expect_scene("MainMenu")
	await _shot("menu_with_weekly_score")


## The menu of a demo build: the badge and the way to the store page, which on app id 480 is
## a toast and opens nothing.
func _demo_menu() -> void:
	var full: Entitlements = Platform.entitlements
	Platform.entitlements = Entitlements.new(
		Platform.backend,
		Platform.iap,
		Entitlements.Model.PREMIUM,
		true,
		GameConfig.DLC_APP_IDS,
		GameConfig.FULL_UNLOCK_PRODUCT
	)
	SceneRouter.go_to_menu()
	await _wait(1.5)
	await _focus_menu("Store")
	await _shot("menu_demo")
	await _key(KEY_ENTER)
	await _wait(0.5)
	var said: String = SceneRouter.toast_text()
	var later: bool = said == "DEMO_STORE_LATER" or said == tr("DEMO_STORE_LATER")
	_check(later, "the demo menu says the store page comes later")
	await _shot("menu_demo_store")
	Platform.entitlements = full
	SceneRouter.go_to_menu()
	await _wait(1.5)
