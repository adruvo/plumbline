extends GdUnitTestSuite
## What the fourteen languages need besides their words: letters, capitals, plural forms, line
## breaks, and which of them a new player gets.

const TABLES: PackedStringArray = ["res://locale/strings.csv", PageWords.TRIAL]
const HOUSE: PackedStringArray = [ThemeBuilder.FONT_PATH, ThemeBuilder.DISPLAY_FONT_PATH]
const ALL: PackedStringArray = [
	"en", "sk", "cs", "pl", "de", "fr", "es", "pt_BR", "it", "ru", "tr", "zh_CN", "ja", "ko"
]


func after_test() -> void:
	PageWords.drop_trials()
	WorldFonts.apply("en")
	TranslationServer.set_locale("en")


func test_first_choice_hears_steam_then_the_system() -> void:
	assert_array(Languages.NAMES.keys()).is_equal(Array(ALL))
	assert_str(Languages.first_choice("german", "en_US", ALL)).is_equal("de")
	assert_str(Languages.first_choice("english", "de_DE", ALL)).is_equal("en")
	assert_str(Languages.first_choice("", "pl_PL", ALL)).is_equal("pl")
	assert_str(Languages.first_choice("", "nl_NL", ALL)).is_equal("en")
	# Steam cannot say Slovak: such a player has it in English or Czech.
	assert_str(Languages.first_choice("english", "sk_SK", ALL)).is_equal("sk")
	assert_str(Languages.first_choice("czech", "sk_SK", ALL)).is_equal("sk")
	# Close relatives, and what is not offered yet.
	assert_str(Languages.first_choice("latam", "en_US", ALL)).is_equal("es")
	assert_str(Languages.first_choice("tchinese", "zh_TW", ALL)).is_equal("zh_CN")
	assert_str(Languages.first_choice("", "pt-PT", ALL)).is_equal("pt_BR")
	assert_str(Languages.first_choice("japanese", "ja_JP", ["en", "sk"])).is_equal("en")
	for steam: String in Languages.STEAM:
		assert_bool(ALL.has(Languages.STEAM[steam])).is_true()


func test_credits_name_the_machine_only_when_it_worked() -> void:
	assert_bool(Languages.has_machine_work()).is_equal(GameConfig.SUPPORTED_LOCALES.size() > 2)


func test_every_character_is_in_a_font() -> void:
	for table: String in TABLES:
		var file: FileAccess = FileAccess.open(table, FileAccess.READ)
		var head: PackedStringArray = file.get_csv_line()
		var letters: Dictionary[String, Dictionary] = {}
		while not file.eof_reached():
			var row: PackedStringArray = file.get_csv_line()
			for column: int in range(1, mini(row.size(), head.size())):
				if not head[column].begins_with("?"):
					var used: Dictionary = letters.get_or_add(head[column], {})
					for letter: String in row[column]:
						used[letter] = true
		for locale: String in letters:
			WorldFonts.apply(locale)
			_expect_letters(letters[locale].keys(), locale)
	for name: String in Languages.NAMES.values():
		_expect_letters(Array(name.split("")), name)


func _expect_letters(letters: Array, where: String) -> void:
	for path: String in HOUSE:
		var font: Font = load(path)
		var missing: String = ""
		for letter: String in letters:
			if not letter.strip_edges().is_empty() and not _has(font, letter.unicode_at(0)):
				missing += letter
		(
			assert_str(missing)
			. override_failure_message(
				"%s: run tools/fonts/build_fonts.py, missing %s" % [where, missing]
			)
			. is_empty()
		)


## Without what the system would lend: another computer has other fonts.
func _has(font: Font, code: int) -> bool:
	if font.has_char(code):
		return true
	return font.fallbacks.any(func(next: Font) -> bool: return next.has_char(code))


func test_a_line_is_as_tall_in_every_language() -> void:
	for locale: String in ["ru", "zh_CN", "ja", "ko"]:
		WorldFonts.apply(locale)
		for path: String in HOUSE:
			var font: Font = load(path)
			var latin: float = font.get_string_size("Hg", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).y
			var name: String = Languages.NAMES[locale]
			var other: float = font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).y
			assert_float(other).is_equal_approx(latin, 1.0)


func test_the_language_in_use_draws_its_own_signs() -> void:
	WorldFonts.apply("ja")
	var words: Font = load(ThemeBuilder.FONT_PATH)
	assert_str(words.fallbacks[0].resource_path).contains("ja_words")
	assert_int(words.fallbacks.size()).is_equal(WorldFonts.SCRIPTS.size())
	var theme: Theme = ThemeBuilder.build()
	var spoken: FontVariation = WorldFonts.speaking(theme.get_font("font", "HeaderLabel"), "zh_CN")
	assert_str(spoken.fallbacks[0].resource_path).contains("zh_titles")
	var tips: Font = ThemeDB.get_project_theme().get_font(&"font", &"TipLabel")
	var heavier: FontVariation = tips.fallbacks[0]
	assert_str(heavier.base_font.resource_path).contains("ja_words")
	assert_bool(tips.has_char("掘".unicode_at(0))).is_true()
	assert_float(tips.get_height(30)).is_equal_approx(words.get_height(30), 0.6)


func test_capitals_follow_the_language() -> void:
	TranslationServer.set_locale("tr")
	assert_str(Phrase.upper("ilk iş, ışık")).is_equal("İLK İŞ, IŞIK")
	TranslationServer.set_locale("en")
	assert_str(Phrase.upper("first dig")).is_equal("FIRST DIG")
	assert_str(Phrase.upper("深く掘る")).is_equal("深く掘る")


func test_every_text_with_a_number_has_all_its_forms() -> void:
	var file: FileAccess = FileAccess.open(TABLES[0], FileAccess.READ)
	var head: PackedStringArray = file.get_csv_line()
	var plural: int = head.find("?plural")
	var forms: Dictionary[String, PackedInt32Array] = {}
	var key: String = ""
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() <= plural:
			continue
		key = row[0] if not row[0].is_empty() else key
		if not row[0].is_empty() and row[plural].is_empty():
			continue
		var count: PackedInt32Array = forms.get(key, PackedInt32Array([0, 0]))
		for language: int in 2:
			count[language] += 0 if row[language + 1].is_empty() else 1
		forms[key] = count
	assert_int(forms.size()).is_greater_equal(4)
	for text: String in forms:
		assert_array(Array(forms[text])).override_failure_message(text).is_equal([2, 3])
	TranslationServer.set_locale("sk")
	assert_str(Phrase.count("SHOP_MISSING", 1)).contains("1 minca")
	assert_str(Phrase.count("SHOP_MISSING", 3)).contains("3 mince")
	assert_str(Phrase.count("SHOP_MISSING", 12)).contains("12 mincí")


func test_plural_forms_of_the_trial() -> void:
	var expected: Dictionary[String, String] = {
		"ru": "21 монеты", "pl": "22 monet", "cs": "5 mincí"
	}
	for locale: String in expected:
		PageWords.use_trial(locale)
		var number: int = expected[locale].to_int()
		assert_str(Phrase.count("SHOP_MISSING", number)).contains(expected[locale])
	PageWords.use_trial("ja")
	assert_str(Phrase.count("SHOP_MISSING", 7)).is_equal("あと 7 枚足りない。")


## What is filled in later stands in every language, wherever its place in the sentence is.
func test_no_language_loses_a_value() -> void:
	var gap: RegEx = RegEx.create_from_string("\\{[a-z_]+\\}|%[sd]")
	for table: String in TABLES:
		var file: FileAccess = FileAccess.open(table, FileAccess.READ)
		var head: PackedStringArray = file.get_csv_line()
		while not file.eof_reached():
			var row: PackedStringArray = file.get_csv_line()
			var first: String = ""
			for column: int in range(1, mini(row.size(), head.size())):
				if head[column].begins_with("?") or row[column].is_empty():
					continue
				var found: Array = gap.search_all(row[column]).map(
					func(hit: RegExMatch) -> String: return hit.get_string()
				)
				found.sort()
				first = str(found) if first.is_empty() else first
				(
					assert_str(str(found))
					. override_failure_message("%s in %s" % [row[0], head[column]])
					. is_equal(first)
				)


func test_units_and_joins() -> void:
	assert_str(Phrase.metres(12)).is_equal("12 m")
	assert_str(Phrase.percent(0.5)).is_equal("50%")
	assert_str(Phrase.amount("UNIT_METRES_FINE", 3.25)).is_equal("3.3 m")
	assert_str(Phrase.next("One.", "Two.")).is_equal("One. Two.")
	assert_str(Phrase.stop("Name", "Rule.")).is_equal("Name. Rule.")
	assert_str(Phrase.named("Order", "gold")).is_equal("Order: gold")
	assert_str(Phrase.list("Hemp", "first shift")).is_equal("Hemp, first shift")
	TranslationServer.set_locale("sk")
	assert_str(Phrase.percent(0.5)).is_equal("50 %")
	assert_str(Phrase.amount("UNIT_METRES_FINE", 3.25)).is_equal("3,3 m")
	PageWords.use_trial("zh_CN")
	assert_str(Phrase.next("一。", "二。")).is_equal("一。二。")
	assert_str(ShopScreen.change_text(Phrase.metres(12), Phrase.metres(15))).is_equal("12 > 15 米")


## Lines break between signs, but no line begins with a full stop.
func test_lines_break_where_there_are_no_spaces() -> void:
	PageWords.use_trial("ja")
	var words: String = tr("UPGRADE_FORK_TEXT")
	var lines: TextParagraph = TextParagraph.new()
	lines.width = 300.0
	var font: Font = load(ThemeBuilder.FONT_PATH)
	lines.add_string(words, font, 30, "ja")
	assert_int(lines.get_line_count()).is_greater(3)
	for line: int in lines.get_line_count():
		var from: int = lines.get_line_range(line).x
		assert_bool(words[from] in ["。", "、"]).is_false()
	assert_int(Phrase.pieces("深く掘る").size()).is_equal(4)
	assert_array(Array(Phrase.pieces("one two"))).is_equal(["one", "two"])
	assert_float(Phrase.reading_length("深く")).is_greater(Phrase.reading_length("ab"))
	assert_bool(Phrase.is_dense("a".unicode_at(0))).is_false()


## Korean words stay whole, and what keeps them so is not seen.
func test_korean_lines_break_between_words() -> void:
	PageWords.use_trial("ko")
	var loose: RegEx = RegEx.create_from_string("[\\x{ac00}-\\x{d7a3}]{2}")
	for table: String in TABLES:
		(
			assert_object(loose.search(FileAccess.get_file_as_string(table)))
			. override_failure_message("run tools/fonts/build_fonts.py")
			. is_null()
		)
	var words: String = tr("UPGRADE_FORK_TEXT")
	var font: Font = load(ThemeBuilder.FONT_PATH)
	var lines: TextParagraph = TextParagraph.new()
	lines.width = 300.0
	lines.add_string(words, font, 30, "ko")
	assert_int(lines.get_line_count()).is_greater(3)
	for line: int in range(1, lines.get_line_count()):
		assert_str(words[lines.get_line_range(line).x - 1]).is_equal(" ")
	var plain: String = words.replace(Phrase.JOINER, "")
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var bare: float = font.get_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	# Every syllable stands on a whole pixel of its own then: one part in a hundred.
	assert_float(wide).is_equal_approx(bare, bare * 0.015)
	assert_float(Phrase.reading_length(words)).is_equal_approx(Phrase.reading_length(plain), 0.01)


## Two lines on a phone: first the reason goes, then the letters get smaller, nothing is cut.
func test_words_about_a_part_find_room_on_a_phone() -> void:
	var words: ShopWords = auto_free(ShopWords.create(true))
	add_child(words)
	words.size = Vector2(620.0, ShopWords.ROOM)
	var fact: String = "How far you can walk from the winch. Each level stands more heat."
	words.tell("", fact, "")
	assert_int(words.get_theme_font_size(&"font_size")).is_equal(ShopWords.TALL)
	words.tell("Worth more to you than anything else today.", fact, "")
	assert_str(words.text).is_equal(fact)
	words.tell("", fact, "You need 38 more coins for that.")
	assert_str(words.text).contains(fact)
	assert_str(words.text).contains("38")
	assert_int(words.get_line_count()).is_less_equal(ShopWords.LINES)
	words.tell("", fact, "You need 38 more coins for that. %s" % fact)
	assert_str(words.text).is_equal(fact)
