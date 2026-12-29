extends GdUnitTestSuite
## What is different below the third layer of a mine with a heart of its own (TwistRules.at_winch),
## and the mark on the dial that warns in time (MineHeart.edge).


func _mine(nature: int, had: int = 0) -> MineSim:
	var profile: Profile = Profile.new()
	profile.hearts = 1
	profile.levels = {"cable": 4, "drill": 4}
	profile.twists = had
	var world: MineWorld = MineWorld.generate_career(7, nature)
	var sim: MineSim = MineSim.new(7, profile.levels, world)
	sim.goal_layer = DemoRules.LAST_LAYER
	GreatWinch.open(profile, sim)
	sim.offer.clear()
	return sim


func test_two_that_go_with_the_mine_are_laid_out_at_its_third_layer() -> void:
	for nature: int in range(1, NatureTable.COUNT):
		var sim: MineSim = _mine(nature)
		TwistRules.at_winch(sim)
		assert_array(Array(sim.offer)).is_empty()
		sim.anchor = MineWorld.STATION
		TwistRules.at_winch(sim)
		assert_int(sim.offer.size()).is_equal(2)
		assert_int(sim.offer[0]).is_equal(TwistTable.OF_MINE[nature])
		for twist: int in sim.offer:
			assert_bool(TwistTable.is_valid(twist)).is_true()
			assert_bool(TwistTable.never[nature].has(twist)).is_false()
		# Once in a mine.
		sim.offer.clear()
		TwistRules.at_winch(sim)
		assert_array(Array(sim.offer)).is_empty()


func test_it_is_gone_at_the_next_winch() -> void:
	var sim: MineSim = _mine(NatureTable.HOLLOW)
	sim.anchor = MineWorld.STATION
	TwistRules.at_winch(sim)
	sim.offer.clear()
	TwistRules.take(sim, TwistTable.THREAD)
	TwistRules.at_winch(sim)
	assert_int(TwistRules.taken(sim)).is_equal(TwistTable.THREAD)
	var long: float = sim.gear.cable_length
	sim.anchor = MineWorld.DEEP_STATION
	TwistRules.at_winch(sim)
	assert_int(TwistRules.taken(sim)).is_equal(-1)
	assert_float(sim.gear.cable_length).is_less(long)


func test_a_mine_he_knows_is_different_under_every_winch_but_the_last() -> void:
	var profile: Profile = Profile.new()
	profile.hearts = 1
	GreatWinch.close(profile, _mine(NatureTable.HOLLOW))
	assert_int(Profile.from_dict(profile.to_dict()).mines_seen).is_equal(profile.mines_seen)
	var world: MineWorld = MineWorld.generate_career(8, NatureTable.HOLLOW)
	var sim: MineSim = MineSim.new(8, profile.levels, world)
	sim.goal_layer = DemoRules.LAST_LAYER
	GreatWinch.open(profile, sim)
	for winch: Vector2i in [MineWorld.LANDING, MineWorld.STATION, MineWorld.DEEP_STATION]:
		sim.offer.clear()
		sim.anchor = winch
		TwistRules.at_winch(sim)
		assert_int(TwistRules.taken(sim)).is_equal(-1)
		assert_int(sim.offer.size()).is_equal(2)
		TwistRules.take(sim, sim.offer[0])
	sim.offer.clear()
	sim.anchor = MineWorld.HEART_STATION
	TwistRules.at_winch(sim)
	assert_array(Array(sim.offer)).is_empty()
	assert_int(TwistRules.taken(sim)).is_equal(-1)


func test_those_he_never_had_come_first_and_the_profile_keeps_them() -> void:
	var known: int = TwistTable.OF_MINE[NatureTable.HOLLOW]
	var had: int = 1 << (known - TwistTable.FIRST)
	var sim: MineSim = _mine(NatureTable.HOLLOW, had)
	sim.anchor = MineWorld.STATION
	TwistRules.at_winch(sim)
	assert_bool(sim.offer.has(known)).is_false()
	TwistRules.take(sim, sim.offer[0])
	var profile: Profile = Profile.new()
	GreatWinch.close(profile, sim)
	assert_bool(TwistRules.has_had(profile.twists, known)).is_true()
	assert_bool(TwistRules.has_had(profile.twists, sim.offer[0])).is_true()
	assert_int(Profile.from_dict(profile.to_dict()).twists).is_equal(profile.twists)
	assert_int(Profile.from_dict({}).twists).is_equal(0)


func test_a_common_mine_and_the_demo_have_none() -> void:
	var sim: MineSim = MineSim.new(7, {}, MineWorld.generate_career(7, NatureTable.PLAIN))
	sim.anchor = MineWorld.STATION
	TwistRules.at_winch(sim)
	assert_array(Array(sim.offer)).is_empty()


func test_the_dial_warns_before_the_pull_he_does_not_stand() -> void:
	var sim: MineSim = _mine(NatureTable.HOLLOW)
	sim.cell = sim.heart_home
	sim.heart = HeartRule.new()
	assert_float(MineHeart.edge(sim)).is_equal_approx(MineHeart.STRAIN_WARN, 0.3)
	for nature: int in NatureTable.COUNT:
		var mine: MineSim = _mine(nature) if nature > 0 else _mine(NatureTable.HOLLOW)
		mine.cell = mine.heart_home
		mine.heart = HeartRule.of(mine)
		var warns: float = MineHeart.edge(mine)
		assert_float(warns).is_between(MineHeart.WARN_LEAST, MineHeart.STRAIN_WARN)


## The gate over the next hall is too hard for what the sticks leave of his drill, and no stick
## opens it.
func test_the_sticks_do_not_shut_the_doors_of_the_mine() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING)
	for kind: int in [Tiles.SEAL, Tiles.GATE, Tiles.BASALT]:
		assert_int(MineDig.strength(sim, kind)).is_greater(0)
	var before: int = MineDig.strength(sim, Tiles.GATE)
	TwistRules.take(sim, TwistTable.POWDER)
	assert_int(MineDig.strength(sim, Tiles.GATE)).is_between(1, before)
	assert_int(MineDig.strength(sim, Tiles.BASALT)).is_less(sim.gear.drill_power + 1)
