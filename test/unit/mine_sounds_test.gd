extends GdUnitTestSuite


func test_every_game_sound_is_built_once() -> void:
	var sounds: Dictionary[StringName, AudioStreamWAV] = MineSounds.all()
	assert_int(sounds.size()).is_greater_equal(44)
	for sound: StringName in sounds:
		assert_int(sounds[sound].data.size()).is_greater(100)
		assert_int(sounds[sound].format).is_equal(AudioStreamWAV.FORMAT_16_BITS)
	assert_bool(MineSounds.all() == sounds).is_true()


func test_loops_loop_and_one_shots_do_not() -> void:
	var sounds: Dictionary[StringName, AudioStreamWAV] = MineSounds.all()
	for loop: StringName in [&"reel", &"ambient", &"ambient_shale", &"ambient_kiln"]:
		assert_int(sounds[loop].loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
		assert_int(sounds[loop].loop_end).is_equal(sounds[loop].data.size() / 2 - 1)
	assert_int(sounds[&"boom"].loop_mode).is_equal(AudioStreamWAV.LOOP_DISABLED)
	assert_int(sounds[&"ambient"].mix_rate).is_equal(MineSounds.AMBIENT_RATE)


func test_sounds_are_not_silent_and_do_not_clip_all_the_way() -> void:
	var boom: PackedByteArray = MineSounds.all()[&"boom"].data
	var peak: int = 0
	for frame: int in boom.size() / 2:
		peak = maxi(peak, absi(boom.decode_s16(frame * 2)))
	assert_int(peak).is_greater(8000)
	assert_int(peak).is_less_equal(32767)


func test_ore_streak_climbs_in_pitch_and_stops_at_the_top() -> void:
	var last: float = 0.0
	for streak: int in range(1, 13):
		var pitch: float = MineSounds.streak_pitch(streak)
		assert_float(pitch).is_greater(last)
		last = pitch
	assert_float(MineSounds.streak_pitch(1)).is_equal(1.0)
	assert_float(MineSounds.streak_pitch(0)).is_equal(1.0)
	assert_float(MineSounds.streak_pitch(40)).is_equal(MineSounds.streak_pitch(12))
