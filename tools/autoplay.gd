extends "res://tools/autoplay_career.gd"
## Scripted visual playtest. Plays the real game through simulated input and saves a PNG
## of every distinct screen to out/autoplay/ (out/autoplay_<width>/ for other widths).
## Needs a real window (not --headless).
##
## Run: tools\autoplay.cmd [WxH] [scenario]      (or: godot --path . -- --autoplay=smoke)
##   quick   menu, settings, first dive by hand, shop
##   start   quick, then pause, save and continue, a blackout, the choice of cable
##   career  a bot career from nothing through the seal into the Ember Hall
##   career_pad, career_touch  a whole career to the heart with one device alone
##   kiln    layer 3 on three cable types, through the gate
##   vault   layer 4 on every cable type, the lock
##   deep    layer 5 on every cable type
##   drum    the Old Drum, its heart, and what is different in a round under the heart
##   hearts, journeys  the seven hearts, the places of their mines; "hearts_4" is one of them
##   finale  the heart, the ending and the endless mine under it
##   modes   the shift and start choice, every shift, the weekly dig
##   charts  the three charts, a played mine of every nature, two relics to choose from
##   rooms   every newer room, a nest at work and the two cables that live
##   extras  contracts, the daily dig, the demo end screen, the ledger, credits, first launch,
##           the menu of the demo and its way to the store
##   walls   the miner at both walls: nothing of the HUD may cover him
##   poses   a contact sheet of everything the miner does
##   first_en, first_sk  the first ten minutes from an empty save, a picture every few seconds
##   trips   the first five trips: what the keeper says, the thing itself, what comes of it
##   tales   what the trips after them bring, one after the other; tales_mole,flood are only some
##   jobs    the board at the winch: every kind of job from the slip to the pay; jobs_star,bell are
##           some of them, jobs_film_star every quarter of a second, jobs_landing the new winch
##   hunters the five beasts at the cable and what is done about them; hunters_eel,crab are some of
##           them, hunters_film_mole is a film, hunters_pairs two of them at once
##   look    the same moments on every run (mines, motion, menus), to compare two versions;
##           look_mines and look_menus are its halves
##   moments the first descent, a relic, a new layer, a cut, the blackout, the heart and the
##           ending as rows of whole screens; moments_cut and the like are one of them
##   miner   every state of the miner as strips of frames; miner_walk,hang are some of them
##   pages   what the longest frame costs when each page opens, the first and the second time
##   yard    the surface as the player gets richer, in the menu and between dives, at every
##           hour and in every weather; yard_rich,hours and the like are parts of it
##   ground  the beds near the surface and the rooms in them; ground_beds, ground_rooms
##   surface only the first picture of the mine, to work on its looks
##   pad     a pad alone: menu, two dives, the shop and the pause menu, pad names in every hint
##   smoke   all of it except the three above
## Exit code 0 means every step saw the screen it expected.

const SETTINGS_PATH: String = "user://%s_settings.cfg"
const SAVE_PATH: String = "user://%s_save.json"

## Scenario name from --autoplay=NAME.
var argument: String = "smoke"

var _dives_seen: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var size: Vector2i = get_window().size
	if Mobile.is_phone():
		_out_dir = "res://out/autoplay_phone_%d" % size.x
	elif size.x != 1920:
		_out_dir = "res://out/autoplay_%d" % size.x
	_prefix = "" if argument == "smoke" else argument + "_"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	# Keeps Godot from importing the screenshots as project assets.
	FileAccess.open("res://out/.gdignore", FileAccess.WRITE).close()
	# Never touch the developer's real settings and save, nor those of a tour in another size.
	var settings_path: String = SETTINGS_PATH % _out_dir.get_file()
	var save_path: String = SAVE_PATH % _out_dir.get_file()
	for path: String in [settings_path, save_path, save_path + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(settings_path)
	# "--language=sk" plays a part in Slovak.
	var language: String = DevTools.argument(DevTools.user_arguments(), "--language")
	Settings.set_language(language if not language.is_empty() else "en")
	if not DevTools.argument(DevTools.user_arguments(), "--simple-effects").is_empty():
		Settings.set_simple_effects(true)
	# "--color-safe" shows the signs over the hazards in every shot.
	if not DevTools.argument(DevTools.user_arguments(), "--color-safe").is_empty():
		Settings.set_color_safe_palette(true)
	# "--no-shots" plays the tour without a camera, to see which hitches are the game's own.
	blind = not DevTools.argument(DevTools.user_arguments(), "--no-shots").is_empty()
	Save.use_path(save_path)
	Game.forced_seed = 4
	_watch = FrameWatch.new()
	add_child(_watch)
	await _tour()
	print("AUTOPLAY WATCH: %s" % _watch.report())
	print("AUTOPLAY WATCH: slowest scene change: %s" % _watch.slowest_scene)
	print("AUTOPLAY WATCH: slowest frame: %s" % _watch.slowest_frame)
	for late: String in _watch.late:
		print("AUTOPLAY LATE: %s" % late)
	for hitch: String in _watch.hitches:
		_fail("hitch, %s" % hitch)
	_release_all()
	Engine.time_scale = 1.0
	if _failed:
		get_tree().quit(1)
		return
	print("AUTOPLAY OK: %d screenshots in %s" % [_shot_index, _out_dir])
	get_tree().quit(0)


func _tour() -> void:
	await _wait(1.5)
	var all: bool = argument == "smoke"
	if argument.begins_with("first_"):
		await _first_minutes(argument.trim_prefix("first_"))
		return
	if argument.begins_with("trips"):
		await _trips(argument.trim_prefix("trips").trim_prefix("_"))
	if argument.begins_with("tales"):
		await _tales(argument.trim_prefix("tales").trim_prefix("_"))
	if argument.begins_with("jobs"):
		await _jobs(argument.trim_prefix("jobs").trim_prefix("_"))
	if argument.begins_with("hunters"):
		await _hunters(argument.trim_prefix("hunters").trim_prefix("_"))
	await _halls_and_hearts(argument)
	if all or argument == "quick" or argument == "start":
		await _menu_and_settings()
		await _first_dive()
	if all or argument == "start":
		print("AUTOPLAY: pause, save and continue")
		await _pause_save_and_continue()
		print("AUTOPLAY: blackout")
		await _blackout()
	if all or argument == "career":
		print("AUTOPLAY: career to the Ember Hall")
		if not all:
			await _focus_menu("Play")
			await _key(KEY_ENTER)
			await _wait(1.5)
		await _career_to_the_hall()
		await _leave_to_menu()
	if all or argument == "kiln":
		for cable: int in [CableTable.LINE, CableTable.SPRING, CableTable.CHAIN]:
			print("AUTOPLAY: the Kiln on the %s" % CableTable.IDS[cable])
			await _kiln(cable)
	if all or argument == "vault":
		for cable: int in CableTable.COUNT:
			print("AUTOPLAY: the Magnet Vault on the %s" % CableTable.IDS[cable])
			await _vault(cable)
	if all or argument == "deep":
		for cable: int in CableTable.COUNT:
			print("AUTOPLAY: the Living Rock on the %s" % CableTable.IDS[cable])
			await _living(cable)
	if all or argument == "finale":
		print("AUTOPLAY: the heart, the ending, the endless mine")
		await _finale()
	for part: String in ["ground", "tools", "rigging"]:
		if argument.begins_with(part):
			await call("_" + part, argument.trim_prefix(part).trim_prefix("_"))
	if argument == "surface":
		await _surface_only()
	if argument.begins_with("look"):
		await _look(argument.trim_prefix("look_"))
	if argument.begins_with("moments"):
		await _moments(argument.trim_prefix("moments").trim_prefix("_"))
	if argument.begins_with("miner"):
		await _miner(argument.trim_prefix("miner").trim_prefix("_"))
	if argument.begins_with("yard"):
		await _yard(argument.trim_prefix("yard").trim_prefix("_"))
	if argument == "pages":
		await _pages()
	if argument.begins_with("career_"):
		await _whole_career(argument.trim_prefix("career_"))
	if argument == "pad":
		await _pad_tour()
	if argument == "mouse":
		await _mouse_tour()
	if all or argument == "modes":
		print("AUTOPLAY: shifts, deeper starts, the weekly dig")
		await _choices()
		await _weekly_dig()
	if all or argument == "charts":
		print("AUTOPLAY: charts, natures, orders")
		await _charts()
	if all or argument == "rooms":
		print("AUTOPLAY: the newer rooms, nests, roots and glass")
		await _rooms()
		await _strands()
	if all or argument == "walls":
		print("AUTOPLAY: the miner at both walls")
		await _walls()
	if all or argument == "poses":
		print("AUTOPLAY: the poses of the miner")
		await _poses()
	if all or argument == "extras":
		print("AUTOPLAY: contracts, daily dig, demo end")
		await _contracts()
		await _daily_dig()
		await _demo_screen()
		await _ledger_credits_first_launch()
		await _demo_menu()


func _menu_and_settings() -> void:
	await _expect_scene("MainMenu")
	await _wait(0.8)
	await _shot("menu")
	await _key(KEY_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _shot("menu_gamepad_hints")
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	# On a phone the menu stands two by two, and the settings have no window and no vsync row.
	var phone: bool = Mobile.is_phone()
	if phone:
		await _focus_menu("Settings")
	await _key(KEY_ENTER)
	await _wait(0.5)
	_expect_node("SettingsScreen")
	await _shot("settings")
	await _down_to_the_language()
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
	for step: int in 4:
		await _key(KEY_UP)
	if phone:
		await _focus_menu("Play")


func _down_to_the_language() -> void:
	for step: int in 12:
		var cycle: OptionCycle = get_viewport().gui_get_focus_owner() as OptionCycle
		if cycle != null and cycle.current_text() == "English":
			return
		await _key(KEY_DOWN)
	_fail("the settings have a language")


## The first minutes as a new player: dig by hand, find ore, reel back, sell, shop.
func _first_dive() -> void:
	await _key(KEY_ENTER)
	await _wait(1.2)
	await _expect_scene("Game")
	var game: Game = _game()
	if game == null:
		return
	await _shot("game_surface_start")
	await _hold(&"move_down", 2.2)
	await _shot("game_first_dig")
	await _hold(&"move_down", 1.6)
	await _hold(&"move_right", 1.4)
	await _hold(&"move_down", 1.2)
	await _hold(&"move_left", 2.0)
	await _shot("game_cable_bends")
	await _hold(&"action_primary", 0.7)
	await _shot("game_reeling")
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
	await _expect_scene("MainMenu")
	await _shot("menu_continue")
	await _key(KEY_ENTER)
	await _wait(1.4)
	await _expect_scene("Game")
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
	await _expect_scene("Game")
	_check(_game().profile.descents == 1, "the lost descent is recorded")
	# One cable and no money for another: no question is asked, the next mine is simply there.
	_check(_game().overlay() == null, "a new miner is not asked for a cable")
	await _shot("next_mine")


## Dive after dive with the bot, buying in the shop, until the lower winch runs.
func _career_to_the_hall() -> void:
	var shots: Dictionary[String, bool] = {}
	var deadline: int = Time.get_ticks_msec() + 30 * 60 * 1000
	while Time.get_ticks_msec() < deadline and not _failed:
		var game: Game = _game()
		if game == null:
			return
		if game.overlay() is CableScreen:
			if not shots.has("cable_choice"):
				shots["cable_choice"] = true
				await _shot("cable_choice")
			await _key(KEY_ENTER)
			await _wait(0.4)
		Engine.time_scale = FAST
		_dives_seen = game.sim.dives
		await _bot_play(
			func() -> bool: return _career_stop(game),
			120.0,
			func() -> void: _career_shots(game, shots)
		)
		Engine.time_scale = 1.0
		_release_all()
		if game.sim.stations > 0:
			break
		if game.sim.state == MineSim.State.LOST:
			await _wait(2.2)
			await _key(KEY_ENTER)
			await _wait(1.5)
			continue
		await _climb_out(game)
		if not _standing_at_base(game):
			continue
		if game.sim.empty_dives >= Career.GIVE_UP_DIVES:
			await _open_new_mine(game)
			continue
		await _shop_visit(game, shots)
	var last: Game = _game()
	_check(last != null and last.sim.stations > 0, "the bot reaches the Ember Hall")
	await _wait(1.2)
	await _shot("game_ember_hall")
	await _climb_out(last)
	await _wait(0.6)
	await _shot("game_station")


func _shop_visit(game: Game, shots: Dictionary[String, bool]) -> void:
	await _key(KEY_E)
	await _wait(0.5)
	if not game.overlay() is ShopScreen:
		return
	await _buy_what_the_bot_would(game)
	if not shots.has("shop_late") and game.profile.level(UpgradeTable.CABLE) >= 3:
		shots["shop_late"] = true
		await _shot("shop_late_game")
	await _key(KEY_ESCAPE)
	await _wait(0.3)


func _career_stop(game: Game) -> bool:
	var sim: MineSim = game.sim
	if sim.state != MineSim.State.PLAYING or sim.stations > 0:
		return true
	if sim.dives == _dives_seen:
		return false
	_dives_seen = sim.dives
	if sim.empty_dives >= Career.GIVE_UP_DIVES:
		return true
	var copy: Profile = Profile.from_dict(game.profile.to_dict())
	return not ShopAdvice.shop(copy).is_empty()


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
	if sim.in_water():
		wanted = "game_water"
	if not sim.gas.is_empty() and sim.in_gas():
		wanted = "game_gas"
	if sim.depth() >= MineWorld.SEAL_ROW - 1:
		wanted = "game_seal"
	for event: Vector4i in sim.events:
		if event.x == MineSim.Ev.SAWN:
			wanted = "game_sawn"
		elif event.x == MineSim.Ev.ROOM:
			wanted = "game_room_%d" % event.w
	_want(wanted, shots)


## Layer 3 with late equipment: continues a saved descent that stands at the lower winch.
func _kiln(cable: int) -> void:
	var profile: Profile = Profile.new()
	profile.descents = 4
	profile.money = 1500
	profile.deepest_layer = 3
	profile.take_cable(cable)
	profile.levels = {"cable": 5, "drill": 4, "tank": 4, "bag": 2, "winch": 3, "lamp": 3}
	profile.hints_seen.assign(["TIP_START", "TIP_ORE", "TIP_CABLE"])
	var start: MineSim = MineSim.new(40 + cable, profile.levels, null, cable)
	start.begin_at_station()
	Save.data["mine"] = profile.to_dict()
	Save.data["run"] = MineSnapshot.save(start)
	Save.data["trial"] = {}
	await _focus_menu("Play")
	await _key(KEY_ENTER)
	await _wait(1.6)
	var game: Game = _game()
	if game == null:
		return
	var label: String = CableTable.IDS[cable]
	_check(game.sim.cable == cable, "the saved cable type is used")
	await _shot("kiln_station_%s" % label)
	var shots: Dictionary[String, bool] = {}
	await _bot_play(
		func() -> bool: return game.sim.depth() > MineWorld.KILN_ROW + 8,
		40.0,
		func() -> void: _kiln_shots(game, shots, label)
	)
	Engine.time_scale = FAST
	await _bot_play(
		func() -> bool: return game.sim.stations == 2 or game.sim.state != MineSim.State.PLAYING,
		150.0,
		func() -> void: _kiln_shots(game, shots, label)
	)
	Engine.time_scale = 1.0
	if game.sim.state == MineSim.State.PLAYING:
		if game.sim.stations == 2:
			await _wait(1.0)
			await _shot("iron_hall_%s" % label)
		await _leave_to_menu()
		return
	await _wait(2.4)
	_expect_node("RunEndScreen")
	await _shot("kiln_end_%s" % label)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(1.5)
	await _expect_scene("MainMenu")


func _kiln_shots(game: Game, shots: Dictionary[String, bool], label: String) -> void:
	var sim: MineSim = game.sim
	var wanted: String = ""
	if sim.depth() >= MineWorld.KILN_ROW + 8:
		wanted = "kiln_deep_"
	if sim.heat > 0.25:
		wanted = "kiln_warm_"
	if sim.heat > 0.6:
		wanted = "kiln_hot_"
	if sim.lava.size() >= 4:
		wanted = "kiln_lava_"
	if sim.cable_cut:
		wanted = "kiln_cut_"
	if sim.depth() >= MineWorld.GATE_ROW - 1:
		wanted = "kiln_gate_"
	for event: Vector4i in sim.events:
		if (
			event.x == MineSim.Ev.VENT
			and sim.cell.distance_squared_to(Vector2i(event.y, event.z)) < 36
		):
			wanted = "kiln_vent_"
		elif event.x == MineSim.Ev.ROOM:
			wanted = "kiln_room_%d_" % event.w
	if not wanted.is_empty():
		_want(wanted + label, shots)


## The board with every contract open, then one contract played by the bot to its end.
func _contracts() -> void:
	var profile: Profile = Profile.new()
	profile.deepest_layer = 2
	profile.descents = 2
	profile.finish_contract(1)
	Save.data["mine"] = profile.to_dict()
	Save.data["run"] = {}
	await _focus_menu("Contracts")
	await _key(KEY_ENTER)
	await _wait(0.6)
	_expect_node("ContractsScreen")
	await _shot("contracts")
	Settings.set_language("sk")
	await _wait(0.4)
	await _shot("contracts_slovak")
	Settings.set_language("en")
	await _key(KEY_ENTER)
	await _wait(1.5)
	var game: Game = _game()
	if game == null:
		return
	_check(game.contract == 0, "the first contract runs")
	await _shot("contract_start")
	Engine.time_scale = FAST
	await _bot_play(func() -> bool: return game.sim.dives >= 1, 60.0)
	Engine.time_scale = 1.0
	await _shot("contract_progress")
	Engine.time_scale = FAST
	await _bot_play(func() -> bool: return game.overlay() is RunEndScreen, 240.0)
	Engine.time_scale = 1.0
	await _wait(2.4)
	_expect_node("RunEndScreen")
	await _shot("contract_end")
	await _key(KEY_ENTER)
	await _wait(1.5)
	await _expect_scene("MainMenu")


func _daily_dig() -> void:
	await _focus_menu("Daily")
	await _key(KEY_ENTER)
	await _wait(1.5)
	await _expect_scene("Game")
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
	await _expect_scene("MainMenu")
	await _shot("menu_with_daily_score")


## The demo end screen needs a demo build to appear by itself, so it is shown directly.
func _demo_screen() -> void:
	var screen: RunEndScreen = RunEndScreen.new()
	screen.mode = RunEndScreen.Mode.DEMO
	screen.depth = MineWorld.HEART_ROW
	screen.banked = 2140
	screen.score = 2140 + MineWorld.HEART_ROW * 5
	screen.bonus = MineHeart.BONUS
	screen.is_record = true
	get_tree().current_scene.add_child(screen)
	await _wait(0.8)
	await _shot("demo_end")
	await _key(KEY_ENTER)
	await _wait(0.3)
	await _shot("demo_end_thanks")
	screen.queue_free()
	await _wait(0.2)
