extends GdUnitTestSuite
## The choice of cable on its own: what the demo locks and whether the words fit.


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


func test_the_words_fit_on_every_cable_card() -> void:
	var before: String = TranslationServer.get_locale()
	for locale: String in ["en", "sk"]:
		TranslationServer.set_locale(locale)
		var screen: CableScreen = auto_free(CableScreen.new())
		screen.profile = Profile.new()
		screen.full_game = true
		add_child(screen)
		await get_tree().process_frame
		await get_tree().process_frame
		for cable: int in CableTable.COUNT:
			var card: Button = screen.card(cable)
			var content: Control = card.get_child(0)
			(
				assert_float(content.get_combined_minimum_size().y)
				. override_failure_message("%s %d" % [locale, cable])
				. is_less_equal(CableScreen.CARD.y - 36.0)
			)
	TranslationServer.set_locale(before)
