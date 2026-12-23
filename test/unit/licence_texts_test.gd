extends GdUnitTestSuite
## The licences of other people's work ask for their whole text in the game.


func test_every_licence_is_there_in_full() -> void:
	var chapters: Array[PackedStringArray] = LicenceTexts.chapters()
	var texts: Dictionary[String, String] = {}
	for chapter: PackedStringArray in chapters:
		texts[chapter[0]] = chapter[1]
		assert_str(chapter[1]).override_failure_message(chapter[0]).is_not_empty()
	assert_str(texts["Godot Engine, MIT"]).contains("Permission is hereby granted")
	assert_str(texts["GodotSteam"]).contains("Permission is hereby granted")
	for font: String in ["Outfit", "Big Shoulders"]:
		assert_str(texts[font]).contains("SIL OPEN FONT LICENSE")
	assert_int(chapters.size()).is_greater(20)


## The exports leave out everything that is no resource, so they have to name these files.
func test_the_exports_carry_the_files() -> void:
	var presets: ConfigFile = ConfigFile.new()
	assert_int(presets.load("res://export_presets.cfg")).is_equal(OK)
	for at: int in 4:
		var files: String = str(presets.get_value("preset.%d" % at, "include_filter", ""))
		assert_str(files).contains("assets/fonts/*.txt")
		assert_str(files).contains("addons/godotsteam/license.md")
