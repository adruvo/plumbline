extends "res://tools/autoplay_mouse.gd"
## The same moments every time, to compare how the game looks before and after a change: the
## bot plays each mine ahead without drawing, tick by tick, so the picture is the same mine at
## the same depth on every run. Then the motion as contact sheets, then every menu.

const LOOK_LEVELS: Dictionary = {
	"cable": 6, "drill": 5, "tank": 5, "bag": 4, "winch": 4, "lamp": 4, "pitons": 2, "dynamite": 1
}
const NATURE_SEED: int = 77
const FILM_FRAMES: int = 12
## Seconds of play between two frames.
const FILM_STEP: float = 0.045


func _look(part: String) -> void:
	await _expect_scene("MainMenu")
	await _wait(1.0)
	await _shot("menu")
	if part == "natures":
		await _look_natures()
	elif part != "menus":
		await _look_mines("" if part == "mines" or part == "look" else part)
	if part == "menus" or part == "look":
		await _look_menus()


## station: which winch the mine starts from, 0 for the surface. depth: the row to stop at.
## only: names of places with commas between them, all of them when empty.
func _look_mines(only: String) -> void:
	for place: Array in [
		["soil", 4, 0, 16],
		["shale", 7, 0, 40],
		["kiln", 41, 1, MineWorld.KILN_ROW + 16],
		["kiln_low", 43, 1, MineWorld.KILN_ROW + 34],
		["vault", 60, 2, MineWorld.VAULT_ROW + 14],
		["living", 80, 3, MineWorld.LIVING_ROW + 12]
	]:
		var label: String = place[0]
		var seed_value: int = place[1]
		if not only.is_empty() and not only.split(",").has(label):
			continue
		var station: int = place[2]
		var depth: int = place[3]
		var game: Game = await _continue_with(
			_played(seed_value, station, depth), _look_profile(CableTable.LINE)
		)
		if game == null:
			return
		await _shot("mine_%s" % label)
		if label == "shale":
			await _look_boulders(game)
		if label == "kiln":
			await _look_lava(game)
		if label == "soil":
			await _look_motion(game)
		await _leave_to_menu()


## The Kiln and the Vault of every nature: seven mines must not look like one.
func _look_natures() -> void:
	for nature: int in NatureTable.COUNT:
		var world: MineWorld = MineWorld.generate_career(NATURE_SEED + nature, nature)
		for station: int in [1, 2]:
			var depth: int = [0, MineWorld.KILN_ROW + 14, MineWorld.VAULT_ROW + 12][station]
			var sim: MineSim = _played(world.seed_value, station, depth, world)
			var game: Game = await _continue_with(sim, _look_profile(CableTable.LINE))
			if game == null:
				return
			await _shot("%s_%d" % [NatureTable.IDS[nature], station])
			await _leave_to_menu()


func _look_profile(cable: int) -> Profile:
	var profile: Profile = _veteran(cable)
	profile.deepest_layer = 5
	profile.best_depth = 190
	profile.hearts = 1
	return profile


## A mine played ahead by the bot until the miner stands still at this depth.
func _played(seed_value: int, station: int, depth: int, world: MineWorld = null) -> MineSim:
	var began: int = Time.get_ticks_usec()
	var levels: Dictionary = {}
	for id: String in LOOK_LEVELS:
		var wanted: int = LOOK_LEVELS[id]
		levels[id] = mini(wanted, UpgradeTable.max_level(StringName(id)))
	var sim: MineSim = MineSim.new(seed_value, levels, world, CableTable.LINE)
	sim.goal_layer = 9
	if station > 0:
		sim.begin_at_station(station)
	var bot: MineBot = MineBot.new()
	for tick: int in 60000:
		if sim.state != MineSim.State.PLAYING:
			break
		if sim.cell.y >= depth and sim.move_left == 0:
			break
		sim.air = float(sim.gear.air_ticks)
		bot.decide(sim)
		sim.step(bot.move, false, false, false)
	sim.gas.clear()
	FrameWatch.exclude(began)
	return sim


## Three boulders round the miner: at rest, side by side, one on the other.
func _look_boulders(game: Game) -> void:
	var cell: Vector2i = game.sim.cell
	for offset: Vector2i in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(2, -1)]:
		var at: Vector2i = cell + offset
		game.sim.world.set_tile(at.x, at.y + 1, Tiles.SHALE)
		game.sim.world.set_tile(at.x, at.y, Tiles.BOULDER)
		game.sim.dirty_cells.append(at)
		game.sim.dirty_cells.append(at + Vector2i.DOWN)
	await _wait(0.4)
	await _shot("boulders")


## A pool of lava beside the miner, with ore in the wall behind it.
func _look_lava(game: Game) -> void:
	var cell: Vector2i = game.sim.cell
	for x: int in range(1, 5):
		for y: int in range(-1, 2):
			var at: Vector2i = cell + Vector2i(x, y)
			if not MineWorld.in_grid(at.x, at.y):
				continue
			game.sim.world.set_tile(at.x, at.y, Tiles.BASALT if y == 1 else Tiles.EMPTY)
			game.sim.dirty_cells.append(at)
			if x >= 3 and y == 0:
				game.sim.lava[MineWorld.index(at.x, at.y)] = MineFluids.LAVA_TICKS
	await _wait(0.3)
	await _shot("lava")


## Digging sideways, a fall with a landing, and the winch, each as a row of frames.
func _look_motion(game: Game) -> void:
	var cell: Vector2i = game.sim.cell
	for x: int in range(-3, 4):
		for y: int in range(-5, 2):
			var at: Vector2i = cell + Vector2i(x, y)
			var open: bool = x == 0 and y < 1 or (absi(x) < 2 and y == 0)
			if at.y > 0 and at.x > 0:
				game.sim.world.set_tile(at.x, at.y, Tiles.EMPTY if open else Tiles.STONE)
				game.sim.dirty_cells.append(at)
	await _wait(0.3)
	game.sim.gear.drill_power = 2
	await _film(game, "dig", &"move_right", 2)
	await _wait(0.6)
	await _film(game, "reel", &"action_primary", 1)
	game.sim.gear.drill_power = 8
	await _film(game, "drop", &"move_down", 2)
	_release_all()
	game.sim.air = float(game.sim.gear.air_ticks) * 0.07
	await _wait(0.9)
	await _shot("low_air")
	game.sim.air = float(game.sim.gear.air_ticks)


## A row of frames while an action is held, at half speed so the readback of
## the screen skips little.
func _film(game: Game, label: String, action: StringName, skip: int) -> void:
	_sheet.clear()
	Engine.time_scale = 0.5
	Input.action_press(action)
	for frame: int in FILM_FRAMES:
		await get_tree().create_timer(FILM_STEP * float(skip)).timeout
		await _pose_shot(game)
	Input.action_release(action)
	Engine.time_scale = 1.0
	_save_sheet("film_%s" % label)


func _look_menus() -> void:
	var profile: Profile = _look_profile(CableTable.LINE)
	profile.money = 9000
	profile.hearts = 1
	profile.orders_done = 3
	profile.cables_owned = PackedInt32Array([0, 1, 2])
	profile.shifts_open = 3
	profile.levels = LOOK_LEVELS.duplicate()
	profile.hints_seen.assign(["TIP_START", "TIP_ORE", "TIP_CABLE"])
	Save.data["mine"] = profile.to_dict()
	Save.data["run"] = {}
	await _focus_menu("Play")
	await _key(KEY_ENTER)
	await _wait(2.2)
	var game: Game = _game()
	if game == null or not game.overlay() is ChartScreen:
		_fail("the charts are on the table")
		return
	await _shot("charts")
	await _key(KEY_ENTER)
	await _wait(1.0)
	await _shot("cables")
	await _key(KEY_ENTER)
	await _wait(1.0)
	await _shot("surface")
	for stage: int in 3:
		if stage == 0:
			game.profile.levels = {"cable": 1, "drill": 1}
			game.profile.money = 150
		elif stage == 1:
			game.profile.levels = {
				"cable": 2, "drill": 2, "tank": 2, "winch": 1, "bag": 2, "lamp": 1
			}
			game.profile.money = 420
			game.profile.stops = PackedInt32Array([TripLog.Stop.AIR])
		else:
			game.profile.levels = LOOK_LEVELS.duplicate()
			game.profile.money = 9000
		game.open_shop()
		await _wait(0.8)
		await _shot("shop_%s" % ["early", "middle", "late"][stage])
		await _key(KEY_ESCAPE)
		await _wait(0.5)
	await _look_relics(game)
	await _look_ends()


func _look_relics(game: Game) -> void:
	for pair: PackedInt32Array in [
		PackedInt32Array([RelicTable.LODESTONE]),
		PackedInt32Array([RelicTable.SPOOL, RelicTable.KNIFE])
	]:
		var popup: RelicPopup = RelicPopup.new()
		popup.relics = pair
		game.open_overlay(popup)
		popup.closed.connect(game.close_overlay)
		await _wait(0.9)
		await _shot("relic_%d" % pair.size())
		await _key(KEY_ENTER)
		await _wait(0.5)
	game.sim.relics = PackedInt32Array([RelicTable.LODESTONE, RelicTable.KNIFE, RelicTable.WORM])
	await _key(KEY_ESCAPE)
	await _wait(0.6)
	await _shot("pause")
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	await _leave_to_menu()


func _look_ends() -> void:
	for mode: RunEndScreen.Mode in [RunEndScreen.Mode.LOSS, RunEndScreen.Mode.WIN]:
		var screen: RunEndScreen = RunEndScreen.new()
		screen.mode = mode
		screen.depth = 96
		screen.banked = 1840
		screen.score = 1840 + 96 * 5
		screen.bonus = MineSim.WIN_BONUS
		screen.is_record = true
		get_tree().current_scene.add_child(screen)
		await _wait(1.4)
		await _shot("end_%s" % ("loss" if mode == RunEndScreen.Mode.LOSS else "win"))
		screen.queue_free()
		await _wait(0.3)
	for page: String in ["Contracts", "Ledger", "Settings", "Credits"]:
		await _focus_menu(page)
		await _key(KEY_ENTER)
		await _wait(0.8)
		await _shot("page_%s" % page.to_lower())
		await _key(KEY_ESCAPE)
		await _wait(0.6)
