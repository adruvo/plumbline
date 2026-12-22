extends GdUnitTestSuite
## The pictures of the first trips and of the room of the heart, as far as they can be checked
## without looking.


func test_the_vessels_of_the_heart_room_run_from_the_wall_to_the_heart() -> void:
	assert_bool(HeartRoomArt.vessels.is_empty()).is_false()
	for vessel: PackedVector2Array in HeartRoomArt.vessels:
		assert_object(HeartRoomArt.along(vessel, 0.0)).is_equal(vessel[0])
		assert_object(HeartRoomArt.along(vessel, 1.0)).is_equal(vessel[vessel.size() - 1])
		var near: float = vessel[vessel.size() - 1].distance_to(HeartRoomArt.HEART)
		assert_float(near).is_less(vessel[0].distance_to(HeartRoomArt.HEART))


func test_the_heart_room_is_painted_once_and_beats() -> void:
	HeartRoomArt.prepare()
	HeartRoomArt.finish()
	assert_bool(HeartRoomArt.is_ready()).is_true()
	var room: ImageTexture = HeartRoomArt.room()
	assert_object(HeartRoomArt.room()).is_same(room)
	var side: float = HeartRoom.CELL / HeartRoom.ART
	assert_float(room.get_size().x).is_greater_equal(float(HeartRoom.SIZE.x) * side - 1.0)
	assert_object(HeartRoomArt.heart(1.0)).is_not_same(HeartRoomArt.heart(0.0))


func test_the_heart_room_is_dead_without_its_heart() -> void:
	var room: HeartRoom = auto_free(HeartRoom.new())
	room.sim = MineSim.new(3, {})
	room.reset()
	assert_float(room.shown).is_equal(0.0)
	assert_bool(room.is_alive()).is_true()
	assert_bool(room.take_first_look()).is_false()
	room.sim.items.erase(MineWorld.index(room.sim.heart_home.x, room.sim.heart_home.y))
	assert_bool(room.is_alive()).is_false()


func test_the_first_trips_and_the_keeper_can_be_built() -> void:
	var first: FirstView = auto_free(FirstView.new())
	assert_object(first.sim).is_null()
	var keeper: KeeperSays = auto_free(KeeperSays.new())
	add_child(keeper)
	assert_bool(keeper.is_talking()).is_false()
