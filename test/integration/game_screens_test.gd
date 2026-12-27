extends GameSceneSuite
## What the HUD, the shop and the pause menu of the real game scene offer, and when.


func test_hud_shows_gauges_goal_and_prompt() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	await runner.simulate_frames(3)
	assert_array(_hud_labels(game)).contains(["0 m", "50 s", "20 m", "0/6"])
	# Nothing to save for and nothing to sell yet: no goal, no way into the shop.
	assert_array(_hud_labels(game)).not_contains(["0 / 50", "Next: Longer cable"])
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
	assert_array(_hud_labels(game)).contains(["12 / 50", "Next: Longer cable"])
	game.hud.show_banner("Shale Deeps", "Layer 2")
	assert_str(game.hud.banner_text()).is_equal("Shale Deeps")


## Pitons, dynamite, the runner and the hammer: each can be clicked, and no hint lies over them.
func test_all_four_tools_can_be_clicked_and_read() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.sim.gear.pitons = 1
	game.sim.gear.dynamite = 1
	game.sim.gear.runner = 1
	game.sim.gear.fork = 45.0
	game.hud.show_tip(tr("TIP_RUNNER_SENT") + " " + tr("TIP_FORK_ORE"))
	await runner.simulate_frames(4)
	var seen: Array[StringName] = []
	for part: Node in game.hud.find_children("*", "HudDial", true, false):
		var dial: HudDial = part
		var action: StringName = game.hud.action_at(dial.get_global_rect().get_center())
		if action == &"" or not dial.is_visible_in_tree():
			continue
		seen.append(action)
		var tip: Rect2 = game.hud._tip_panel.get_global_rect()
		assert_bool(tip.intersects(dial.get_global_rect())).is_false()
	assert_array(seen).contains_exactly_in_any_order(
		[&"action_secondary", &"use_dynamite", MinerHands.SEND, MinerHands.STRIKE]
	)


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
	await _check_shop_prices()


func test_every_price_stays_on_its_shop_card_on_a_phone() -> void:
	Mobile.pretend_phone(true)
	await _check_shop_prices()
	Mobile.pretend_phone(false)


## The very first shop has large cards and an empty purse: the bars stuck out of them.
func test_everything_stays_on_the_cards_of_the_first_shop() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.open_shop()
	await runner.simulate_frames(4)
	var shop: ShopScreen = game.overlay()
	for id: StringName in UpgradeTable.IDS:
		var card: Button = shop.card(id)
		if not card.is_visible_in_tree():
			continue
		var inside: Rect2 = card.get_global_rect().grow(1.0)
		for node: Node in card.find_children("*", "Control", true, false):
			var part: Control = node
			if part.is_visible_in_tree():
				(
					assert_bool(inside.encloses(part.get_global_rect()))
					. override_failure_message("%s %s" % [id, part.name])
					. is_true()
				)


## What an upgrade changes is never cut on a phone, at no level.
func test_every_change_is_readable_in_the_shop_of_a_phone() -> void:
	Mobile.pretend_phone(true)
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.profile.earn(100000)
	game.open_shop()
	var shop: ShopScreen = game.overlay()
	for level: int in 5:
		for id: StringName in UpgradeTable.IDS:
			game.profile.levels[id] = mini(level, UpgradeTable.max_level(id))
		shop.refresh()
		await runner.simulate_frames(4)
		for id: StringName in UpgradeTable.IDS:
			var card: Button = shop.card(id)
			if not card.is_visible_in_tree():
				continue
			var change: Label = card.find_child("Change", true, false)
			var font: Font = change.get_theme_font(&"font")
			var font_size: int = change.get_theme_font_size(&"font_size")
			var need: float = (
				font.get_string_size(change.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
			)
			(
				assert_float(need)
				. override_failure_message("%s %d %s" % [id, level, change.text])
				. is_less_equal(change.size.x)
			)
	Mobile.pretend_phone(false)


func _check_shop_prices() -> void:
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


## Every tool, every line of the keeper and the longest words: nothing hangs out of the screen.
func test_the_fullest_shop_fits_on_a_screen_in_both_languages() -> void:
	var spoken: String = TranslationServer.get_locale()
	for phone: bool in [false, true]:
		Mobile.pretend_phone(phone)
		var profile: Profile = Profile.new()
		profile.earn(200000)
		for id: StringName in UpgradeTable.TOOLS:
			profile.levels[id] = 1
		var tall: float = 1080.0
		var holder: Control = auto_free(Control.new())
		holder.size = Vector2(2400.0 if phone else 1920.0, tall)
		add_child(holder)
		var shop: ShopScreen = ShopScreen.shelved(profile)
		shop.metres_lost = 12
		shop.mend_price = 3000
		shop.relic_price = 12000
		shop.harness_price = PaidHelp.HARNESS_PRICE
		holder.add_child(shop)
		shop.appear()
		for language: String in ["en", "sk"]:
			TranslationServer.set_locale(language)
			shop.refresh()
			for id: StringName in UpgradeTable.IDS:
				if not shop.card(id).visible:
					continue
				shop._show_detail(id)
				await get_tree().process_frame
				await get_tree().process_frame
				(
					assert_float(shop._panel.get_combined_minimum_size().y)
					. override_failure_message("%s %s, phone %s" % [language, id, phone])
					. is_less_equal(shop._content.size.y)
				)
		shop.free()
	Mobile.pretend_phone(false)
	TranslationServer.set_locale(spoken)


## More lines for sale hang in the waiting shop exactly as if it was built now.
func test_the_shop_fits_new_lines_without_being_built_anew() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.open_shop()
	var shop: ShopScreen = game.overlay()
	await runner.simulate_frames(3)
	var before: Vector2 = shop.card(UpgradeTable.TANK).size
	shop.close()
	await runner.simulate_frames(3)
	game.profile.earn(100000)
	game.open_shop()
	assert_object(game.overlay()).is_same(shop)
	await runner.simulate_frames(4)
	assert_float(shop.card(UpgradeTable.TANK).size.y).is_equal(before.y)
	var built_now: ShopScreen = ShopScreen.shelved(game.profile)
	game.add_child(built_now)
	built_now.appear()
	await runner.simulate_frames(4)
	for id: StringName in UpgradeTable.IDS:
		var card: Button = shop.card(id)
		assert_vector(card.get_global_rect().position).is_equal_approx(
			built_now.card(id).get_global_rect().position, Vector2.ONE
		)
		assert_vector(card.size).is_equal_approx(built_now.card(id).size, Vector2.ONE)


## A full list, a record and a next goal: the buttons stay on the screen at every shape.
func test_the_results_with_a_full_list_fit_every_screen() -> void:
	var source: NullBackend = NullBackend.new()
	for attempt: int in 8:
		source.add_local_score("results_test", "try_%d" % attempt, "2026", 9000 - attempt)
	for tall: float in [1080.0, 1200.0]:
		var holder: Control = auto_free(Control.new())
		holder.size = Vector2(1920.0, tall)
		add_child(holder)
		var screen: RunEndScreen = RunEndScreen.new()
		screen.mode = RunEndScreen.Mode.WEEKLY
		screen.is_record = true
		screen.board_name = "results_test"
		screen.board_source = source
		screen.own_row = "try_7"
		screen.next_goal = NextGoal.new()
		holder.add_child(screen)
		for frame: int in 4:
			await get_tree().process_frame
		assert_int(screen.board_rows()).is_equal(4)
		var need: float = screen._panel.get_combined_minimum_size().y
		assert_float(need).is_less_equal(tall)
		screen.free()


func test_a_finger_takes_a_slip_off_the_board_and_puts_it_back() -> void:
	TouchControls.force_visible = true
	var profile: Profile = Profile.new()
	profile.first_dives = TaleTable.OPENINGS
	Save.data["mine"] = profile.to_dict()
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	await _ticks(runner, JobTable.COUNT + 10)
	assert_int(game.sim.board.slips.size()).is_equal(JobTable.SLIPS)
	for wanted: int in [1, -1, 0]:
		var name_of_slip: String = "Slip1" if wanted == 0 else "Slip2"
		var slip: Control = runner.find_child(name_of_slip) as Control
		await _tap(runner, slip.get_global_rect().get_center())
		assert_int(game.sim.board.taken).is_equal(wanted)
		assert_bool(game.sim.at_surface()).is_true()


func _tap(runner: GdUnitSceneRunner, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var touch: InputEventScreenTouch = InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = pressed
		_game(runner).get_viewport().push_input(touch, true)
		await runner.simulate_frames(8)


## The Old Drum is no heart and opens no shift, it goes on the axle of the wheel in the yard.
func test_the_old_drum_ends_with_a_win_of_its_own() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.sim.world.bed_plan = MineBeds.Plan.DRUM
	game.sim.state = MineSim.State.WON
	game.ending.finish(RunEndScreen.Mode.WIN, DrumRules.BONUS)
	await runner.simulate_frames(5)
	assert_int(game.profile.drums).is_equal(1)
	assert_int(game.profile.hearts).is_equal(0)
	assert_int(game.profile.shifts_open).is_equal(0)
