extends GdUnitTestSuite
## The mines of the fourth and fifth heart: JourneyLocks with HeartTowing, JourneyPoles with
## JourneyLanes and JourneyCrane.

const HALL: int = 3


func _mine(nature: int, world_seed: int = 4) -> MineSim:
	var profile: Profile = Profile.new()
	profile.hearts = 1
	for id: StringName in UpgradeTable.IDS:
		profile.levels[id] = maxi(UpgradeTable.max_level(id) - 1, 1)
	var sim: MineSim = MineSim.new(
		world_seed, profile.levels, MineWorld.generate_career(world_seed, nature)
	)
	GreatWinch.open(profile, sim)
	sim.offer.clear()
	return sim


## He hangs in this cell of a place, from the winch over it.
func _hang(sim: MineSim, number: int, off: Vector2i) -> void:
	sim.stations = number
	sim.anchor = MineWorld.LANDING if number == 0 else MineWorld.STATIONS[number - 1]
	for row: int in range(sim.anchor.y + 1, sim.journey.area(number).position.y):
		sim.world.set_tile(Journey.SHAFT, row, Tiles.EMPTY)
	sim.cell = sim.journey.places[number] + off
	sim.prev_cell = sim.cell
	MineCable.restring(sim, sim.anchor)


func _press(sim: MineSim, way: Vector2i, ticks: int) -> void:
	for tick: int in ticks:
		sim.step(way, false, false, false)


## The bot plays this place to its end; the air is not what is asked about here.
func _play(sim: MineSim, number: int, minutes: int) -> bool:
	var bot: MineBot = MineBot.of(MineBot.Style.CAREFUL)
	for tick: int in 60 * 60 * minutes:
		if sim.journey.is_done(number) or sim.state != MineSim.State.PLAYING:
			break
		sim.air = sim.gear.air_ticks
		bot.decide(sim)
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
	return sim.journey.is_done(number)


func test_wheels_move_the_water_and_the_buoy_with_it() -> void:
	var sim: MineSim = _mine(NatureTable.DROWNED)
	var way: JourneyLocks = sim.journey
	_hang(sim, 0, Vector2i(4, 3))
	var before: int = way.surface(0)
	_press(sim, Vector2i.LEFT, 120)
	assert_int(way.surface(0)).is_less(before)
	assert_int(way.buoy_at(0).y).is_equal(way.surface(0))
	assert_vector(sim.cell).is_equal(way.places[0] + Vector2i(4, 3))
	assert_int(sim.tally.get(Journey.OWN, 0)).is_greater(100)


func test_what_leaves_one_twin_is_in_the_other() -> void:
	var sim: MineSim = _mine(NatureTable.DROWNED)
	var way: JourneyLocks = sim.journey
	_hang(sim, 1, Vector2i(2, 3))
	var both: float = way.levels[1] + way.levels[2]
	_press(sim, Vector2i.LEFT, 90)
	assert_float(way.levels[1]).is_greater(way.levels[2])
	assert_float(way.levels[1] + way.levels[2]).is_equal_approx(both, 0.01)


func test_the_brake_holds_the_tide_for_a_moment() -> void:
	var sim: MineSim = _mine(NatureTable.DROWNED)
	var way: JourneyLocks = sim.journey
	_hang(sim, 2, Vector2i(4, 3))
	_press(sim, Vector2i.ZERO, 60)
	var moved: float = way.levels[3]
	_press(sim, Vector2i.ZERO, 120)
	assert_float(way.levels[3]).is_not_equal(moved)
	_press(sim, Vector2i.LEFT, 2)
	moved = way.levels[3]
	_press(sim, Vector2i.ZERO, 120)
	assert_float(way.levels[3]).is_equal(moved)


func test_an_empty_bag_floats_and_a_full_one_sinks() -> void:
	var sim: MineSim = _mine(NatureTable.DROWNED)
	var way: JourneyLocks = sim.journey
	_hang(sim, 0, Vector2i(5, 9))
	way.levels[0] = 10.0
	_press(sim, Vector2i.ZERO, 200)
	assert_int(sim.cell.y).is_less(way.places[0].y + 9)
	sim.cargo[1] = sim.gear.bag_size
	var row: int = sim.cell.y
	_press(sim, Vector2i.ZERO, 120)
	assert_int(sim.cell.y).is_greater(row)


func test_a_full_lock_takes_no_more_and_a_gate_wants_level_water() -> void:
	var sim: MineSim = _mine(NatureTable.DROWNED)
	var way: JourneyLocks = sim.journey
	_hang(sim, HALL, Vector2i(1, 3))
	way.levels[5] = JourneyLocks.full(5)
	_press(sim, Vector2i.LEFT, 60)
	assert_float(way.levels[4]).is_equal(4.0)
	way.levels[5] = 0.0
	_press(sim, Vector2i.LEFT, 400)
	assert_int(way.barge).is_equal(1)
	assert_bool(way.is_done(HALL)).is_false()


func test_the_bot_goes_through_every_place_of_the_drowned_mine() -> void:
	for number: int in 4:
		var sim: MineSim = _mine(NatureTable.DROWNED)
		_hang(sim, number, Vector2i(Journey.SHAFT - sim.journey.places[number].x, 1))
		assert_bool(_play(sim, number, 4)).is_true()


func test_the_heart_tugs_unless_he_holds_it() -> void:
	for holds: bool in [true, false]:
		var sim: MineSim = _mine(NatureTable.DROWNED)
		sim.heart = HeartRule.of(sim)
		assert_bool(sim.heart is HeartTowing).is_true()
		var heart: HeartTowing = sim.heart
		heart.snags.past = HeartSnags.MANY
		sim.carries_heart = true
		for tick: int in HeartTowing.EVERY - 1:
			heart.tick(sim)
		assert_bool(heart.is_tugging()).is_true()
		heart.tow(sim, holds)
		heart.tick(sim)
		if holds:
			assert_float(sim.tension).is_equal(0.0)
		else:
			assert_float(sim.tension).is_greater(0.1)


func test_a_lane_like_him_throws_him_down_and_the_other_draws_him_up() -> void:
	var sim: MineSim = _mine(NatureTable.IRON)
	var way: JourneyPoles = sim.journey
	assert_int(way.way_of(0, 0)).is_equal(1)
	assert_int(way.way_of(0, 1)).is_equal(-1)
	_hang(sim, 0, Vector2i(4, 3))
	_press(sim, Vector2i.DOWN, 90)
	assert_int(sim.cell.y).is_greater(way.places[0].y + 11)
	assert_int(way.open_in(0)).is_equal(1)
	_hang(sim, 0, Vector2i(12, 3))
	_press(sim, Vector2i.DOWN, 90)
	assert_int(sim.cell.y).is_less(way.places[0].y + 6)


func test_a_clamp_opens_wherever_in_the_lane_he_is() -> void:
	for column: int in [3, 4, 5]:
		var sim: MineSim = _mine(NatureTable.IRON)
		var way: JourneyPoles = sim.journey
		_hang(sim, 0, Vector2i(column, 3))
		_press(sim, Vector2i.DOWN, 90)
		assert_int(way.open_in(0)).is_equal(1)


func test_the_anvil_turns_his_pole() -> void:
	var sim: MineSim = _mine(NatureTable.IRON)
	var way: JourneyPoles = sim.journey
	_hang(sim, 0, Vector2i(8, 3))
	_press(sim, Vector2i.DOWN, 2)
	assert_int(way.pole).is_equal(-1)
	assert_int(way.way_of(0, 0)).is_equal(-1)
	_press(sim, Vector2i.ZERO, JourneyPoles.STRIKE)
	_press(sim, Vector2i.DOWN, 1)
	assert_int(way.pole).is_equal(1)


func test_the_bot_goes_through_every_place_of_the_iron_mine() -> void:
	for number: int in 4:
		var sim: MineSim = _mine(NatureTable.IRON)
		_hang(sim, number, Vector2i(Journey.SHAFT - sim.journey.places[number].x, 2))
		assert_bool(_play(sim, number, 4)).is_true()


func test_the_magnet_takes_the_heart_once_and_gives_it_back() -> void:
	var sim: MineSim = _mine(NatureTable.IRON)
	var way: JourneyPoles = sim.journey
	_hang(sim, HALL, Vector2i(13, 8))
	way.crane.left = 0
	way.done[HALL] = 1
	sim.heart = HeartRule.of(sim)
	sim.carries_heart = true
	_press(sim, Vector2i.ZERO, 2)
	assert_bool(sim.carries_heart).is_false()
	assert_int(way.crane.load).is_equal(JourneyCrane.Load.HEART)
	var bot: MineBot = MineBot.of(MineBot.Style.CAREFUL)
	for tick: int in 60 * 90:
		if sim.carries_heart:
			break
		sim.air = sim.gear.air_ticks
		bot.decide(sim)
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
	assert_bool(sim.carries_heart).is_true()
	_press(sim, Vector2i.ZERO, 5)
	assert_bool(sim.carries_heart).is_true()


func test_both_mines_are_saved_in_the_middle_of_it() -> void:
	var sim: MineSim = _mine(NatureTable.DROWNED)
	var locks: JourneyLocks = sim.journey
	locks.levels[0] = 6.5
	locks.barge = 2
	locks.filled = PackedInt32Array([1410, 1500])
	locks.buoys[3] = 6
	var again: JourneyLocks = MineSnapshot.restore(MineSnapshot.save(sim)).journey
	assert_float(again.levels[0]).is_equal_approx(6.5, 0.001)
	assert_int(again.barge).is_equal(2)
	assert_array(Array(again.filled)).is_equal([1410, 1500])
	assert_int(again.buoys[3]).is_equal(6)
	sim = _mine(NatureTable.IRON)
	var poles: JourneyPoles = sim.journey
	poles.pole = -1
	poles.crane.left = 1
	poles.crane.snatched = true
	var back: JourneyPoles = MineSnapshot.restore(MineSnapshot.save(sim)).journey
	assert_int(back.pole).is_equal(-1)
	assert_int(back.crane.left).is_equal(1)
	assert_bool(back.crane.snatched).is_true()


func test_every_place_has_its_pictures() -> void:
	for nature: int in [NatureTable.DROWNED, NatureTable.IRON]:
		var way: Journey = _mine(nature).journey
		var painted: Array[Image] = JourneyArt.paint(nature)
		for number: int in way.count():
			var size: Vector2i = way.area(number).size * JourneyArt.TILE
			assert_vector(painted[number].get_size()).is_equal(size)
