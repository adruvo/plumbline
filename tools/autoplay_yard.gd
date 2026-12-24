extends "res://tools/autoplay_pages.gd"
## The surface at four stages of a player's wealth: the first look of the menu, the yard under
## the first step, the way home with a sale, then every hour of the day and every weather. The
## stages are the same on every run, so two versions of the game can be laid side by side.

const WEALTH: Array[String] = ["new", "early", "rich", "master"]
## The hour each weather is shown at.
const WEATHER_HOURS: PackedFloat32Array = [0.0, 3.0, 0.0, 2.0, 1.0]


func _yard(only: String) -> void:
	await _expect_scene("MainMenu")
	await _wait(1.0)
	for stage: String in WEALTH:
		if not only.is_empty() and not only.split(",").has(stage):
			continue
		await _yard_stage(stage)
	if only.is_empty() or only.split(",").has("page"):
		await _yard_page()
	if only.is_empty() or only.split(",").has("hours"):
		await _yard_hours()


## What the player owns at each stage.
static func yard_profile(stage: String) -> Profile:
	var profile: Profile = Profile.new()
	if stage == "new":
		return profile
	profile.descents = 1
	profile.levels = {"cable": 1, "drill": 1, "tank": 1, "bag": 1, "lamp": 1}
	profile.total_sold = 420
	profile.money = 60
	profile.best_depth = 24
	profile.relics_seen = PackedInt32Array([0, 4])
	if stage == "early":
		return profile
	profile.descents = 9
	profile.deepest_layer = 4
	profile.best_depth = 131
	profile.total_sold = 14000
	profile.money = 900
	profile.cables_owned = PackedInt32Array([0, 1, 2])
	profile.relics_seen = PackedInt32Array([0, 1, 2, 4, 5, 7, 9, 11, 14, 16, 19])
	profile.levels = {
		"cable": 4,
		"drill": 4,
		"tank": 4,
		"bag": 3,
		"lamp": 2,
		"winch": 3,
		"grease": 2,
		"boots": 2,
		"pitons": 2,
		"dynamite": 1,
		"scanner": 1,
		"jacket": 1
	}
	profile.tales_known = PackedInt32Array(
		[TaleTable.Tale.MOLE, TaleTable.Tale.EEL, TaleTable.Tale.STOKER, TaleTable.Tale.HERMIT]
	)
	profile.home.built = {
		HomeTable.FIRE: 9, HomeTable.PAINT: 7, HomeTable.GARDEN: 4, HomeTable.ORCHARD: 2
	}
	profile.home.roof = 1
	if stage == "rich":
		return profile
	profile.tales_known = PackedInt32Array(range(TaleTable.COUNT))
	for id: StringName in HomeTable.IDS:
		profile.home.built[id] = 12
	profile.home.roof = 2
	profile.descents = 26
	profile.deepest_layer = 5
	profile.best_depth = 214
	profile.total_sold = 90000
	profile.hearts = 4
	profile.shifts_open = 3
	profile.cables_owned = PackedInt32Array([0, 1, 2, 3, 4, 5])
	profile.relics_seen = PackedInt32Array(range(RelicTable.COUNT))
	profile.record_heart(CableTable.LINE, 3, NatureTable.PLAIN)
	profile.record_heart(CableTable.HEMP, 1, NatureTable.IRON)
	profile.record_heart(CableTable.CHAIN, 0, NatureTable.DROWNED)
	for id: StringName in UpgradeTable.IDS:
		profile.levels[String(id)] = UpgradeTable.max_level(id)
	return profile


## The menu with this profile, then the yard before a dive and after one with a sale.
func _yard_stage(stage: String) -> void:
	print("AUTOPLAY: the yard, %s" % stage)
	var profile: Profile = yard_profile(stage)
	Save.data["mine"] = profile.to_dict()
	Save.data["run"] = {}
	SceneRouter.go_to_menu()
	await _wait(1.0)
	await _expect_scene("MainMenu")
	await _wait(0.6)
	await _shot("menu_%s" % stage)
	var game: Game = await _yard_game(profile)
	if game == null:
		return
	await _wait(1.0)
	await _shot("yard_%s" % stage)
	await _hold(&"move_down", 1.4)
	await _wait(1.0)
	game.sim.cargo[0] = 3
	game.sim.cargo[1] = 2
	await _hold(&"action_primary", 0.9)
	await _shot("sale_%s" % stage)
	await _wait(3.2)
	await _shot("back_%s" % stage)
	await _leave_to_menu()


## A shaft that is open for some metres, the miner at the winch.
func _yard_game(profile: Profile) -> Game:
	var levels: Dictionary = profile.levels.duplicate()
	var sim: MineSim = MineSim.new(4, levels, null, CableTable.LINE)
	for y: int in 6:
		sim.world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
	sim.max_depth = profile.best_depth
	sim.deepest_layer = profile.deepest_layer
	return await _continue_with(sim, profile)


## The list of the winch house, a purchase on it and what then pushes up in the yard.
func _yard_page() -> void:
	var profile: Profile = yard_profile("rich")
	profile.home.built.erase(HomeTable.ORCHARD)
	profile.money = 5200
	var game: Game = await _yard_game(profile)
	if game == null:
		return
	await _wait(0.6)
	await _key(KEY_E)
	await _wait(0.8)
	var shop: ShopScreen = game.overlay() as ShopScreen
	if shop == null:
		_fail("shop is not open")
		return
	await _shot("shop_with_the_yard")
	shop.homes_button().grab_focus()
	await _key(KEY_ENTER)
	await _wait(0.6)
	await _shot("page")
	for id: StringName in [HomeTable.ORCHARD, HomeTable.MILL]:
		var page: HomeScreen = shop.find_child("HomeScreen", false, false)
		page.card(id).grab_focus()
		await _key(KEY_ENTER)
		await _wait(0.4)
	await _shot("page_bought")
	Settings.set_language("sk")
	(shop.find_child("HomeScreen", false, false) as HomeScreen).refresh()
	await _wait(0.3)
	await _shot("page_slovak")
	Settings.set_language("en")
	await _key(KEY_ESCAPE)
	await _wait(0.3)
	await _key(KEY_ESCAPE)
	for step: int in 3:
		await _wait(0.2)
		await _shot("grows_%d" % step)
	await _wait(1.0)
	await _shot("grown")
	await _leave_to_menu()
	await _tester_rows()


## The end of the settings, where the play log is switched on.
func _tester_rows() -> void:
	for language: String in ["en", "sk"]:
		Settings.set_language(language)
		await _focus_menu("Settings")
		await _key(KEY_ENTER)
		await _wait(0.6)
		var page: Node = get_tree().current_scene.find_child("SettingsScreen", true, false)
		var last: Control = null
		for button: Control in page.find_child("*Rows*", true, false).find_children(
			"*", "BaseButton", true, false
		):
			last = button if button.is_visible_in_tree() else last
		last.grab_focus()
		await _wait(0.4)
		await _shot("testers_%s" % language)
		await _key(KEY_ESCAPE)
		await _wait(0.5)
	Settings.set_language("en")


## The richest yard at every hour, then in every weather. A version of the game without them
## shows the same evening each time.
func _yard_hours() -> void:
	var game: Game = await _yard_game(yard_profile("master"))
	if game == null:
		return
	await _wait(4.0)
	var surface: Object = game.view.surface
	for hour: int in 5:
		if surface.has_method("set_hour"):
			surface.call("set_hour", float(hour))
		await _wait(1.2)
		await _shot("hour_%d" % hour)
	for weather: int in range(1, 5):
		if surface.has_method("set_weather"):
			surface.call("set_hour", WEATHER_HOURS[weather])
			surface.call("set_weather", weather)
		await _wait(2.4)
		await _shot("weather_%d" % weather)
	# A walk past everything there is.
	await _hold(&"move_left", 1.6)
	await _wait(0.8)
	await _shot("walk_left")
	await _hold(&"move_right", 3.2)
	await _wait(0.8)
	await _shot("walk_right")
	await _leave_to_menu()
