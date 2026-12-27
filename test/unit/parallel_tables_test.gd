extends GdUnitTestSuite
## Tables that are read with the number of an entry have a line for every entry. A new entry at
## the end of an enum is easily forgotten in one of them, and only the player who meets it finds
## out.


func _has_words(key: String) -> void:
	assert_str(tr(key)).override_failure_message("no words for %s" % key).is_not_equal(key)


## All arrays among the constants of a class that are as long as the class has entries, or are
## named in others, and no array in between.
func _check_lengths(script: GDScript, count: int, others: PackedStringArray) -> void:
	var constants: Dictionary = script.get_script_constant_map()
	for name: String in constants:
		var value: Variant = constants[name]
		if not (value is Array or typeof(value) >= TYPE_PACKED_BYTE_ARRAY) or others.has(name):
			continue
		@warning_ignore("unsafe_method_access")
		var size: int = value.size()
		assert_int(size).override_failure_message("%s has %d lines" % [name, size]).is_equal(count)


func test_every_item_has_words() -> void:
	for item: int in RoomTable.Item.size():
		_has_words(RoomTable.item_key(item))


func test_rooms_tales_cables_beds_and_finds_have_whole_tables() -> void:
	var by_layer: PackedStringArray = [
		"BY_LAYER", "PER_LAYER", "NEW_BY_LAYER", "NEW_PER_LAYER", "GOOD_ORE", "BEST_ORE", "WET"
	]
	_check_lengths(RoomTable, RoomTable.COUNT, by_layer)
	_check_lengths(TaleTable, TaleTable.COUNT, ["FIRST", "MORE", "ROWS"])
	_check_lengths(JobTable, JobTable.COUNT, ["PAY", "HARD", "RESTS"])
	assert_int(JobArt.ICONS.size()).is_equal(JobTable.COUNT)
	assert_int(JobCraft.ODDS.size()).is_equal(JobTable.COUNT)
	_check_lengths(CableTable, CableTable.COUNT, [])
	_check_lengths(BedTable, BedTable.COUNT, ["TOPSOIL", "SHALE", "LIVING", "EARTH_DYE"])
	_check_lengths(CurioTable, CurioTable.COUNT, [])
	_check_lengths(NatureTable, NatureTable.COUNT, ["DAILY"])
	assert_int(JobTable.PAY.size()).is_equal(5)
	assert_int(JobTable.HARD.size()).is_equal(5)
	assert_int(TaleTable.ROWS.size()).is_equal(5)
	assert_int(ShiftTable.START_LAYER.size()).is_equal(ShiftTable.START_PRICE.size())


func test_everything_with_a_number_has_words() -> void:
	for start: int in ShiftTable.START_PRICE.size():
		_has_words(ShiftTable.start_key(start))
	for room: int in RoomTable.COUNT:
		_has_words(RoomTable.name_key(room))
		_has_words(RoomTable.text_key(room))
	for kind: int in JobTable.COUNT:
		_has_words(JobTable.name_key(kind))
		_has_words(JobTable.goal_key(kind))
		_has_words(JobTable.tip_key(kind))
	for mode: int in RunEndScreen.Mode.size():
		var page: RunEndScreen = auto_free(RunEndScreen.new())
		page.mode = mode as RunEndScreen.Mode
		_has_words(page.title_key())


func test_every_kind_of_picture_is_painted() -> void:
	for kind: int in HudIcon.Kind.size():
		assert_bool(HudIcon.ROWS.has(kind) and HudIcon.COLORS.has(kind)).is_true()
	for who: FolkArt.Who in FolkArt.LOOKS:
		assert_bool(FolkArt.POSES.has(who)).is_true()
		for pose: FolkArt.Pose in FolkArt.POSES[who]:
			assert_bool(FolkArt.FRAMES.has(pose)).is_true()
	assert_int(FolkArt.LOOKS.size()).is_equal(FolkArt.Who.size())
	for part: Array in [ChartSignature.ICONS, ChartSignature.COLORS, ChartSignature.RANGE]:
		assert_int(part.size()).is_equal(ChartSignature.Part.size())
