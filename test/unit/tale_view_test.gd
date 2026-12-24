extends GdUnitTestSuite
## The pictures, the sounds and the words of the trips after the first five: HunterArt,
## HunterView, TaleArt, TaleView, TaleSounds and KeeperSays.


func test_every_creature_has_three_pictures_of_its_own() -> void:
	HunterArt.prepare()
	assert_int(HunterArt.COUNT).is_equal(MineHunter.LAYERS)
	assert_int(HunterArt.GLOW.size()).is_equal(HunterArt.COUNT)
	var seen: Array[ImageTexture] = []
	for kind: int in range(1, HunterArt.COUNT + 1):
		for frame: int in HunterArt.FRAMES:
			var picture: ImageTexture = HunterArt.picture(kind, frame)
			assert_object(Vector2i(picture.get_size())).is_equal(HunterArt.SIZE)
			assert_bool(seen.has(picture)).is_false()
			seen.append(picture)
			assert_int(picture.get_image().get_used_rect().size.x).is_greater(24)


func test_every_late_room_is_painted_and_lit() -> void:
	TaleArt.prepare()
	assert_int(TaleView.LIGHTS.size()).is_equal(RoomTable.COUNT - RoomTable.SMITHY)
	for room: int in range(RoomTable.SMITHY, RoomTable.COUNT):
		var size: Vector2i = RoomTable.size(room) * TaleArt.TILE
		assert_object(Vector2i(TaleArt.room(room).get_size())).is_equal(size)
	assert_object(TaleArt.star(0)).is_not_same(TaleArt.star(3))
	assert_object(TaleArt.bird(0)).is_not_same(TaleArt.bird(1))
	assert_object(TaleArt.machine()).is_same(TaleArt.machine())
	assert_object(TaleArt.tube()).is_same(TaleArt.tube())


func test_the_heart_of_a_room_is_where_its_thing_stands() -> void:
	var at: Vector2i = TaleView.heart_of(Vector4i(RoomTable.SMITHY, 5, 9, 0))
	var mark: String = RoomTable.mark(RoomTable.SMITHY, at.x - 5, at.y - 9)
	assert_str(mark).is_equal("x")


func test_the_sounds_of_the_tales_are_short_and_the_keeper_has_a_voice() -> void:
	var made: Dictionary[StringName, Array] = TaleSounds.layers()
	for sound: StringName in made:
		assert_float(StrandSounds.seconds_of(made[sound])).is_between(0.05, 2.0)
		assert_bool(MineSounds.all().has(sound)).is_true()
	for voice: int in TaleSounds.VOICES:
		assert_bool(made.has(TaleSounds.voice_name(voice))).is_true()
	assert_str(String(TaleSounds.voice_name(TaleSounds.VOICES))).is_equal("keeper_0")


func test_what_happens_again_is_said_in_other_words() -> void:
	var sim: MineSim = MineSim.new(4, {})
	sim.empty_dives = 1
	var said: Dictionary[String, bool] = {}
	for trip: int in range(2, 2 + KeeperSays.WAYS):
		sim.tales.trip = trip
		var key: String = KeeperSays.keys_for(sim, 0, 0)[0]
		assert_str(tr(key)).is_not_equal(key)
		said[key] = true
	assert_int(said.size()).is_equal(KeeperSays.WAYS)


func test_the_keeper_has_something_to_say_before_every_trip() -> void:
	var sim: MineSim = MineSim.new(4, {})
	sim.tales.trip = 4
	assert_array(Array(KeeperSays.keys_for(sim, 0, 0))).has_size(1)
	sim.tales.now = TaleTable.Tale.MOLE
	assert_array(Array(KeeperSays.keys_for(sim, 0, 0))).is_equal(["KEEPER_MOLE"])
	sim.tales.last = TaleTable.Tale.CELLAR
	sim.tales.last_end = MineTales.End.MET
	var keys: Array = Array(KeeperSays.keys_for(sim, 0, 0))
	assert_array(keys).is_equal(["KEEPER_CELLAR_AFTER", "KEEPER_MOLE"])
	assert_str(KeeperSays.keys_for(sim, 0, 0, true)[0]).is_equal("KEEPER_BACK")
	sim.board.last = JobTable.Kind.STAR
	assert_str(KeeperSays.keys_for(sim, 0, 0)[0]).starts_with("KEEPER_JOB_LOST")
	sim.board.last_won = true
	assert_str(KeeperSays.keys_for(sim, 0, 0)[0]).starts_with("KEEPER_JOB_WON")
	sim.board.last = JobTable.NONE
	sim.tales.last = TaleTable.NONE
	sim.tally["cuts"] = 1
	assert_str(KeeperSays.keys_for(sim, 0, 0)[0]).starts_with("KEEPER_CUT")
	sim.empty_dives = 1
	assert_str(KeeperSays.keys_for(sim, 1, 0)[0]).starts_with("KEEPER_EMPTY")
	sim.log.air = 0.04
	sim.log.close()
	assert_str(KeeperSays.keys_for(sim, 1, 0)[0]).starts_with("KEEPER_CLOSE")
	sim.log.close()
	sim.empty_dives = 0
	sim.banked = 500
	assert_str(KeeperSays.keys_for(sim, 1, 0)[0]).starts_with("KEEPER_RICH")
	for talk: int in KeeperSays.TALK:
		var key: String = "KEEPER_TALK_%d" % (talk + 1)
		assert_str(tr(key)).is_not_equal(key)


func test_the_views_can_be_built_without_a_mine() -> void:
	var tales: TaleView = auto_free(TaleView.new())
	var hunter: HunterView = auto_free(HunterView.new())
	assert_object(tales.sim).is_null()
	assert_object(hunter.sim).is_null()
	assert_int(HunterView.BITE_KEYS.size()).is_equal(MineHunter.LAYERS)
