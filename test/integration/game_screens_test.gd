extends GameSceneSuite
## What the HUD, the shop and the pause menu of the real game scene offer, and when.


func test_hud_shows_gauges_goal_and_prompt() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	await runner.simulate_frames(3)
	assert_array(_hud_labels(game)).contains(["0 m", "50 s", "20 m", "0 / 6"])
	# Nothing to save for and nothing to sell yet: no goal, no way into the shop.
	assert_array(_hud_labels(game)).not_contains(["0 / 40", "Next: Air tank"])
	var hints: Array[Node] = game.hud.find_children("*", "HintBar", true, false)
	var glyphs: PackedStringArray = PackedStringArray()
	for bar: Node in hints:
		glyphs.append_array((bar as HintBar).shown_glyphs())
	assert_array(Array(glyphs)).contains(["S", "Space"]).not_contains(["E"])
	# On a pad the three moves are one stick, and their words stay.
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)
	var moves: HintBar = HintBar.new()
	moves.set_hints(
		[&"move_left", &"move_down", &"move_right", &"action_primary"],
		["", "", "HINT_DIG", "HINT_REEL"]
	)
	game.add_child(moves)
	assert_array(Array(moves.shown_glyphs())).is_equal([InputGlyphs.STICK, "A"])
	var words: PackedStringArray = PackedStringArray()
	for child: Node in moves.get_children():
		if child is Label:
			words.append((child as Label).text)
	assert_array(Array(words)).contains(["HINT_DIG", "HINT_REEL"])
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	game.profile.earn(12)
	game.hud.refresh(0.1)
	assert_array(_hud_labels(game)).contains(["12 / 40", "Next: Air tank"])
	game.hud.show_banner("Shale Deeps", "Layer 2")
	assert_str(game.hud.banner_text()).is_equal("Shale Deeps")


func test_a_dive_can_be_given_up_from_the_pause_menu() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.open_pause()
	assert_object(runner.find_child("GiveUp")).is_null()
	(runner.find_child("PauseMenu") as PauseMenu).resume()
	await runner.simulate_frames(3)
	_open_shaft(game, 6)
	await _walk_to(runner, &"move_down", Vector2i(X, 4))
	assert_bool(game.sim.at_base()).is_false()
	game.open_pause()
	await runner.simulate_frames(3)
	(runner.find_child("GiveUp") as Button).pressed.emit()
	await runner.simulate_frames(3)
	(runner.find_child("ConfirmDialog") as ConfirmDialog).confirm_button().pressed.emit()
	await runner.simulate_frames(3)
	assert_int(game.sim.state).is_equal(MineSim.State.LOST)
	assert_bool(game.has_ended()).is_true()


## A first mine that gave nothing is the one case in which a beginner needs the new mine.
func test_every_price_stays_on_its_shop_card() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	# The longest changes are late: "18 m/s > 23 m/s" pushed the price off the card.
	for id: StringName in UpgradeTable.IDS:
		game.profile.levels[id] = maxi(UpgradeTable.max_level(id) - 1, 0)
	game.profile.earn(100000)
	game.open_shop()
	await runner.simulate_frames(4)
	var shop: ShopScreen = game.overlay()
	for id: StringName in UpgradeTable.IDS:
		var card: Button = shop.card(id)
		if not card.is_visible_in_tree():
			continue
		var cost: Label = card.find_child("Cost", true, false)
		var inside: Rect2 = card.get_global_rect().grow(1.0)
		assert_bool(inside.encloses(cost.get_global_rect())).override_failure_message(id).is_true()
	assert_str(ShopScreen.change_text("18 m/s", "23 m/s")).is_equal("18 > 23 m/s")
	assert_str(ShopScreen.change_text("7x", "10x")).is_equal("7x > 10x")
	assert_str(ShopScreen.change_text("0 m", "6 m")).is_equal("0 > 6 m")


func test_the_shop_offers_a_new_mine_when_this_one_gives_nothing() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.open_shop()
	var shop: ShopScreen = game.overlay()
	assert_bool(shop.new_mine_button().visible).is_false()
	shop.close()
	await runner.simulate_frames(3)
	game.sim.empty_dives = 1
	game.open_shop()
	await runner.simulate_frames(2)
	shop = game.overlay()
	assert_bool(shop.new_mine_button().visible).is_true()
