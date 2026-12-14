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
	assert_int(sounds[&"ambient"].mix_rate).is_equal(MineAmbience.RATE)


func test_sounds_are_not_silent_and_do_not_clip_all_the_way() -> void:
	var boom: PackedByteArray = MineSounds.all()[&"boom"].data
	var peak: int = 0
	for frame: int in boom.size() / 2:
		peak = maxi(peak, absi(boom.decode_s16(frame * 2)))
	assert_int(peak).is_greater(8000)
	assert_int(peak).is_less_equal(32767)


func test_no_sound_is_ever_cut_off_at_full_scale() -> void:
	var sounds: Dictionary[StringName, AudioStreamWAV] = MineSounds.all()
	for sound: StringName in sounds:
		var data: PackedByteArray = sounds[sound].data
		var peak: int = 0
		for frame: int in data.size() / 2:
			peak = maxi(peak, absi(data.decode_s16(frame * 2)))
		assert_float(float(peak) / 32767.0).override_failure_message(sound).is_between(0.04, 0.93)


func test_every_layer_has_its_own_air_that_loops_without_a_click() -> void:
	var seen: Array[PackedFloat32Array] = []
	for loop: StringName in MineSounds.AMBIENT:
		var air: PackedFloat32Array = MineAmbience.build(loop)
		assert_int(air.size()).is_equal(int(MineAmbience.SECONDS * float(MineAmbience.RATE)))
		assert_float(absf(air[0] - air[air.size() - 1])).override_failure_message(loop).is_less(
			0.12
		)
		assert_bool(seen.has(air)).is_false()
		seen.append(air)


func test_a_loud_sound_is_turned_down_as_a_whole() -> void:
	var loud: PackedFloat32Array = PackedFloat32Array([0.0, 2.0, -1.0])
	var made: PackedFloat32Array = MineAmbience.limit(loud, 0.5)
	assert_array(Array(made)).is_equal([0.0, 0.5, -0.25])
	var quiet: PackedFloat32Array = PackedFloat32Array([0.1, -0.2])
	assert_array(Array(MineAmbience.limit(quiet, 0.5))).is_equal(Array(quiet))


func test_the_cable_and_the_orders_have_their_own_sounds() -> void:
	var made: Dictionary[StringName, Array] = StrandSounds.layers()
	for sound: StringName in [&"root", &"crack_warn", &"cracked", &"gnaw", &"gnawed", &"order"]:
		assert_bool(MineSounds.all().has(sound)).is_true()
		assert_float(StrandSounds.seconds_of(made[sound])).is_between(0.1, 1.0)


func test_ore_streak_climbs_in_pitch_and_stops_at_the_top() -> void:
	var last: float = 0.0
	for streak: int in range(1, 13):
		var pitch: float = MineSounds.streak_pitch(streak)
		assert_float(pitch).is_greater(last)
		last = pitch
	assert_float(MineSounds.streak_pitch(1)).is_equal(1.0)
	assert_float(MineSounds.streak_pitch(0)).is_equal(1.0)
	assert_float(MineSounds.streak_pitch(40)).is_equal(MineSounds.streak_pitch(12))
