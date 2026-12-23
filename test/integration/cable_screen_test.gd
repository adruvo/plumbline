extends GdUnitTestSuite
## The choice of cable on its own: what the demo locks. Whether the words fit on its cards and
## on those of the relics.


func after_test() -> void:
	Mobile.pretend_phone(false)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func test_the_demo_locks_the_third_cable() -> void:
	var screen: CableScreen = auto_free(CableScreen.new())
	var rich: Profile = Profile.new()
	rich.money = 10000
	screen.profile = rich
	screen.full_game = false
	add_child(screen)
	screen.pick(CableTable.CHAIN)
	assert_bool(rich.owns_cable(CableTable.CHAIN)).is_false()
	assert_int(rich.money).is_equal(10000)


## The shift and start buttons step on when pressed, and say how far: "2 / 9".
func test_the_options_show_where_they_stand() -> void:
	var screen: CableScreen = auto_free(CableScreen.new())
	var old_hand: Profile = Profile.new()
	old_hand.money = 100000
	old_hand.shifts_open = 3
	old_hand.deepest_layer = 4
	screen.profile = old_hand
	add_child(screen)
	var shift: Button = screen.find_child("Shift", true, false)
	var start: Button = screen.find_child("Start", true, false)
	assert_str(CableScreen.step_text(shift)).is_equal("1 / 4")
	assert_str(CableScreen.option_text(shift)).contains(tr(ShiftTable.name_key(0)))
	screen.next_shift()
	assert_str(CableScreen.step_text(shift)).is_equal("2 / 4")
	var starts: int = 0
	for index: int in ShiftTable.START_PRICE.size():
		if old_hand.can_start_at(index):
			starts += 1
	assert_str(CableScreen.step_text(start)).is_equal("1 / %d" % starts)
	screen.next_start()
	assert_str(CableScreen.step_text(start)).is_equal("2 / %d" % starts)


## The name and rule of every shift and start fit on their button, in both languages.
func test_the_words_fit_on_the_shift_and_start_buttons() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		var old_hand: Profile = Profile.new()
		old_hand.money = 100000
		old_hand.hearts = 1
		old_hand.shifts_open = ShiftTable.LAST
		old_hand.deepest_layer = 5
		var screen: CableScreen = auto_free(CableScreen.new())
		screen.profile = old_hand
		add_child(screen)
		for step: int in ShiftTable.LAST + 1:
			await get_tree().process_frame
			for id: String in ["Shift", "Start"]:
				var button: Button = screen.find_child(id, true, false)
				var inside: Control = button.get_child(0)
				(
					assert_float(inside.get_combined_minimum_size().y)
					. override_failure_message("%s %s %d" % [locale, id, step])
					. is_less_equal(button.custom_minimum_size.y)
				)
			screen.next_shift()
			screen.next_start()
		screen.queue_free()
	TranslationServer.set_locale(before)


func test_the_words_fit_on_every_cable_card() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		var screen: CableScreen = auto_free(CableScreen.new())
		screen.profile = Profile.new()
		screen.full_game = true
		add_child(screen)
		# The insides of the cards come one a frame.
		for frame: int in CableTable.COUNT + 2:
			await get_tree().process_frame
		for cable: int in CableTable.COUNT:
			var card: Button = screen.card(cable)
			var content: Control = card.get_child(0)
			(
				assert_float(content.get_combined_minimum_size().y)
				. override_failure_message("%s %d" % [locale, cable])
				. is_less_equal(CableScreen.CARD.y - 32.0)
			)
	TranslationServer.set_locale(before)


func test_the_words_fit_on_every_relic_card() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		for relic: int in range(0, RelicTable.COUNT, 2):
			var popup: RelicPopup = auto_free(RelicPopup.new())
			popup.relics = PackedInt32Array([relic, relic + 1])
			add_child(popup)
			await get_tree().process_frame
			await get_tree().process_frame
			for at: int in 2:
				var content: Control = popup.card(at).get_child(0)
				(
					assert_float(content.get_combined_minimum_size().y)
					. override_failure_message("%s %d" % [locale, relic + at])
					. is_less_equal(RelicPopup.CARD.y - 2.0 * RelicPopup.CARD_MARGIN)
				)
			popup.queue_free()
	TranslationServer.set_locale(before)


## Every chart card keeps its words, bars and order inside the card, with and without the
## line that no heart came up from such a mine yet.
func test_the_words_fit_on_every_chart_card() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		for first: int in range(0, OrderTable.COUNT, Chart.OFFERED):
			var screen: ChartScreen = auto_free(ChartScreen.new())
			screen.profile = Profile.new()
			if first % 2 == 1:
				screen.profile.natures_won.append(NatureTable.IRON)
			for at: int in Chart.OFFERED:
				var nature: int = 1 + (first + at) % (NatureTable.COUNT - 1)
				var order: int = (first + at) % OrderTable.COUNT
				screen.charts.append(Chart.of(first + at, nature, order))
			add_child(screen)
			await get_tree().process_frame
			await get_tree().process_frame
			for at: int in Chart.OFFERED:
				var content: Control = screen.card(at).get_child(0)
				var room: Vector2 = ChartScreen.CARD - Vector2(44.0, 44.0)
				var need: Vector2 = content.get_combined_minimum_size()
				var about: String = (
					"%s order %d %s" % [locale, (first + at) % OrderTable.COUNT, need]
				)
				assert_float(need.x).override_failure_message(about).is_less_equal(room.x)
				assert_float(need.y).override_failure_message(about).is_less_equal(room.y)
			screen.queue_free()
			await get_tree().process_frame
	TranslationServer.set_locale(before)


## On a phone the cards hold less and the chosen one is told under them: a tap chooses, a second
## tap or the button takes. The words still fit, in both languages.
func test_phone_cable_cards_choose_then_take() -> void:
	Mobile.pretend_phone(true)
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		var rich: Profile = Profile.new()
		rich.money = 10000
		var screen: CableScreen = auto_free(CableScreen.new())
		screen.profile = rich
		add_child(screen)
		# The insides of the cards come one a frame.
		for frame: int in CableTable.COUNT + 2:
			await get_tree().process_frame
		for cable: int in CableTable.COUNT:
			var content: Control = screen.card(cable).get_child(0)
			(
				assert_float(content.get_combined_minimum_size().y)
				. override_failure_message("%s %d" % [locale, cable])
				. is_less_equal(CableScreen.CARD_PHONE.y - 32.0)
			)
		assert_int(screen.selected()).is_equal(CableTable.LINE)
		var take: Button = screen.find_child("Take", true, false)
		assert_str(take.text).is_equal(tr("CABLE_TAKE"))
		InputHints.set_device(InputGlyphs.Device.TOUCH)
		screen.card(CableTable.SPRING).pressed.emit()
		assert_int(screen.selected()).is_equal(CableTable.SPRING)
		assert_bool(rich.owns_cable(CableTable.SPRING)).is_false()
		assert_str(take.text).contains(str(CableTable.PRICE[CableTable.SPRING]))
		take.pressed.emit()
		assert_bool(rich.owns_cable(CableTable.SPRING)).is_true()
		InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	TranslationServer.set_locale(before)
	Mobile.pretend_phone(false)


func test_phone_chart_cards_choose_then_take() -> void:
	Mobile.pretend_phone(true)
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		for first: int in range(0, OrderTable.COUNT, Chart.OFFERED):
			var screen: ChartScreen = auto_free(ChartScreen.new())
			screen.profile = Profile.new()
			for at: int in Chart.OFFERED:
				var nature: int = 1 + (first + at) % (NatureTable.COUNT - 1)
				screen.charts.append(Chart.of(first + at, nature, (first + at) % OrderTable.COUNT))
			add_child(screen)
			await get_tree().process_frame
			await get_tree().process_frame
			for at: int in Chart.OFFERED:
				var content: Control = screen.card(at).get_child(0)
				var need: Vector2 = content.get_combined_minimum_size()
				(
					assert_float(need.y)
					. override_failure_message("%s %d %s" % [locale, first + at, need])
					. is_less_equal(ChartScreen.CARD_PHONE.y - 44.0)
				)
			screen.queue_free()
			await get_tree().process_frame
	TranslationServer.set_locale(before)
	var picked: Array[Chart] = []
	var screen: ChartScreen = auto_free(ChartScreen.new())
	screen.profile = Profile.new()
	for at: int in Chart.OFFERED:
		screen.charts.append(Chart.of(at, 1 + at, at))
	screen.chosen.connect(func(chart: Chart, _world: MineWorld) -> void: picked.append(chart))
	add_child(screen)
	InputHints.set_device(InputGlyphs.Device.TOUCH)
	screen.card(2).pressed.emit()
	assert_int(screen.selected()).is_equal(2)
	assert_array(picked).is_empty()
	screen.card(2).pressed.emit()
	assert_array(picked).has_size(1)
	assert_object(picked[0]).is_same(screen.charts[2])
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	Mobile.pretend_phone(false)
