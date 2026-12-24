extends GdUnitTestSuite
## Bots that play badly on purpose, and when they have had enough.


func test_every_kind_plays_and_ends() -> void:
	assert_int(PoorMiner.IDS.size()).is_equal(PoorMiner.Kind.size())
	for kind: int in PoorMiner.Kind.size():
		var career: PoorCareer = PoorCareer.of_kind(kind as PoorMiner.Kind)
		career.run(5, 60 * 60 * 3)
		assert_int(career.total_ticks).is_greater(60 * 30)
		assert_int(career.profile.best_depth).is_greater(3)


func test_the_same_seed_is_the_same_player() -> void:
	var depths: Array[int] = []
	for turn: int in 2:
		var career: PoorCareer = PoorCareer.of_kind(PoorMiner.Kind.AIMLESS)
		career.run(8, 60 * 60 * 2)
		depths.append(career.total_ticks + career.profile.total_sold)
	assert_int(depths[0]).is_equal(depths[1])


func test_blow_after_blow_makes_somebody_quit() -> void:
	var career: PoorCareer = PoorCareer.of_kind(PoorMiner.Kind.SLOW)
	var sim: MineSim = MineSim.new(1)
	var blow: Vector4i = Vector4i(MineSim.Ev.BLACKOUT, 0, 0, 0)
	for turn: int in 3:
		career._on_event(sim, blow)
	assert_bool(career.has_enough()).is_false()
	# Something new makes up for a part of it, then it is too much.
	career._on_event(sim, Vector4i(MineSim.Ev.LAYER, 0, 0, 2))
	career._on_event(sim, blow)
	assert_bool(career.has_enough()).is_false()
	career._on_event(sim, blow)
	assert_int(career.quit).is_equal(PoorCareer.Quit.ANGRY)
	assert_int(career.blows["blackout"]).is_equal(5)


func test_who_does_not_know_what_to_do_leaves() -> void:
	var career: PoorCareer = PoorCareer.of_kind(PoorMiner.Kind.DEAF)
	var sim: MineSim = MineSim.new(1)
	sim.cell = Vector2i(MineWorld.SHAFT_X, 9)
	for tick: int in PoorCareer.LOST_TICKS + 5:
		sim.ticks += 1
		career._watch(sim)
	assert_int(career.quit).is_equal(PoorCareer.Quit.LOST)
	assert_int(career.quit_layer).is_equal(1)
