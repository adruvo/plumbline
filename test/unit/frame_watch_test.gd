extends GdUnitTestSuite
## FrameWatch, and the work it once found in the middle of play: sounds, saves, the menu.


func _notes(list: Array[String]) -> PackedStringArray:
	return PackedStringArray(list)


func test_a_slow_frame_is_kept_with_its_cause() -> void:
	var watch: FrameWatch = auto_free(FrameWatch.new())
	for frame: int in 100:
		watch.take(5.0, _notes([]))
	assert_array(Array(watch.hitches)).is_empty()
	watch.take(130.0, _notes(["save file 90.0 ms"]))
	assert_int(watch.hitches.size()).is_equal(1)
	assert_str(watch.hitches[0]).contains("130 ms").contains("save file")
	assert_str(watch.report()).contains("101 frames").contains("slowest 130.0 ms")


func test_screenshots_are_excused_and_scene_changes_have_their_own_budget() -> void:
	var watch: FrameWatch = auto_free(FrameWatch.new())
	watch.take(150.0, _notes(["~screenshot"]))
	assert_int(watch.excused).is_equal(1)
	assert_int(watch.frames).is_equal(0)
	watch.take(150.0, _notes([FrameWatch.SCENE]))
	assert_array(Array(watch.hitches)).is_empty()
	assert_float(watch.slowest_scene_msec).is_equal(150.0)
	watch.take(FrameWatch.SCENE_MSEC + 1.0, _notes([FrameWatch.SCENE]))
	assert_int(watch.hitches.size()).is_equal(1)


func test_a_machine_that_is_always_slow_has_no_hitches() -> void:
	var watch: FrameWatch = auto_free(FrameWatch.new())
	for frame: int in 50:
		watch.take(45.0, _notes([]))
	watch.take(160.0, _notes([]))
	assert_array(Array(watch.hitches)).is_empty()


func test_a_late_frame_says_how_much_of_it_was_the_game() -> void:
	var watch: FrameWatch = auto_free(FrameWatch.new())
	for frame: int in 100:
		watch.take(5.0, _notes([]))
	watch._scripts_usec = 42000
	watch.take(120.0, _notes([]))
	assert_str(watch.hitches[0]).contains("scripts 42 ms")


func test_notes_cost_nothing_when_nobody_watches() -> void:
	FrameWatch.note("nobody")
	FrameWatch.span("nobody", 0)
	var watch: FrameWatch = auto_free(FrameWatch.new())
	add_child(watch)
	FrameWatch.span("long", Time.get_ticks_usec() - 20000)
	FrameWatch.span("short", Time.get_ticks_usec())
	FrameWatch.exclude(Time.get_ticks_usec())
	assert_int(watch._notes.size()).is_equal(1)
	assert_str(watch._notes[0]).contains("long")


func test_a_save_in_play_goes_to_the_background() -> void:
	var dir: String = create_temp_dir("frame_watch")
	Save.use_path(dir.path_join("save.json"))
	SaveProfile.record_run(Save.data, 12, 0)
	Save.save_soon()
	# The copy is taken at once, what changes afterwards belongs to the next save.
	SaveProfile.record_run(Save.data, 99, 0)
	Save.finish_writing()
	assert_int(SaveProfile.best_score(Save.store.load_data())).is_equal(12)
	Save.save_soon()
	Save.save_soon()
	for frame: int in 400:
		if SaveProfile.best_score(Save.store.load_data()) == 99 and not Save.is_processing():
			break
		await get_tree().process_frame
	assert_int(SaveProfile.best_score(Save.store.load_data())).is_equal(99)
	assert_bool(Save.is_processing()).is_false()


func test_the_sounds_are_started_at_launch() -> void:
	MineSounds.prepare()
	assert_bool(MineSounds.all().has(&"boom")).is_true()
