extends GameSceneSuite
## No word and no picture outside its card, its panel or the screen, no text cut, no text over
## another one, nothing to be read through an open page: every page of the game with the longest
## things it can hold. tools/page_tour.gd asks the same at every size and in every language.


func after_test() -> void:
	Mobile.pretend_phone(false)
	Juice.reduced_motion = false
	PageWords.drop_long()
	TranslationServer.set_locale("en")
	super.after_test()


## What is wrong on all pages in a room of this size.
func _wrong_in(units: Vector2i) -> PackedStringArray:
	Juice.reduced_motion = true
	var room: SubViewport = auto_free(SubViewport.new())
	room.size = units
	add_child(room)
	var wrong: PackedStringArray = PackedStringArray()
	await PageBook.turn(
		room,
		func(leaf: String, _step: int, lines: PackedStringArray) -> void:
			for line: String in lines:
				wrong.append("%s: %s" % [leaf, line])
	)
	return wrong


func test_every_page_holds_its_words_with_the_largest_text(timeout: int = 180000) -> void:
	assert_int(timeout).is_greater(0)
	TranslationServer.set_locale("sk")
	assert_array(Array(await _wrong_in(Vector2i(1280, 720)))).is_empty()


func test_every_page_holds_its_words_on_a_phone(timeout: int = 180000) -> void:
	assert_int(timeout).is_greater(0)
	TranslationServer.set_locale("sk")
	Mobile.pretend_phone(true)
	assert_array(Array(await _wrong_in(Vector2i(2337, 1080)))).is_empty()


## German, French and Russian need about a third more room.
func test_every_page_holds_words_two_fifths_longer(timeout: int = 180000) -> void:
	assert_int(timeout).is_greater(0)
	PageWords.use_long()
	assert_str(tr("RELIC_TAKE")).is_not_equal("RELIC_TAKE")
	assert_int(tr("RELIC_TAKE").length()).is_greater("Take this one".length() + 3)
	assert_array(Array(await _wrong_in(Vector2i(1920, 1080)))).is_empty()


## The page the check was made for: a name of three lines pushed the way to take it out below its
## card. A card grows with what is in it now, and the check sees one that does not.
func test_the_check_sees_what_falls_out_of_a_card() -> void:
	for grows: bool in [false, true]:
		var row: HBoxContainer = auto_free(HBoxContainer.new())
		add_child(row)
		var cards: Array[Button] = []
		for lines: int in [1, 6]:
			var card: Button = Button.new()
			card.custom_minimum_size = Vector2(300.0, 120.0)
			row.add_child(card)
			cards.append(card)
			var box: VBoxContainer = VBoxContainer.new()
			for line: int in lines:
				Parts.label(box, &"", "Line %d" % line)
			if grows:
				Parts.into_card(card, box, 16.0)
			else:
				card.add_child(box)
		for frame: int in 3:
			await get_tree().process_frame
		var found: PackedStringArray = PageLook.look(row, Vector2(1920.0, 1080.0))
		if grows:
			assert_array(Array(found)).is_empty()
			assert_float(cards[0].size.y).is_equal(cards[1].size.y)
		else:
			assert_str("\n".join(found)).contains("is outside")
		row.free()


## Two or three cards of one page: names on one line, words on one line, the way to take it too.
func test_the_cards_of_a_choice_are_alike() -> void:
	TranslationServer.set_locale("sk")
	var popup: RelicPopup = auto_free(RelicPopup.new())
	popup.relics = PackedInt32Array([44, 45, 46])
	add_child(popup)
	for frame: int in 4:
		await get_tree().process_frame
	var lines: Array[PackedFloat32Array] = []
	for at: int in 3:
		var heights: PackedFloat32Array = PackedFloat32Array([popup.card(at).size.y])
		for label: Node in popup.card(at).find_children("*", "Label", true, false):
			heights.append((label as Label).get_global_rect().position.y)
		lines.append(heights)
	assert_array(Array(lines[1])).is_equal(Array(lines[0]))
	assert_array(Array(lines[2])).is_equal(Array(lines[0]))


func test_nothing_of_the_mine_is_read_through_a_page() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	await runner.simulate_frames(3)
	game.hud.show_tip(tr("TIP_RUNNER_SENT"))
	game.hud.show_banner(tr("GAME_LANDING"), tr("GAME_LANDING_SUB"))
	var popup: RelicPopup = RelicPopup.new()
	popup.relics = PackedInt32Array([44, 45])
	game.open_overlay(popup)
	await get_tree().create_timer(0.4).timeout
	assert_int(game.hud.visibility_layer).is_equal(UiOverlay.NOT_SEEN)
	var screen: Vector2 = game.get_viewport_rect().size
	assert_array(Array(PageLook.look(game, screen))).is_empty()
	popup.close()
	game.close_overlay()
	assert_int(game.hud.visibility_layer).is_equal(UiOverlay.SEEN)


## The keys of a phone go with the HUD, for a pause as for any other page.
func test_the_keys_of_a_phone_go_while_the_game_is_paused() -> void:
	TouchControls.force_visible = true
	var runner: GdUnitSceneRunner = await _start()
	var keys: TouchControls = runner.find_child("TouchControls", true, false)
	assert_float(keys.modulate.a).is_equal(1.0)
	_game(runner).open_pause()
	assert_float(keys.modulate.a).is_equal(0.0)
	assert_bool(keys.listens).is_false()
	var menu: PauseMenu = runner.find_child("PauseMenu", true, false)
	menu.resumed.emit()
	assert_float(keys.modulate.a).is_equal(1.0)


## Without motion the plate hangs in its place at once, and a title that folds only after the plate
## was laid out stood half below it: at some widths of the slot, for as long as the plate hung.
func test_the_plate_holds_a_title_that_folds_late() -> void:
	Juice.reduced_motion = true
	Mobile.pretend_phone(true)
	var banner: HudBanner = auto_free(HudBanner.new())
	add_child(banner)
	banner.size = Vector2(1500.0, 200.0)
	banner.right = auto_free(Control.new())
	add_child(banner.right)
	var plate: Control = banner.get_child(0)
	for wide: int in range(385, 470):
		banner.right.position.x = float(wide)
		banner.announce(tr("ROOM_HEAVY"), tr("ROOM_HEAVY_TEXT"), Palette.TEXT)
		for frame: int in 3:
			await get_tree().process_frame
		banner.announce("Somebody is alive in here", "Two will breathe from one tank", Palette.TEXT)
		for frame: int in 3:
			await get_tree().process_frame
		assert_float(plate.size.y).override_failure_message("%d wide" % wide).is_greater_equal(
			plate.get_combined_minimum_size().y
		)
