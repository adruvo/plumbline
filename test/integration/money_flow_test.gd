extends GameSceneSuite
## The real game scene: what late money buys, and the mine that is dug while the screen fades.


func test_the_mine_dug_while_the_screen_fades_is_the_one_that_opens() -> void:
	DescentStart.dig_early()
	var game: Game = _game(await _start())
	assert_int(game.sim.world.seed_value).is_equal(11)
	# The same rock, with what the first trip of a new player brings laid into it.
	var same: MineSim = MineSim.new(
		11, {}, MineWorld.generate_career(11, NatureTable.PLAIN), game.sim.cable
	)
	TripDealer.begin(same, Profile.new())
	assert_bool(game.sim.world.tiles == same.world.tiles).is_true()
	# A running descent goes on, with everything in it.
	game.sim.banked = 77
	game.store_progress()
	DescentStart.dig_early()
	var again: Game = _game(await _start())
	assert_int(again.sim.banked).is_equal(77)
	# What was dug ahead for one choice is never used for another.
	DescentStart.dig_early()
	Game.contract_next = 2
	var contract: Game = _game(await _start())
	assert_int(contract.contract).is_equal(2)
	assert_int(contract.sim.banked).is_equal(0)
	assert_int(contract.sim.world.seed_value).is_equal(ContractTable.number(2, "seed"))
	Game.daily_next = true
	DescentStart.dig_early()
	var daily: Game = _game(await _start())
	assert_bool(daily.daily).is_true()
	var today: MineSim = WeeklyRules.start_daily(Time.get_date_dict_from_system(true))
	assert_int(daily.sim.world.seed_value).is_equal(today.world.seed_value)


func test_money_buys_both_relics_and_mends_the_cable() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.sim.offer = PackedInt32Array([RelicTable.LUNG, RelicTable.BIT])
	game.profile.money = PaidHelp.BOTH_PRICE + PaidHelp.MEND_PRICE * 2 - 1
	game._choices.reopen_chest()
	await runner.simulate_frames(3)
	var popup: RelicPopup = game.overlay()
	popup.deaf = 0.0
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	await _ticks(runner, 5)
	assert_array(Array(game.sim.relics)).is_equal([RelicTable.LUNG, RelicTable.BIT])
	assert_int(game.profile.money).is_equal(PaidHelp.MEND_PRICE * 2 - 1)
	assert_object(game.overlay()).is_null()
	# The cable can be mended at the winch, as soon as there is something to mend.
	game.sim.cut_loss = 2.0
	game.open_shop()
	await runner.simulate_frames(3)
	var shop: ShopScreen = game.overlay()
	assert_bool(shop.mend_button().visible).is_true()
	shop.mend_button().pressed.emit()
	assert_float(game.sim.cut_loss).is_equal(2.0)
	game.profile.money += 1
	shop.mend_button().pressed.emit()
	assert_float(game.sim.cut_loss).is_equal(0.0)
	assert_int(game.profile.money).is_equal(0)
	assert_bool(shop.mend_button().visible).is_false()
	assert_int(_saved_profile().money).is_equal(0)


func test_the_yard_is_bought_in_the_winch_house_and_stands_when_he_steps_out() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.open_shop()
	await runner.simulate_frames(3)
	var shop: ShopScreen = game.overlay()
	assert_bool(shop.homes_button().visible).is_false()
	game.profile.deepest_layer = 2
	game.profile.money = HomeTable.price(HomeTable.FIRE) + HomeTable.price(HomeTable.PAINT)
	shop.refresh()
	assert_bool(shop.homes_button().visible).is_true()
	shop.homes_button().pressed.emit()
	await runner.simulate_frames(3)
	var page: HomeScreen = shop.find_child("HomeScreen", false, false)
	page.card(HomeTable.BALLOON).pressed.emit()
	page.card(HomeTable.GARDEN).pressed.emit()
	assert_dict(game.profile.home.built).is_empty()
	page.card(HomeTable.FIRE).pressed.emit()
	page.card(HomeTable.PAINT).pressed.emit()
	assert_int(game.profile.money).is_equal(0)
	# Once more on the paint is another color and costs nothing.
	page.card(HomeTable.PAINT).pressed.emit()
	assert_int(game.profile.home.roof).is_equal(2)
	await _key(runner, KEY_ESCAPE)
	assert_bool(is_instance_valid(page) and not page.is_queued_for_deletion()).is_false()
	assert_object(game.overlay()).is_same(shop)
	shop.close()
	await runner.simulate_frames(3)
	assert_bool(game.view.surface.homes.plan.has_home(HomeTable.FIRE)).is_true()
	assert_int(_saved_profile().home.built.size()).is_equal(2)


func test_the_lost_pack_and_every_other_item_say_something() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.sim.tally[EndlessRules.PACK] = 700
	for item: int in RoomTable.Item.size():
		game.feedback.handle(Vector4i(MineSim.Ev.ITEM, game.sim.cell.x, game.sim.cell.y, item))
		assert_bool(game.view.fx.texts().has(RoomTable.item_key(item))).is_false()
	# One at a time, and it belongs to its moment: once it is quiet the hammer is named.
	var hammer: Vector2i = game.sim.cell
	var is_named: Callable = func() -> bool:
		var item: int = RoomTable.Item.FORK
		game.feedback.handle(Vector4i(MineSim.Ev.ITEM, hammer.x, hammer.y, item))
		return game.view.fx.texts().has(tr("ITEM_FORK"))
	await _until(runner, is_named)
	assert_bool(game.view.fx.texts().has(tr("ITEM_FORK"))).is_true()
