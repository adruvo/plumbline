extends "res://tools/autoplay_scenes.gd"
## The deep end of the visual playtest: the Living Rock on every cable, the heart on the
## cable, the ending and the endless mine under it.

const DEEP_LEVELS: Dictionary = {
	"cable": 6,
	"drill": 5,
	"tank": 5,
	"bag": 4,
	"winch": 5,
	"grease": 4,
	"lamp": 4,
	"jacket": 2,
	"sheath": 1,
	"pitons": 2
}


func _deep_profile(cable: int) -> Profile:
	var profile: Profile = _veteran(cable)
	profile.best_depth = MineWorld.LAYER5_ROW + 3
	profile.deepest_layer = 5
	return profile


func _deep_levels() -> Dictionary:
	var levels: Dictionary = {}
	for id: String in DEEP_LEVELS:
		var wanted: int = DEEP_LEVELS[id]
		levels[id] = mini(wanted, UpgradeTable.max_level(StringName(id)))
	return levels


## Layer 5 from its winch, played by the bot.
func _living(cable: int) -> void:
	var sim: MineSim = MineSim.new(80 + cable, _deep_levels(), null, cable)
	sim.begin_at_station(3)
	var game: Game = await _continue_with(sim, _deep_profile(cable))
	if game == null:
		return
	var label: String = CableTable.IDS[cable]
	await _shot("living_station_%s" % label)
	var shots: Dictionary[String, bool] = {}
	var look: Callable = func() -> void: _living_shots(game, shots, label)
	await _bot_play(func() -> bool: return game.sim.depth() > MineWorld.LIVING_ROW + 8, 40.0, look)
	Engine.time_scale = FAST
	await _bot_play(
		func() -> bool: return game.sim.dives >= 3 or game.sim.state != MineSim.State.PLAYING,
		70.0,
		look
	)
	Engine.time_scale = 1.0
	if game.sim.state == MineSim.State.PLAYING:
		await _leave_to_menu()
		return
	await _wait(2.6)
	if game.sim.state == MineSim.State.WON:
		await _key(KEY_ENTER)
		await _wait(0.6)
	_expect_node("RunEndScreen")
	await _shot("living_end_%s" % label)
	await _end_to_menu()


## The last button of every end screen leads to the menu.
func _end_to_menu() -> void:
	for step: int in 3:
		await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(1.5)
	await _expect_scene("MainMenu")


func _living_shots(game: Game, shots: Dictionary[String, bool], label: String) -> void:
	var sim: MineSim = game.sim
	var wanted: String = ""
	if sim.depth() >= MineWorld.LIVING_ROW + 3:
		wanted = "living_banner_"
	if sim.depth() >= MineWorld.LIVING_ROW + 16:
		wanted = "living_deep_"
	if sim.depth() >= MineWorld.HEART_ROW - 2:
		wanted = "living_chamber_"
	if sim.carries_heart:
		wanted = "living_haul_"
	if sim.carries_heart and sim.tension > 0.6:
		wanted = "living_strain_"
	if sim.cable_cut:
		wanted = "living_cut_"
	for event: Vector4i in sim.events:
		var near: bool = sim.cell.distance_squared_to(Vector2i(event.y, event.z)) < 40
		match event.x:
			MineSim.Ev.HEAL:
				if near:
					wanted = "living_heal_"
			MineSim.Ev.GLAND_WARN:
				wanted = "living_gland_"
			MineSim.Ev.GLAND_BURST:
				wanted = "living_burst_"
			MineSim.Ev.VALVE_SHUT:
				if near:
					wanted = "living_valve_"
			MineSim.Ev.ROOM:
				wanted = "living_room_%d_" % event.w
	if not wanted.is_empty():
		_want(wanted + label, shots)


## The heart in its chamber, on the cable, the ending, and on into the endless mine.
func _finale() -> void:
	TouchControls.force_visible = Mobile.is_phone()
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
	await _hold(&"move_down", 1.2)
	_check(game.sim.carries_heart, "the heart hangs on the cable")
	await _shot("heart_taken")
	await _bot_play(func() -> bool: return game.sim.tension > 0.55, 30.0)
	await _shot("heart_strain")
	Engine.time_scale = FAST
	await _bot_play(func() -> bool: return game.sim.state != MineSim.State.PLAYING, 90.0)
	Engine.time_scale = 1.0
	_release_all()
	_check(game.sim.state == MineSim.State.WON, "the heart is brought up")
	await _wait(2.6)
	for stage: int in HeartEnding.STAGES:
		_expect_node("HeartEnding")
		var buttons: Control = _game().find_child("TouchControls", true, false)
		_check(not buttons.visible, "no buttons over the ending")
		await _shot("ending_%d" % (stage + 1))
		var is_last: bool = stage == HeartEnding.STAGES - 1
		await _wait(HeartEnding.BLOOM_SECONDS + 3.0 if is_last else HeartEnding.STAGE_SECONDS)
	_expect_node("RunEndScreen")
	await _shot("end_win")
	await _key(KEY_ENTER)
	await _wait(2.0)
	await _endless()


## Continues after "go on down": two rounds, then the list.
func _endless() -> void:
	await _expect_scene("Game")
	var game: Game = _game()
	if game == null:
		return
	_check(EndlessRules.runs(game.sim), "the mine under the heart is open")
	await _shot("endless_start")
	Engine.time_scale = FAST
	await _bot_play(func() -> bool: return game.sim.dives >= 1, 40.0)
	Engine.time_scale = 1.0
	_release_all()
	# A stop in the Living Hall, where the game starts to dig the next round.
	game.sim.cell = Vector2i(MineWorld.SHAFT_X, MineWorld.LAYER5_ROW)
	game.sim.prev_cell = game.sim.cell
	await get_tree().create_timer(0.5).timeout
	game.sim.cell = Vector2i(MineWorld.SHAFT_X, MineWorld.HEART_ROW + 1)
	game.sim.prev_cell = game.sim.cell
	game.sim.move_left = 0
	game.profile.pack = Vector2i(game.sim.depth_offset + MineWorld.HEIGHT + 12, 1240)
	await _wait(0.8)
	_check(game.sim.round_number == 1, "the second round begins")
	await _shot("endless_round_2")
	game.profile.money = 5000
	game.open_shop()
	await _wait(0.6)
	await _shot("endless_shop")
	var shop: ShopScreen = game.overlay() as ShopScreen
	_check(shop != null and shop.relic_button().visible, "the keeper sells a relic")
	if shop != null:
		shop.relic_button().pressed.emit()
	await _wait(1.2)
	await _shot("endless_relic")
	var popup: RelicPopup = game.overlay() as RelicPopup
	_check(popup != null, "two relics lie on the table")
	if popup != null:
		popup.pick(0)
	await _wait(0.6)
	Engine.time_scale = FAST
	await _bot_play(
		func() -> bool: return game.sim.cell.y > MineWorld.KILN_ROW + 10 or game.sim.dives > 3, 40.0
	)
	Engine.time_scale = 1.0
	_release_all()
	await _shot("endless_deep")
	game.sim.cell.y += 0 if not game.sim.at_base() else 6
	game.sim.air = 1.0
	await _wait(3.0)
	_expect_node("RunEndScreen")
	await _shot("end_endless")
	await _end_to_menu()
