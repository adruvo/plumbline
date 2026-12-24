extends GdUnitTestSuite
## RigPrey: a hunter that goes for a loaded line, and what the miner does about it.


## A lump climbs a long line, and one that bites cables sleeps beside it.
func _hunted(cable: int = CableTable.LINE) -> MineSim:
	var sim: MineSim = RigBench.sim_in(Tiles.STONE, cable)
	sim.tales.open = true
	RigBench.go(sim, Vector2i.DOWN, 40)
	sim.rigging.lodes.put(sim.cell, RigLoads.pieces([0, 20]))
	RigBench.press(sim, 2)
	sim.tales.hunter.sleep_at(sim.cell + Vector2i(5, -4), 2)
	return sim


func _wait(sim: MineSim, ticks: int) -> Array[int]:
	var signs: Array[int] = []
	for tick: int in ticks:
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.ZERO, false, false, false)
		for event: Vector4i in sim.events:
			if event.x == MineSim.Ev.RIG:
				signs.append(event.w)
	return signs


func test_it_sets_out_for_the_load_and_says_so_long_before_it_bites() -> void:
	var sim: MineSim = _hunted()
	var signs: Array[int] = _wait(sim, 60)
	assert_bool(signs.has(MineRigging.Sign.HUNTED)).is_true()
	assert_bool(signs.has(MineRigging.Sign.PARTED)).is_false()
	assert_vector(sim.tales.hunter.prey).is_not_equal(RigPrey.NOWHERE)
	signs = _wait(sim, 900)
	assert_bool(signs.has(MineRigging.Sign.PARTED)).is_true()


func test_who_drills_at_it_keeps_his_line() -> void:
	var sim: MineSim = _hunted()
	var hunter: MineHunter = sim.tales.hunter
	for tick: int in 600:
		_wait(sim, 1)
		if hunter.mood == MineHunter.Mood.LUNGE:
			break
	assert_int(hunter.mood).is_equal(MineHunter.Mood.LUNGE)
	assert_int(hunter.left).is_greater(200)
	sim.dig_cooldown = 0
	assert_bool(hunter.fend(sim, hunter.at)).is_true()
	assert_vector(hunter.prey).is_equal(RigPrey.NOWHERE)
	assert_int(sim.rigging.lines.size()).is_equal(1)


func test_chain_is_not_to_be_bitten() -> void:
	var sim: MineSim = _hunted(CableTable.CHAIN)
	assert_vector(RigPrey.of(sim, sim.tales.hunter)).is_equal(RigPrey.NOWHERE)


func test_the_first_lump_goes_up_in_peace() -> void:
	var sim: MineSim = RigBench.sim_in()
	RigBench.go(sim, Vector2i.DOWN, 40)
	RigBench.press(sim, 2)
	for time: int in 40:
		RigPrey.stir(sim, sim.rigging.lines[0])
	assert_int(sim.tales.hunter.mood).is_equal(MineHunter.Mood.NONE)
	sim.rigging.lodes.home = 1
	for time: int in 40:
		RigPrey.stir(sim, sim.rigging.lines[0])
	assert_int(sim.tales.hunter.mood).is_equal(MineHunter.Mood.SLEEP)
	assert_int(sim.tales.hunter.kind).is_equal(2)
