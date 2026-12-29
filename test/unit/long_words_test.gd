extends GdUnitTestSuite
## Words drawn in the world and on the thumbs' buttons, two fifths longer than English and Slovak:
## FoldedWords gives them a second line, for MineFx and for TouchKey, which writes them smaller too.

## What the game writes over the miner begins with one of these.
const RISING: Array[String] = ["GAME_", "JOB_", "JOURNEY_", "ITEM_", "ROOM_", "RELIC_", "PATENT_"]


func after_test() -> void:
	PageWords.drop_long()
	TranslationServer.set_locale("en")


func test_a_rising_word_goes_on_in_a_second_line() -> void:
	var font: Font = ThemeDB.get_project_theme().get_font(&"font", &"HeaderLabel")
	(
		assert_int(FoldedWords.of("Too heavy", font, MineFx.WORDS_SIZE, MineFx.WORDS_WIDE).size())
		. is_equal(1)
	)
	PageWords.use_long()
	for start: String in RISING:
		for key: String in PageWords.keys(start):
			if key.ends_with("_TEXT") or tr(key).contains("\n"):
				continue
			var lines: PackedStringArray = FoldedWords.of(
				tr(key), font, MineFx.WORDS_SIZE, MineFx.WORDS_WIDE
			)
			assert_str(" ".join(lines)).is_equal(tr(key))
			var wide: float = FoldedWords.width(lines, font, MineFx.WORDS_SIZE)
			assert_float(wide).override_failure_message(key).is_less_equal(MineFx.WORDS_WIDE)


func test_the_word_on_a_button_stays_on_it() -> void:
	var font: Font = ThemeDB.get_project_theme().default_font
	PageWords.use_long()
	var sides: Dictionary[String, float] = {
		"HINT_REEL": TouchControls.DRUM,
		"HINT_SHOP": TouchControls.LID,
		"HINT_FINISH": TouchControls.LID,
		"HINT_HARNESS": TouchControls.LID
	}
	for key: String in sides:
		var words: String = tr(key)
		assert_str(words).is_not_equal(key)
		var tall: int = TouchKey.label_size(font, words, sides[key])
		var most: float = TouchKey.plate_room(sides[key])
		var lines: PackedStringArray = FoldedWords.of(words, font, tall, most)
		assert_int(lines.size()).override_failure_message(key).is_less_equal(2)
		var wide: float = FoldedWords.width(lines, font, tall)
		assert_float(wide).override_failure_message(key).is_less_equal(most)
