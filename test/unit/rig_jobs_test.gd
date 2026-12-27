extends GdUnitTestSuite
## The two jobs of the board that ask for a fixed line: RigJobs with JobRules and RigLoads.


## He stands at the end of a way with bends, with a slip of this kind for this place.
func _with(kind: int, rig: int = RigTable.HOIST) -> MineSim:
	var sim: MineSim = RigBench.bent(Tiles.STONE, CableTable.LINE, rig)
	var slip: JobSlip = JobSlip.new()
	slip.kind = kind
	slip.layer = 2
	slip.pay = 100
	slip.need = JobTable.need(kind)
	slip.spot = sim.cell
	sim.board.slips.append(slip)
	sim.board.taken = 0
	sim.board.built = true
	if kind == JobTable.Kind.LUMP:
		var pile: PackedInt32Array = RigLoads.pieces([])
		pile[0] = LodeTable.SMALL
		sim.rigging.lodes.put(sim.cell, pile, 0, slip.pay)
	return sim


func _wait(sim: MineSim, ticks: int) -> void:
	for tick: int in ticks:
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.ZERO, false, false, false)


func _is_due(kind: int, cable: int, rig: int, tied: int = 1, found: int = 0) -> bool:
	var sim: MineSim = RigBench.sim_in(Tiles.STONE, cable, rig)
	sim.count("rig_tied", tied)
	sim.count("rig_old", found)
	return JobRules.is_due(sim, kind)


func test_they_are_only_for_somebody_who_has_the_irons() -> void:
	for kind: int in [JobTable.Kind.LUMP, JobTable.Kind.ROPE]:
		assert_bool(_is_due(kind, CableTable.LINE, 0)).is_false()
		assert_bool(_is_due(kind, CableTable.LINE, 2)).is_true()
		assert_bool(_is_due(kind, CableTable.GLASS, 2)).is_false()
	assert_bool(_is_due(JobTable.Kind.ROPE, CableTable.LINE, 1)).is_false()


func test_who_leaves_lines_alone_gets_slips_he_can_do() -> void:
	for kind: int in [JobTable.Kind.LUMP, JobTable.Kind.ROPE]:
		assert_bool(_is_due(kind, CableTable.LINE, 2, 0)).is_false()
		# The old line he found is not one of his.
		assert_bool(_is_due(kind, CableTable.LINE, 2, 1, 1)).is_false()
		assert_bool(_is_due(kind, CableTable.LINE, 2, 2, 1)).is_true()


func test_bends_that_are_tied_off_still_count() -> void:
	var sim: MineSim = RigBench.bent(Tiles.STONE, CableTable.LINE, RigTable.HOIST)
	var before: int = JobRules.bends(sim)
	assert_int(before).is_greater_equal(2)
	RigBench.press(sim, 2)
	assert_int(sim.rope.total_corners()).is_equal(0)
	assert_int(JobRules.bends(sim)).is_equal(before)


func test_the_marked_lump_waits_at_a_bend_until_the_line_is_through() -> void:
	var sim: MineSim = _with(JobTable.Kind.LUMP)
	RigBench.press(sim, 2)
	var bag: RigLoads.Load = sim.rigging.loads.all[0]
	assert_int(bag.prize).is_equal(100)
	assert_int(bag.line.bends.size()).is_greater(0)
	assert_bool(JobRules.is_due(sim, JobTable.Kind.LUMP)).is_false()
	var stood: int = 0
	for tick: int in 9000:
		if sim.board.slips[0].is_done():
			break
		stood += 1 if RigJobs.hangs_still(sim) else 0
		_wait(sim, 1)
	assert_int(stood).is_greater(RigTable.SAW_TICKS)
	assert_int(sim.tally.get("rig_sawn", 0)).is_greater(0)
	assert_bool(sim.board.slips[0].is_done()).is_true()


func test_a_weight_takes_it_past_every_bend() -> void:
	var sim: MineSim = _with(JobTable.Kind.LUMP, RigTable.WEIGHT)
	RigBench.press(sim, 2)
	sim.cargo[0] = RigTable.WEIGHT_PIECES
	RigBench.press(sim)
	var bag: RigLoads.Load = sim.rigging.loads.all[0]
	assert_bool(bag.line.has_weight()).is_true()
	assert_bool(RigJobs.is_held(sim, bag, 1000, 0)).is_false()
	assert_bool(RigJobs.hangs_still(sim)).is_false()


func test_rock_no_cable_saws_holds_it_half_a_minute() -> void:
	var sim: MineSim = _with(JobTable.Kind.LUMP)
	RigBench.press(sim, 2)
	var line: FixedLine = sim.rigging.lines[0]
	for at: int in line.points:
		var tile: Vector2i = line.rope.corner_tile(at)
		sim.world.set_tile(tile.x, tile.y, Tiles.BEDROCK)
	_wait(sim, 9000)
	assert_int(sim.tally.get("rig_sawn", 0)).is_equal(0)
	assert_bool(sim.board.slips[0].is_done()).is_true()


func test_it_is_paid_when_it_comes_up_also_after_the_trip() -> void:
	var sim: MineSim = _with(JobTable.Kind.LUMP)
	RigBench.press(sim, 2)
	JobRules.settle(sim)
	sim.board.clear()
	assert_int(sim.tales.purse).is_equal(0)
	assert_int(sim.board.last).is_equal(JobTable.NONE)
	_wait(sim, 9000)
	assert_int(sim.tales.purse).is_equal(100)
	assert_int(sim.board.last).is_equal(JobTable.Kind.LUMP)
	assert_bool(JobRules.is_due(sim, JobTable.Kind.LUMP)).is_true()


func test_winding_the_line_in_does_not_bring_it_up() -> void:
	var sim: MineSim = _with(JobTable.Kind.LUMP)
	RigBench.press(sim, 2)
	sim.rigging.loads.come_home(sim, true)
	assert_int(sim.rigging.loads.all.size()).is_equal(0)
	assert_int(sim.rigging.lodes.lumps.size()).is_equal(1)
	assert_int(sim.rigging.lodes.lumps[0].prize).is_equal(100)
	# Left lying it is a lump like any other, and the job is over.
	JobRules.settle(sim)
	assert_int(sim.rigging.lodes.lumps[0].prize).is_equal(0)
	assert_bool(sim.board.last_won).is_false()
	assert_int(sim.board.last).is_equal(JobTable.Kind.LUMP)


func test_a_bag_from_the_mark_and_none_from_elsewhere() -> void:
	var sim: MineSim = _with(JobTable.Kind.ROPE)
	RigBench.press(sim, 2)
	var slip: JobSlip = sim.board.slips[0]
	sim.cargo[0] = 3
	sim.send_now = true
	_wait(sim, 1500)
	assert_int(slip.have).is_equal(1)
	assert_bool(slip.is_done()).is_true()
	sim = _with(JobTable.Kind.ROPE)
	sim.board.slips[0].spot += Vector2i(RigJobs.NEAR + 1, 0)
	RigBench.press(sim, 2)
	sim.cargo[0] = 3
	sim.send_now = true
	_wait(sim, 2)
	assert_int(sim.board.slips[0].have).is_equal(0)


func test_the_mark_goes_with_the_lump_and_a_save_keeps_what_it_pays() -> void:
	var sim: MineSim = _with(JobTable.Kind.LUMP)
	var slip: JobSlip = sim.board.slips[0]
	assert_that(RigJobs.mark(sim, slip)).is_equal(slip.spot)
	var lodes: RigLodes = RigLodes.new()
	lodes.restore(sim.rigging.lodes.save())
	assert_int(lodes.lumps[0].prize).is_equal(100)
	RigBench.press(sim, 2)
	assert_that(RigJobs.mark(sim, slip)).is_equal(RigJobs.NOWHERE)
	var loads: RigLoads = RigLoads.new()
	loads.restore(sim.rigging.loads.save(sim.rigging.lines), sim.rigging.lines)
	assert_int(loads.all[0].prize).is_equal(100)
