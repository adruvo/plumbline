extends GameSceneSuite
## Runs the real game scene with simulated input: digging, the shop, pause, relics, the
## end screens, the daily dig and continuing from the save.


func test_a_new_game_shows_the_start_tip_and_the_hud() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	assert_bool(game.sim.at_surface()).is_true()
	assert_str(game.hud.tip_text()).is_equal("Hold S to dig down.")
	# It counts as told once he had the time to read it.
	assert_bool(game.profile.hints_seen.has("TIP_START")).is_false()
	await _ticks(runner, 200)
	assert_bool(game.profile.hints_seen.has("TIP_START")).is_true()
	assert_object(runner.find_child("PauseButton")).is_not_null()
	assert_bool(game.daily).is_false()
	assert_int(game.sim.world.seed_value).is_equal(11)


func test_pushing_down_digs_and_the_cable_follows() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	await _walk_to(runner, &"move_down", Vector2i(X, 3))
	assert_int(game.sim.depth()).is_equal(4)
	assert_float(game.sim.cable_used()).is_equal_approx(4.0, 0.01)
	assert_bool(game.sim.world.is_solid(X, 2)).is_false()
	assert_int(game.view.fx.alive_count()).is_greater(0)


func test_reel_button_pulls_the_miner_back_to_the_surface() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	_open_shaft(game, 6)
	await _walk_to(runner, &"move_down", Vector2i(X, 4))
	await _walk_to(runner, &"action_primary", Vector2i(X, -1))
	assert_bool(game.sim.at_surface()).is_true()
	assert_int(game.sim.dives).is_equal(1)


func test_selling_ore_pays_the_profile_and_saves() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	_open_shaft(game, 2)
	game.sim.world.set_tile(X, 2, Tiles.COPPER)
	await _walk_to(runner, &"move_down", Vector2i(X, 2))
	assert_int(game.sim.cargo_count()).is_equal(1)
	assert_int(game.feedback.ore_dug).is_equal(1)
	await _walk_to(runner, &"move_up", Vector2i(X, -1))
	assert_int(game.profile.money).is_equal(Tiles.ORE_VALUE[0])
	assert_int(_saved_profile().money).is_equal(Tiles.ORE_VALUE[0])
	Save.finish_writing()
	assert_bool(FileAccess.file_exists(_dir.path_join("save.json"))).is_true()
	assert_bool(Platform.backend.is_achievement_unlocked(AchievementTable.FIRST_SALE)).is_true()


func test_leaving_the_app_opens_a_visible_pause_menu_and_back_closes_it() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	DevTools.force_automated = false
	# The way the engine sends it: to the whole tree, which is locked meanwhile.
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	await runner.simulate_frames(4)
	DevTools.force_automated = true
	assert_bool(game.is_pause_open()).is_true()
	assert_object(runner.find_child("PauseMenu", true, false)).is_not_null()
	Mobile.press_back()
	await runner.simulate_frames(3)
	assert_bool(game.is_pause_open()).is_false()
	assert_bool(get_tree().paused).is_false()


func test_pause_stops_the_sim_and_escape_resumes() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	await _key(runner, KEY_ESCAPE)
	var menu: PauseMenu = runner.find_child("PauseMenu")
	assert_object(menu).is_not_null()
	assert_bool(get_tree().paused).is_true()
	assert_bool(game.is_pause_open()).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(menu.resume_button())
	# Beside the buttons: the mine being dug and the controls of the device in hand.
	assert_int(menu.cable).is_equal(game.sim.cable)
	assert_object(menu.controls()).is_not_null()
	assert_bool(menu.controls().visible).is_equal(InputHints.device != InputGlyphs.Device.TOUCH)
	var ticks: int = game.sim.ticks
	await runner.simulate_frames(10)
	assert_int(game.sim.ticks).is_equal(ticks)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_bool(get_tree().paused).is_false()
	assert_object(runner.find_child("PauseMenu", true, false)).is_null()
	await _ticks(runner, 5)
	assert_int(game.sim.ticks).is_greater(ticks)


func test_shop_opens_at_the_surface_buys_and_closes() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.profile.money = 44
	await _key(runner, KEY_E)
	var shop: ShopScreen = runner.find_child("ShopScreen")
	assert_object(shop).is_not_null()
	assert_object(game.overlay()).is_same(shop)
	# Focus starts on what the goal panel names: the best the purse pays, the air tank.
	assert_object(get_viewport().gui_get_focus_owner()).is_same(shop.card(UpgradeTable.TANK))
	var ticks: int = game.sim.ticks
	await _key(runner, KEY_ENTER)
	assert_int(game.profile.level(UpgradeTable.TANK)).is_equal(1)
	assert_int(game.profile.money).is_equal(44 - UpgradeTable.cost(UpgradeTable.TANK, 0))
	assert_int(game.sim.gear.air_ticks).is_equal(70 * Loadout.TICKS_PER_SECOND)
	assert_int(_saved_profile().level(UpgradeTable.TANK)).is_equal(1)
	# The next level costs more than what is left: nothing happens.
	await _key(runner, KEY_ENTER)
	assert_int(game.profile.level(UpgradeTable.TANK)).is_equal(1)
	assert_int(game.sim.ticks).is_equal(ticks)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(game.overlay()).is_null()
	assert_object(runner.find_child("ShopScreen", true, false)).is_null()


func test_shop_does_not_open_below_ground_and_asks_before_a_new_mine() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	_open_shaft(game, 3)
	await _walk_to(runner, &"move_down", Vector2i(X, 1))
	await _key(runner, KEY_E)
	assert_object(game.overlay()).is_null()
	await _walk_to(runner, &"move_up", Vector2i(X, -1))
	game.sim.empty_dives = 2
	game.open_shop()
	await runner.simulate_frames(3)
	var shop: ShopScreen = game.overlay()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(shop.new_mine_button())
	await _key(runner, KEY_ENTER)
	var dialog: ConfirmDialog = runner.find_child("ConfirmDialog")
	assert_object(dialog).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(dialog.cancel_button())
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(shop.new_mine_button())
	assert_int(game.profile.descents).is_equal(0)


func test_a_relic_stops_the_game_until_the_popup_is_closed() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	_open_shaft(game, 2)
	game.sim.world.set_tile(X, 2, Tiles.RELIC)
	Input.action_press(&"move_down")
	for step: int in 200:
		if game.overlay() != null:
			break
		await _ticks(runner, 3)
	Input.action_release(&"move_down")
	await runner.simulate_frames(3)
	var popup: RelicPopup = game.overlay()
	assert_object(popup).is_not_null()
	assert_int(game.sim.relics.size()).is_equal(0)
	assert_int(popup.relics.size()).is_equal(2)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(popup.continue_button())
	var ticks: int = game.sim.ticks
	await runner.simulate_frames(5)
	assert_int(game.sim.ticks).is_equal(ticks)
	# Back does not choose by accident, the second card is one step to the right.
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(game.overlay()).is_same(popup)
	popup.deaf = 0.0
	var wanted: int = popup.relics[1]
	await _key(runner, KEY_RIGHT)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(game.overlay()).is_null()
	await _ticks(runner, 5)
	assert_array(Array(game.sim.relics)).is_equal([wanted])
	assert_array(Array(game.profile.relics_seen)).contains([wanted])
	assert_object(game.overlay()).is_null()


func test_who_knows_the_vault_picks_a_chart_and_gets_its_order() -> void:
	var known: Profile = Profile.new()
	known.descents = 3
	known.deepest_layer = 4
	Save.data["mine"] = known.to_dict()
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	var screen: ChartScreen = game.overlay()
	assert_object(screen).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(screen.card(0))
	var picked: Chart = screen.charts[1]
	await _key(runner, KEY_RIGHT)
	await _key(runner, KEY_ENTER)
	# The charts stay under the next page until it covers them: no glimpse of the yard.
	assert_bool(screen.visible and not screen.is_queued_for_deletion()).is_true()
	await runner.simulate_frames(3)
	assert_object(game.overlay()).is_instanceof(CableScreen)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(6)
	assert_object(game.overlay()).is_null()
	assert_int(game.sim.order).is_equal(picked.order)
	assert_int(game.sim.world.nature).is_equal(picked.nature)
	assert_int(game.sim.world.seed_value).is_equal(picked.world_seed)
	var order: String = tr(OrderTable.name_key(picked.order)).to_lower()
	await _until(runner, func() -> bool: return game.hud.banner_text().to_lower().contains(order))
	assert_str(game.hud.banner_text().to_lower()).contains(order)
	# Filling it pays and opens a relic.
	game.sim.count(OrderTable.counter(picked.order, "need"), 999)
	await _ticks(runner, OrderRules.STEP + 2)
	assert_int(game.profile.orders_done).is_equal(1)
	assert_int(game.profile.money).is_equal(OrderTable.pay(0, picked.nature))
	assert_array(Array(game.sim.relics_open)).is_equal([picked.relic])


func test_a_chest_left_open_is_open_again_after_the_save() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.sim.offer = PackedInt32Array([RelicTable.LUNG, RelicTable.BIT])
	game.store_progress()
	var again: GdUnitSceneRunner = await _start()
	var popup: RelicPopup = _game(again).overlay()
	assert_array(Array(popup.relics)).is_equal([RelicTable.LUNG, RelicTable.BIT])


func test_running_out_of_air_ends_the_descent_with_the_blackout_screen() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	_open_shaft(game, 4)
	await _walk_to(runner, &"move_down", Vector2i(X, 2))
	game.store_progress()
	assert_dict(Save.data["run"]).is_not_empty()
	game.sim.air = 3.0
	await _ticks(runner, 10)
	await runner.simulate_frames(5)
	assert_int(game.sim.state).is_equal(MineSim.State.LOST)
	assert_bool(game.has_ended()).is_true()
	var screen: RunEndScreen = runner.find_child("RunEndScreen")
	assert_object(screen).is_not_null()
	assert_int(screen.mode).is_equal(RunEndScreen.Mode.LOSS)
	assert_str(screen.title_key()).is_equal("END_LOSS_TITLE")
	assert_bool(screen.is_record).is_true()
	assert_int(screen.depth).is_equal(3)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(screen.again_button())
	assert_int(game.profile.descents).is_equal(1)
	assert_int(game.profile.best_depth).is_equal(3)
	assert_dict(Save.data["run"]).is_empty()
	assert_int(SaveProfile.runs(Save.data)).is_equal(1)
	# Nothing can be opened behind the end screen.
	game.open_pause()
	game.open_shop()
	assert_bool(game.is_pause_open()).is_false()
	assert_object(game.overlay()).is_same(screen)


## Drops the miner down an open shaft to just above a row, then plays the last steps.
func _fall_to(runner: GdUnitSceneRunner, row: int) -> void:
	var game: Game = _game(runner)
	_open_shaft(game, row)
	game.sim.gear.cable_length = 300.0
	game.sim.gear.air_ticks = 100000
	game.sim.air = 100000.0
	while game.sim.cell.y < row - 3:
		game.sim.step(Vector2i.DOWN, false, false, false)
	Input.action_press(&"move_down")
	for step: int in 200:
		var landed: bool = game.sim.cell.y >= row and game.sim.move_left == 0
		if game.sim.state != MineSim.State.PLAYING or landed:
			break
		await _ticks(runner, 3)
	Input.action_release(&"move_down")
	await runner.simulate_frames(5)


func test_the_ember_hall_is_a_second_surface_with_a_shop() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	await _fall_to(runner, MineWorld.LAYER3_ROW)
	assert_int(game.sim.state).is_equal(MineSim.State.PLAYING)
	assert_int(game.sim.stations).is_greater(0)
	# And what lay in his way.
	var picked: int = game.sim.tally.get("sold", 0)
	assert_int(game.profile.money).is_equal(MineSim.WIN_BONUS + picked)
	assert_int(game.profile.deepest_layer).is_equal(3)
	await _until(runner, func() -> bool: return game.hud.banner_text() == "Ember Hall")
	assert_str(game.hud.banner_text()).is_equal("Ember Hall")
	# The hoist that stands there is told after the name of the hall, not over it.
	assert_int(game.sim.gear.rig).is_equal(RigTable.HOIST)
	await _until(runner, func() -> bool: return game.hud.banner_text() == tr("RIG_HOIST"))
	(
		assert_str(game.hud.banner_text())
		. override_failure_message("still to be said: %s" % ", ".join(game.voice.waiting()))
		. is_equal(tr("RIG_HOIST"))
	)
	assert_bool(Platform.backend.is_achievement_unlocked(AchievementTable.EMBER_HALL)).is_true()
	assert_bool(Platform.backend.is_achievement_unlocked(AchievementTable.LAYER_2)).is_true()
	await _key(runner, KEY_E)
	assert_object(game.overlay()).is_instanceof(ShopScreen)


func test_the_heart_ends_the_descent_with_a_win_and_opens_a_shift() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.sim.begin_at_station(3)
	game.profile.reach_layer(5)
	MineHeart.take(game.sim)
	game.sim.cell.y += 3
	game.sim.prev_cell = game.sim.cell
	for y: int in 4:
		game.sim.world.set_tile(X, MineWorld.HEART_STATION.y + y, Tiles.EMPTY)
	MineCable.restring(game.sim, MineWorld.HEART_STATION)
	Input.action_press(&"action_primary")
	for frame: int in 600:
		await runner.simulate_frames(1)
		if game.has_ended():
			break
	Input.action_release(&"action_primary")
	await runner.simulate_frames(5)
	assert_int(game.sim.state).is_equal(MineSim.State.WON)
	var screen: RunEndScreen = runner.find_child("RunEndScreen")
	assert_int(screen.mode).is_equal(RunEndScreen.Mode.WIN)
	assert_int(screen.bonus).is_equal(MineHeart.BONUS)
	assert_int(screen.opened_shift).is_equal(1)
	assert_int(game.profile.shifts_open).is_equal(1)
	assert_int(game.profile.wins).is_equal(1)
	assert_int(game.profile.hearts).is_equal(1)
	assert_int(game.profile.money).is_equal(MineHeart.BONUS)


## Under the heart: the round changes at the bottom, a blackout puts the depth on the list.
func test_an_endless_mine_goes_on_until_the_air_is_gone() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.profile.hearts = 1
	game.sim = EndlessRules.start(5, {}, CableTable.LINE)
	game._bind_sim()
	game.sim.cell = Vector2i(X, MineWorld.HEART_ROW + 1)
	game.sim.prev_cell = game.sim.cell
	for frame: int in 30:
		await runner.simulate_frames(1)
		if game.sim.round_number == 1:
			break
	assert_int(game.sim.round_number).is_equal(1)
	game.store_progress()
	var run: Dictionary = Save.data["run"]
	var again: MineSim = MineSnapshot.restore(run)
	assert_bool(EndlessRules.runs(again)).is_true()
	assert_int(again.depth_offset).is_equal(game.sim.depth_offset)
	var deepest: int = game.sim.max_depth
	# A list of its own: the one of this device may be full of attempts just as deep.
	var lists: NullBackend = Platform.local_boards
	Platform.local_boards = NullBackend.new("")
	game.ending.finish(RunEndScreen.Mode.LOSS)
	await runner.simulate_frames(5)
	var screen: RunEndScreen = runner.find_child("RunEndScreen")
	assert_int(screen.mode).is_equal(RunEndScreen.Mode.ENDLESS)
	assert_int(screen.round_number).is_equal(2)
	assert_str(screen.board_name).is_equal(EndlessRules.BOARD)
	assert_int(game.profile.best_endless).is_equal(deepest)
	assert_int(screen.board_rows()).is_greater(0)
	# Kept by key, shown in the language of today.
	var list: NullBackend = Platform.local_boards
	Platform.local_boards = lists
	var kept: Array[LeaderboardEntry] = list._entries(EndlessRules.BOARD, 0, 1000)
	var own: Array[LeaderboardEntry] = kept.filter(
		func(entry: LeaderboardEntry) -> bool: return entry.player_id == screen.own_row
	)
	assert_str(own[0].player_name).contains("CABLE_LINE")
	assert_str(RunEndScreen.row_text("2026-12-23 14:31   CABLE_LINE")).is_equal(
		"2026-12-23 14:31   %s" % tr("CABLE_LINE")
	)
	assert_str(RunEndScreen.row_text("Anna")).is_equal("Anna")


## The weekly dig is nobody's career: lent kit, own list, no money.
func test_the_weekly_dig_keeps_a_list_of_every_try() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	var week: int = game.week
	game.weekly = true
	game.daily = true
	game.sim = WeeklyRules.start(week)
	game.sim.banked = 4200
	var screen: RunEndScreen = RunEndScreen.new()
	game.ending.finish_weekly(screen)
	assert_str(screen.board_name).is_equal(WeeklyRules.board(week))
	assert_str(screen.own_row).is_not_empty()
	var weeks: Dictionary = Save.data["weekly"]
	assert_int(int(str(weeks[str(week)]))).is_greater_equal(4200)
	assert_int(game.profile.money).is_equal(0)
	screen.free()


func test_the_second_mine_starts_with_the_choice_of_cable() -> void:
	var known: Profile = Profile.new()
	known.descents = 1
	known.money = CableTable.PRICE[CableTable.SPRING] + 10
	Save.data["mine"] = known.to_dict()
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	var screen: CableScreen = runner.find_child("CableScreen")
	assert_object(screen).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(screen.card(CableTable.LINE))
	# Too expensive: the screen stays.
	screen.pick(CableTable.CHAIN)
	assert_object(game.overlay()).is_same(screen)
	await _key(runner, KEY_RIGHT)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(game.overlay()).is_null()
	assert_int(game.sim.cable).is_equal(CableTable.SPRING)
	assert_int(game.profile.money).is_equal(10)
	assert_int(game.sim.world.seed_value).is_equal(11)
	assert_float(game.sim.gear.cable_length).is_equal_approx(17.0, 0.01)
	assert_object(game.view.sim).is_same(game.sim)
	assert_int(_saved_profile().cable).is_equal(CableTable.SPRING)


func test_a_contract_runs_on_its_own_kit_and_pays_once() -> void:
	Game.contract_next = ContractTable.find("copper")
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	assert_int(Game.contract_next).is_equal(-1)
	assert_int(game.sim.world.seed_value).is_equal(ContractTable.number(0, "seed"))
	await _key(runner, KEY_E)
	assert_object(game.overlay()).is_null()
	game.store_progress()
	assert_str(str(Save.data["trial"]["contract"])).is_equal("copper")
	assert_dict(Save.data["run"]).is_empty()
	game.sim.tally["ore_0"] = 18
	await _ticks(runner, 5)
	await runner.simulate_frames(5)
	var screen: RunEndScreen = runner.find_child("RunEndScreen")
	assert_int(screen.mode).is_equal(RunEndScreen.Mode.CONTRACT_DONE)
	assert_int(screen.bonus).is_equal(120)
	assert_int(game.profile.money).is_equal(120)
	assert_bool(_saved_profile().is_contract_done(0)).is_true()
	assert_dict(Save.data["trial"]).is_empty()
	assert_int(game.profile.descents).is_equal(0)


func test_a_blackout_loses_the_contract_and_nothing_else() -> void:
	Game.contract_next = ContractTable.find("copper")
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	_open_shaft(game, 4)
	await _walk_to(runner, &"move_down", Vector2i(X, 2))
	game.sim.air = 3.0
	await _ticks(runner, 10)
	await runner.simulate_frames(5)
	var screen: RunEndScreen = runner.find_child("RunEndScreen")
	assert_int(screen.mode).is_equal(RunEndScreen.Mode.CONTRACT_FAILED)
	assert_int(game.profile.descents).is_equal(0)
	assert_int(game.profile.money).is_equal(0)


func test_a_saved_descent_continues_where_it_stopped() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	await _until(runner, func() -> bool: return game.profile.hints_seen.has("TIP_START"))
	assert_array(game.profile.hints_seen).contains(["TIP_START"])
	await _walk_to(runner, &"move_down", Vector2i(X, 2))
	game.profile.money = 55
	game.store_progress()
	var cell: Vector2i = game.sim.cell
	var run: Dictionary = Save.data["run"]
	var ticks: int = run["ticks"]
	var second: GdUnitSceneRunner = await _start()
	var again: Game = _game(second)
	assert_object(again).is_not_same(game)
	assert_object(again.sim.cell).is_equal(cell)
	assert_int(again.sim.ticks).is_between(ticks, ticks + 30)
	assert_bool(again.sim.world.is_solid(X, 1)).is_false()
	assert_int(again.profile.money).is_equal(55)
	assert_float(again.sim.cable_used()).is_equal_approx(3.0, 0.01)
	# The start tip was already seen.
	assert_str(again.hud.tip_text()).is_empty()


func test_daily_dig_uses_the_daily_kit_and_ends_on_the_board() -> void:
	Game.daily_next = true
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	assert_bool(game.daily).is_true()
	assert_bool(Game.daily_next).is_false()
	assert_float(game.sim.gear.cable_length).is_equal(
		UpgradeTable.value(UpgradeTable.CABLE, UpgradeTable.DAILY_LEVELS[UpgradeTable.CABLE])
	)
	# No shop in the daily dig, and nothing to finish before the first dive.
	await _key(runner, KEY_E)
	assert_object(game.overlay()).is_null()
	_open_shaft(game, 2)
	game.sim.world.set_tile(X, 2, Tiles.GOLD)
	await _walk_to(runner, &"move_down", Vector2i(X, 2))
	await _walk_to(runner, &"move_up", Vector2i(X, -1))
	assert_int(game.sim.banked).is_equal(Tiles.ORE_VALUE[2])
	assert_int(game.profile.money).is_equal(0)
	await _key(runner, KEY_E)
	await runner.simulate_frames(5)
	var screen: RunEndScreen = runner.find_child("RunEndScreen")
	assert_int(screen.mode).is_equal(RunEndScreen.Mode.DAILY)
	assert_int(screen.score).is_equal(game.sim.score())
	assert_int(screen.board_rows()).is_equal(1)
	var days: Dictionary = Save.data["daily"]
	assert_int(int(str(days[Time.get_date_string_from_system(true)]))).is_equal(game.sim.score())
	assert_dict(Save.data["run"]).is_empty()
	assert_int(game.profile.descents).is_equal(0)


func test_demo_end_screen_thanks_instead_of_calling_a_store() -> void:
	var screen: RunEndScreen = auto_free(RunEndScreen.new())
	screen.mode = RunEndScreen.Mode.DEMO
	add_child(screen)
	await get_tree().process_frame
	assert_str(screen.title_key()).is_equal("DEMO_TITLE")
	assert_str(screen.again_button().text).is_equal("DEMO_WISHLIST")
	var thanks: Array[Node] = screen.find_children("*", "Label", true, false).filter(
		func(node: Node) -> bool: return (node as Label).text == "DEMO_THANKS"
	)
	assert_int(thanks.size()).is_equal(1)
	assert_bool((thanks[0] as Label).visible).is_false()
	# On the test app id there is no store page: a toast, never Spacewar's page.
	screen.again_button().pressed.emit()
	assert_bool((thanks[0] as Label).visible).is_false()
	assert_bool(SceneRouter.toasts_pending().has("DEMO_STORE_LATER")).is_true()
	assert_int(screen.board_rows()).is_equal(0)


func test_the_last_screen_shows_this_attempt_under_tied_older_ones() -> void:
	var boards: NullBackend = NullBackend.new("")
	for index: int in 6:
		boards.add_local_score(EndlessRules.BOARD, "try_%d" % index, "Older", 395)
	boards.add_local_score(EndlessRules.BOARD, "now", "This one", 395)
	var screen: RunEndScreen = auto_free(RunEndScreen.new())
	screen.mode = RunEndScreen.Mode.ENDLESS
	screen.board_name = EndlessRules.BOARD
	screen.board_source = boards
	screen.own_row = "now"
	add_child(screen)
	await get_tree().process_frame
	# The top three and this attempt, which is seventh.
	assert_int(screen.board_rows()).is_equal(RunEndScreen.SHOWN_ROWS + 1)


func test_touch_buttons_hold_the_same_actions_as_keys() -> void:
	TouchControls.force_visible = true
	var runner: GdUnitSceneRunner = await _start()
	var touch: TouchControls = runner.find_child("TouchControls")
	assert_bool(touch.visible).is_true()
	var wheel: Vector2 = touch.button(&"move_down").center()
	touch._input(_finger(0, wheel + Vector2(0.0, 120.0), true))
	assert_bool(Input.is_action_pressed(&"move_down")).is_true()
	await _ticks(runner, 40)
	assert_bool(_game(runner).sim.world.is_solid(X, 0)).is_false()
	# A second finger reels while the first one goes on steering.
	touch._input(_finger(1, touch.button(&"action_primary").center(), true))
	assert_bool(Input.is_action_pressed(&"action_primary")).is_true()
	assert_bool(Input.is_action_pressed(&"move_down")).is_true()
	var slide: InputEventScreenDrag = InputEventScreenDrag.new()
	slide.index = 0
	slide.position = wheel + Vector2(-260.0, 20.0)
	touch._input(slide)
	assert_bool(Input.is_action_pressed(&"move_down")).is_false()
	assert_bool(Input.is_action_pressed(&"move_left")).is_true()
	touch._input(_finger(1, Vector2.ZERO, false))
	touch._input(_finger(0, Vector2.ZERO, false))
	for action: StringName in [&"move_left", &"move_down", &"action_primary"]:
		assert_bool(Input.is_action_pressed(action)).is_false()


func test_a_screen_over_the_game_takes_the_fingers_off_the_controls() -> void:
	TouchControls.force_visible = true
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	var touch: TouchControls = runner.find_child("TouchControls")
	# The big keys are painted one a frame after the HUD, behind the black screen.
	await runner.simulate_frames(2)
	assert_bool(touch.button(&"action_primary").visible).is_true()
	assert_bool(touch.button(&"action_secondary").visible).is_false()
	touch._input(_finger(0, touch.button(&"action_primary").center(), true))
	assert_bool(Input.is_action_pressed(&"action_primary")).is_true()
	game.sim.offer = PackedInt32Array([RelicTable.LUNG, RelicTable.BIT])
	game._choices.on_offer()
	assert_bool(Input.is_action_pressed(&"action_primary")).is_false()
	touch._input(_finger(0, touch.button(&"action_primary").center(), true))
	assert_bool(Input.is_action_pressed(&"action_primary")).is_false()


func test_a_thumb_that_wobbles_keeps_its_way() -> void:
	assert_vector(TouchControls.way_of(Vector2(0.05, 0.1), Vector2i.DOWN)).is_equal(Vector2i.ZERO)
	assert_vector(TouchControls.way_of(Vector2(0.5, 0.55), Vector2i.ZERO)).is_equal(Vector2i.DOWN)
	assert_vector(TouchControls.way_of(Vector2(0.5, 0.55), Vector2i.RIGHT)).is_equal(Vector2i.RIGHT)
	assert_vector(TouchControls.way_of(Vector2(-0.2, -0.8), Vector2i.LEFT)).is_equal(Vector2i.UP)


func _finger(index: int, at: Vector2, pressed: bool) -> InputEventScreenTouch:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.index = index
	touch.position = at
	touch.pressed = pressed
	return touch
