extends GdUnitTestSuite
## MineRigging, FixedLine and RigHands: lines the miner ties off and leaves in the mine.

const X: int = MineWorld.SHAFT_X
const DOWN: Vector2i = Vector2i.DOWN


func test_two_presses_leave_a_line_that_costs_its_length() -> void:
	var sim: MineSim = RigBench.bent()
	var out: float = sim.cable_used()
	var irons: int = sim.pitons_left
	RigBench.press(sim, 2)
	assert_int(sim.rigging.lines.size()).is_equal(1)
	assert_int(sim.pitons_left).is_equal(irons - 1)
	assert_float(sim.cable_used()).is_equal_approx(out, 0.01)
	assert_float(sim.rope.length()).is_equal(0.0)
	assert_bool(sim.rigging.rides(sim)).is_true()
	var way: Array[Vector2i] = sim.rigging.lines[0].way
	assert_vector(way[0]).is_equal(sim.anchor)
	assert_vector(way[-1]).is_equal(sim.cell)
	assert_int(sim.rigging.steps_home(sim.cell)).is_equal(way.size() - 1)


func test_the_way_along_it_takes_no_cable_and_the_way_off_it_does() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	var out: float = sim.cable_used()
	RigBench.reel(sim, 4)
	assert_float(sim.cable_used()).is_equal_approx(out, 0.01)
	RigBench.go(sim, Vector2i.LEFT, 3)
	assert_float(sim.cable_used()).is_equal_approx(out + 3.0, 0.01)
	assert_vector(MineRigging.ring(sim)).is_equal(sim.cell + Vector2i.RIGHT * 3)


func test_he_is_pulled_up_a_bent_line_faster_than_a_bent_cable() -> void:
	var loose: MineSim = RigBench.bent()
	var tied: MineSim = RigBench.bent()
	RigBench.press(tied, 2)
	assert_int(RigBench.reel(tied, 14)).is_less(RigBench.reel(loose, 14))
	assert_bool(tied.cell.y < loose.cell.y + 4).is_true()


func test_the_ring_stays_on_the_line_all_the_way_up() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim)
	RigBench.press(sim)
	var clipped: int = 0
	for tick: int in 900:
		sim.step(Vector2i.ZERO, not sim.at_base(), false, false)
		for event: Vector4i in sim.events:
			if event.x == MineSim.Ev.RIG and event.w == MineRigging.Sign.CLIPPED:
				clipped += 1
	assert_bool(sim.at_base()).is_true()
	assert_int(clipped).is_equal(0)


func test_he_slides_down_at_double_speed() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	RigBench.reel(sim, 30)
	assert_bool(sim.at_base()).is_true()
	var ticks: int = sim.ticks
	RigBench.go(sim, DOWN, 8)
	assert_int(sim.ticks - ticks).is_less(sim.gear.walk_ticks * 8 * 3 / 4)
	assert_bool(sim.rigging.rides(sim)).is_true()


func test_a_held_key_follows_the_line_round_its_corners() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	var hitch: Vector2i = sim.cell
	RigBench.reel(sim, 30)
	sim.rigging.follows = true
	for tick: int in 200:
		sim.step(DOWN, false, false, false)
		if sim.cell == hitch and sim.move_left == 0:
			break
	assert_vector(sim.cell).is_equal(hitch)


func test_without_a_slide_a_corner_of_the_line_is_dug_like_any_rock() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	RigBench.reel(sim, 30)
	sim.rigging.follows = true
	RigBench.go(sim, DOWN, 8)
	var corner: Vector2i = sim.cell
	sim.step(Vector2i.ZERO, false, false, false)
	RigBench.go(sim, DOWN, 1)
	assert_vector(sim.cell).is_equal(corner + DOWN)


func test_untying_gives_back_iron_cable_and_bends() -> void:
	var sim: MineSim = RigBench.bent()
	var irons: int = sim.pitons_left
	var bends: int = sim.rope.total_corners()
	var out: float = sim.cable_used()
	RigBench.press(sim, 2)
	RigBench.press(sim, 1)
	assert_bool(sim.rigging.is_empty()).is_true()
	assert_int(sim.pitons_left).is_equal(irons)
	assert_int(sim.rope.total_corners()).is_equal(bends)
	assert_float(sim.cable_used()).is_equal_approx(out, 0.01)


func test_a_line_hangs_from_the_ring_of_another_and_holds_it() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	var hitch: Vector2i = sim.cell
	RigBench.reel(sim, 3)
	RigBench.go(sim, Vector2i.LEFT, 5)
	RigBench.press(sim, 2)
	assert_int(sim.rigging.lines.size()).is_equal(2)
	assert_object(sim.rigging.lines[1].parent).is_same(sim.rigging.lines[0])
	assert_int(sim.rigging.steps_home(sim.cell)).is_equal(
		sim.rigging.step_at(MineRigging.ring(sim) + Vector2i.RIGHT * 5) + 5
	)
	RigBench.go(sim, Vector2i.RIGHT, 5)
	while sim.cell != hitch:
		RigBench.go(sim, DOWN, 1)
	RigBench.press(sim, 1)
	assert_int(sim.rigging.lines.size()).is_equal(2)


func test_everything_is_pulled_in_at_the_winch_with_two_presses() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	RigBench.reel(sim, 30)
	assert_float(sim.cable_used()).is_greater(10.0)
	RigBench.press(sim, 1)
	assert_int(sim.rigging.lines.size()).is_equal(1)
	RigBench.press(sim, 1)
	assert_int(sim.rigging.lines.size()).is_equal(0)
	assert_float(sim.cable_used()).is_less(1.0)
	assert_int(sim.pitons_left).is_equal(sim.gear.pitons)


func test_a_line_nobody_uses_comes_in_after_two_trips() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	RigBench.reel(sim, 3)
	RigBench.go(sim, Vector2i.LEFT, 5)
	RigBench.press(sim, 2)
	RigBench.reel(sim, 30)
	assert_int(sim.rigging.lines.size()).is_equal(2)
	# Trips on the first line, none on the one that hangs from it. The reeling in was one too.
	for trip: int in 3:
		RigHands.wind_in(sim)
		sim.rigging.lines[0].use()
	assert_int(sim.rigging.lines.size()).is_equal(1)
	assert_bool(sim.rigging.lines[0].parent == null).is_true()
	assert_int(sim.pitons_left).is_equal(sim.gear.pitons - 1)


func test_a_drum_that_is_tied_off_to_the_end_comes_free_by_itself() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	RigBench.reel(sim, 3)
	RigBench.go(sim, Vector2i.LEFT, 5)
	RigBench.press(sim, 2)
	RigBench.reel(sim, 30)
	sim.gear.cable_length = sim.rigging.tied() + 1.0
	assert_int(sim.rigging.lines.size()).is_equal(2)
	for trip: int in 4:
		RigBench.go(sim, Vector2i.DOWN, 1)
		RigBench.reel(sim, 1)
		assert_bool(sim.at_base()).is_true()
	assert_int(sim.rigging.lines.size()).is_equal(1)


func test_a_restock_does_not_hand_out_the_irons_of_a_line_again() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	RigBench.reel(sim, 30)
	assert_int(sim.pitons_left).is_equal(sim.gear.pitons - 1)


func test_a_line_pulls_straight_where_the_rock_is_dug_away() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	RigBench.reel(sim, 30)
	var long: float = sim.rigging.lines[0].length
	for x: int in range(X, X + 5):
		for y: int in range(0, 15):
			if sim.world.is_solid(x, y):
				sim.break_tile(Vector2i(x, y), false)
	assert_float(sim.rigging.lines[0].length).is_less(long)
	assert_int(sim.rigging.lines[0].bends.size()).is_equal(0)


func test_the_ring_in_the_middle_keeps_a_line_where_it_is() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	RigBench.reel(sim, 8)
	assert_vector(sim.cell).is_equal(Vector2i(X + 2, 7))
	for x: int in range(X, X + 5):
		for y: int in range(0, 15):
			if sim.world.is_solid(x, y):
				sim.break_tile(Vector2i(x, y), false)
	assert_bool(sim.rigging.rides(sim)).is_true()
	assert_int(sim.rigging.steps_home(sim.cell)).is_greater(0)
	RigBench.reel(sim, 30)
	assert_bool(sim.at_base()).is_true()


func test_reaching_a_line_after_a_cut_gives_the_cable_back() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	RigBench.reel(sim, 3)
	RigBench.go(sim, Vector2i.LEFT, 4)
	sim.cut_cable(sim.cell)
	assert_bool(sim.cable_cut).is_true()
	RigBench.go(sim, Vector2i.RIGHT, 4)
	assert_bool(sim.cable_cut).is_false()
	assert_bool(sim.rigging.rides(sim)).is_true()


func test_nobody_can_reach_farther_with_lines_than_without() -> void:
	var rows: Array[int] = []
	for presses: int in [0, 2]:
		var sim: MineSim = RigBench.sim_in()
		for turn: int in 6:
			RigBench.go(sim, DOWN, 12)
			RigBench.press(sim, presses)
		for tick: int in 4000:
			sim.air = float(sim.gear.air_ticks)
			sim.step(DOWN, false, false, false)
			assert_float(sim.cable_used()).is_less_equal(MineCable.limit(sim) + 0.01)
			if sim.anchor != MineSim.ANCHOR:
				break
		rows.append(sim.depth())
	assert_int(rows[1]).is_less_equal(rows[0])


func test_there_is_always_a_way_home_and_the_drum_is_whole_there() -> void:
	var rng: SimRng = SimRng.new(5)
	for round: int in 6:
		var sim: MineSim = RigBench.sim_in(Tiles.DIRT, round, 3)
		for turn: int in 30:
			sim.air = float(sim.gear.air_ticks)
			RigBench.go(sim, MineSim.DIRS[rng.pick_index(3)], rng.range_int(1, 6))
			if rng.chance(0.5):
				RigBench.press(sim, 2)
		for tick: int in 20000:
			sim.air = float(sim.gear.air_ticks)
			sim.step(Vector2i.ZERO, true, false, false)
			if sim.at_base():
				break
		var where: String = str(sim.state, sim.cell, sim.rope.points, sim.rigging.save())
		assert_bool(sim.at_base()).override_failure_message(where).is_true()
		for tick: int in 60:
			sim.step(Vector2i.ZERO, false, false, false)
		RigBench.press(sim, 2)
		assert_float(sim.cable_used()).is_less(2.0)
		assert_int(sim.pitons_left).is_equal(sim.gear.pitons)


func test_the_heart_takes_the_whole_way_as_one_cable() -> void:
	var sim: MineSim = RigBench.bent()
	var bends: int = sim.rope.total_corners()
	RigBench.press(sim, 2)
	RigBench.go(sim, DOWN, 3)
	assert_bool(MineHeart.take(sim)).is_true()
	assert_bool(sim.rigging.is_empty()).is_true()
	assert_vector(sim.rope.points[0]).is_equal(CableRope.center(sim.anchor))
	assert_int(sim.rope.total_corners()).is_equal(bends)
	assert_vector(sim.rope.end_cell()).is_equal(sim.cell)


func test_nothing_happens_without_the_irons() -> void:
	var sim: MineSim = RigBench.bent(Tiles.STONE, CableTable.LINE, 0)
	RigBench.press(sim, 3)
	assert_int(sim.rigging.lines.size()).is_equal(0)
	assert_int(sim.rope.piton_count()).is_equal(1)


func test_the_net_is_saved_with_the_mine() -> void:
	var sim: MineSim = RigBench.bent(Tiles.DIRT, CableTable.LINE, 3)
	RigBench.press(sim, 2)
	RigBench.go(sim, Vector2i.LEFT, 5)
	RigBench.press(sim, 2)
	sim.cargo[0] = 9
	RigBench.press(sim, 1)
	assert_bool(sim.rigging.lines[1].has_weight()).is_true()
	RigBench.go(sim, DOWN, 2)
	var text: String = JSON.stringify(MineSnapshot.save(sim))
	var data: Dictionary = JSON.parse_string(text)
	var copy: MineSim = MineSnapshot.restore(data)
	assert_int(copy.rigging.lines.size()).is_equal(2)
	assert_object(copy.rigging.lines[1].parent).is_same(copy.rigging.lines[0])
	assert_float(copy.cable_used()).is_equal_approx(sim.cable_used(), 0.01)
	assert_int(copy.rigging.steps_home(copy.rigging.lines[1].hitch())).is_equal(
		sim.rigging.steps_home(sim.rigging.lines[1].hitch())
	)
	for tick: int in 300:
		sim.step(Vector2i.ZERO, true, false, false)
		copy.step(Vector2i.ZERO, true, false, false)
	assert_vector(copy.cell).is_equal(sim.cell)


func test_a_broken_net_is_left_out_of_a_save() -> void:
	var sim: MineSim = RigBench.bent()
	RigBench.press(sim, 2)
	RigBench.go(sim, DOWN, 3)
	var data: Dictionary = MineSnapshot.save(sim)
	var net: Dictionary = data["rigging"]
	net["lines"] = [{"root": [15, -1], "way": [15, -1, 15, 3], "irons": [15, 3]}]
	var copy: MineSim = MineSnapshot.restore(data)
	assert_int(copy.rigging.lines.size()).is_equal(0)
	assert_bool(copy.cable_cut).is_true()


func test_a_level_of_the_rigging_is_kept_in_the_profile() -> void:
	var profile: Profile = Profile.from_dict({"levels": {"rig": 9, "cable": 2}})
	assert_int(RigTable.level_of(profile.levels)).is_equal(RigTable.LAST)
	assert_int(Profile.from_dict({}).loadout().rig).is_equal(0)
