extends GdUnitTestSuite
## Another try at a mine he lost: what he solved there is still open (JourneyTries).


func _mine(profile: Profile, nature: int, world_seed: int = 5) -> MineSim:
	profile.hearts = maxi(profile.hearts, 1)
	profile.levels = {"cable": 5, "drill": 4}
	var world: MineWorld = MineWorld.generate_career(world_seed, nature)
	var sim: MineSim = MineSim.new(world_seed, profile.levels, world)
	sim.goal_layer = DemoRules.LAST_LAYER
	GreatWinch.open(profile, sim)
	sim.offer.clear()
	return sim


func _lost(profile: Profile, nature: int, solved: int) -> void:
	var sim: MineSim = _mine(profile, nature)
	for number: int in solved:
		sim.journey.done[number] = 1
	sim.state = MineSim.State.LOST
	GreatWinch.close(profile, sim)


func test_what_he_solved_is_open_on_the_next_try() -> void:
	for nature: int in range(1, NatureTable.COUNT):
		var profile: Profile = Profile.new()
		_lost(profile, nature, 2)
		profile = Profile.from_dict(profile.to_dict())
		var sim: MineSim = _mine(profile, nature, 6)
		assert_array(Array(sim.journey.done)).is_equal([1, 1, 0, 0])
		for number: int in 2:
			for cell: Vector2i in sim.journey.marked(number, "d"):
				assert_bool(sim.world.is_solid(cell.x, cell.y)).is_false()
		# Another kind of mine knows nothing of it.
		var other: int = nature % (NatureTable.COUNT - 1) + 1
		assert_array(Array(_mine(profile, other).journey.done)).is_equal([0, 0, 0, 0])


func test_the_last_hall_is_never_open() -> void:
	var profile: Profile = Profile.new()
	_lost(profile, NatureTable.DROWNED, 4)
	assert_array(Array(_mine(profile, NatureTable.DROWNED).journey.done)).is_equal([1, 1, 1, 0])


func test_all_of_it_is_shut_again_once_the_heart_is_up() -> void:
	var profile: Profile = Profile.new()
	_lost(profile, NatureTable.IRON, 3)
	var sim: MineSim = _mine(profile, NatureTable.IRON)
	sim.state = MineSim.State.WON
	GreatWinch.close(profile, sim)
	assert_array(Array(_mine(profile, NatureTable.IRON).journey.done)).is_equal([0, 0, 0, 0])


func test_it_is_said_once_when_he_comes_there() -> void:
	var profile: Profile = Profile.new()
	_lost(profile, NatureTable.HOLLOW, 1)
	var sim: MineSim = _mine(profile, NatureTable.HOLLOW)
	var said: int = 0
	sim.cell = Vector2i(Journey.SHAFT, sim.journey.area(0).position.y + 2)
	MineCable.restring(sim, sim.anchor)
	for tick: int in 3:
		sim.events.clear()
		sim.step(Vector2i.ZERO, true, false, false)
		for event: Vector4i in sim.events:
			if event.x == MineSim.Ev.JOURNEY and event.w == Journey.Sign.STILL_OPEN:
				said += 1
	assert_int(said).is_equal(1)
