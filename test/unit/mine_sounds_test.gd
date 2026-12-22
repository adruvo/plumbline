extends GdUnitTestSuite


func test_every_game_sound_is_built_once() -> void:
	var sounds: Dictionary[StringName, AudioStreamWAV] = MineSounds.all()
	assert_int(sounds.size()).is_greater_equal(44)
	for sound: StringName in sounds:
		assert_int(sounds[sound].data.size()).is_greater(100)
		assert_int(sounds[sound].format).is_equal(AudioStreamWAV.FORMAT_16_BITS)
	assert_bool(MineSounds.all() == sounds).is_true()


## They are made apart, so that the first descent does not wait for them.
func test_the_yard_has_its_own_loops() -> void:
	var yard: Dictionary[StringName, AudioStreamWAV] = MineSounds.yard()
	assert_bool(MineSounds.is_yard_made()).is_true()
	assert_array(yard.keys()).is_equal(MineSounds.YARD)
	for loop: StringName in yard:
		assert_int(yard[loop].loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
		assert_bool(MineSounds.all().has(loop)).is_false()


func test_loops_loop_and_one_shots_do_not() -> void:
	var sounds: Dictionary[StringName, AudioStreamWAV] = MineSounds.all()
	for loop: StringName in [&"reel", &"grind", &"ambient", &"ambient_shale", &"ambient_kiln"]:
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
	for loop: StringName in MineSounds.AMBIENT + MineSounds.YARD:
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


## The bends grind while the winch pulls. Nobody listens in a test, so the numbers of the
## wave are checked: a dull scrape in catches, loud enough, never clipped, no click at the seam.
func test_the_bends_grind_in_catches_and_loop_without_a_click() -> void:
	var grind: AudioStreamWAV = MineSounds.all()[&"grind"]
	assert_int(grind.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
	var data: PackedByteArray = grind.data
	var frames: int = data.size() / 2
	assert_int(grind.loop_end).is_equal(frames - 1)
	assert_int(frames % MineSounds.GRIND_GRAINS).is_equal(0)
	var peak: float = 0.0
	var power: float = 0.0
	var crossings: int = 0
	var last: float = 0.0
	var head: float = 0.0
	var tail: float = 0.0
	var per: int = frames / MineSounds.GRIND_GRAINS
	for frame: int in frames:
		var value: float = float(data.decode_s16(frame * 2)) / 32767.0
		peak = maxf(peak, absf(value))
		power += value * value
		if frame > 0 and value * last < 0.0:
			crossings += 1
		last = value
		var into: int = frame % per
		if into < per / 4:
			head += value * value
		elif into >= per * 3 / 4:
			tail += value * value
	var seconds: float = float(frames) / float(MineSounds.RATE)
	# Not turned down by the limiter, and loud enough under the winch motor.
	assert_float(peak).is_between(0.5, MineSounds.PEAK - 0.05)
	assert_float(sqrt(power / float(frames))).is_between(0.08, 0.2)
	# Dull: the wave crosses zero about a thousand times a second (a hiss is over 5000).
	assert_float(float(crossings) / seconds).is_between(600.0, 1600.0)
	# Each catch starts loud and dies away: that is what makes it grind, not hum.
	assert_float(head).is_greater(tail * 8.0)
	assert_float(absf(float(data.decode_s16(0)) / 32767.0)).is_less(0.02)
	assert_float(absf(float(data.decode_s16((frames - 1) * 2)) / 32767.0)).is_less(0.02)


func test_more_bends_grind_louder_up_to_the_motor() -> void:
	assert_float(GameMood.grind_db(1)).is_less(GameMood.grind_db(3))
	assert_float(GameMood.grind_db(5)).is_equal(GameMood.grind_db(9))
	assert_float(GameMood.grind_db(5)).is_less_equal(-9.0)
