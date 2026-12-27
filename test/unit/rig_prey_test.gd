extends GdUnitTestSuite
## RigPrey: a hunter that goes for a loaded line, and what the miner does about it.


## A lump climbs a long line, and one that bites cables sleeps beside it.
func _hunted(
	cable: int = CableTable.LINE, kind: int = HunterTable.Kind.MOLE, loaded: bool = true
) -> MineSim:
	var sim: MineSim = RigBench.sim_in(Tiles.STONE, cable)
	sim.tales.open = true
	RigBench.go(sim, Vector2i.DOWN, 40)
	if loaded:
		sim.rigging.lodes.put(sim.cell, RigLoads.pieces([0, 20]))
	RigBench.press(sim, 2)
	sim.tales.hunter.sleep_at(sim.cell + Vector2i(5, -4), kind, 2)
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
	assert_int(sim.tales.hunter.kind).is_equal(HunterTable.Kind.MOLE)


## The beast holds the live cable of a miner who hangs beside his piton's place, 24 tiles down.
func _held(kind: int) -> MineSim:
	var sim: MineSim = RigBench.sim_in(Tiles.STONE)
	sim.tales.open = true
	RigBench.go(sim, Vector2i.DOWN, 24)
	var beast: MineHunter = sim.tales.hunter
	beast.sleep_at(sim.cell + Vector2i(1, -6), kind, 2)
	beast.trail = [beast.at + Vector2i.RIGHT]
	beast.mood = MineHunter.Mood.HOLD
	beast.steps = 900
	return sim


## What a line with a load on it comes to when nobody helps it, and an empty line beside it.
func _is_prey(kind: int) -> MineSim:
	var empty: MineSim = _hunted(CableTable.LINE, kind, false)
	_wait(empty, 900)
	assert_vector(RigPrey.of(empty, empty.tales.hunter)).is_equal(RigPrey.NOWHERE)
	assert_int(empty.rigging.lines.size()).is_equal(1)
	assert_int(empty.rigging.lines[0].clamped).is_equal(0)
	var sim: MineSim = _hunted(CableTable.LINE, kind)
	for tick: int in 900:
		_wait(sim, 1)
		if sim.tally.has("hunter_bites"):
			break
	assert_bool(sim.tally.has("hunter_bites")).is_true()
	return sim


## What it does once he has tied his cable off under it. Returns the mine two presses later.
func _tied(kind: int) -> MineSim:
	var sim: MineSim = _held(kind)
	if kind == HunterTable.Kind.CRAB:
		sim = RigBench.bent()
		sim.tales.open = true
		var crab: MineHunter = sim.tales.hunter
		crab.sleep_at(sim.cell + Vector2i(1, -5), kind, 2)
		assert_bool(crab.habit.seize(sim, crab)).is_true()
		crab.mood = MineHunter.Mood.HOLD
		crab.steps = 900
	RigBench.press(sim, 2)
	assert_int(sim.rigging.lines.size()).is_equal(1)
	assert_int(CableHold.held(sim.rigging.lines[0].rope)).is_equal(-1)
	return sim


func test_the_mole_cannot_haul_a_tied_line_and_tears_a_loaded_one() -> void:
	var free: MineSim = _tied(HunterTable.Kind.MOLE)
	assert_int(free.tales.hunter.mood).is_not_equal(MineHunter.Mood.HOLD)
	var sim: MineSim = _is_prey(HunterTable.Kind.MOLE)
	assert_int(sim.tally.get("rig_parted", 0)).is_equal(1)
	assert_int(sim.rigging.lines[0].way.size()).is_less(40)
	# The lump was past the tear and comes home, or it fell and waits for another line.
	_wait(sim, 900)
	assert_int(sim.rigging.loads.all.size()).is_equal(0)
	var home: int = sim.tally.get("rig_lumps_home", 0)
	assert_int(sim.rigging.lodes.lumps.size() + home).is_equal(1)


func test_the_eel_finds_no_slack_in_a_line_and_lets_loads_pass() -> void:
	var sim: MineSim = _hunted(CableTable.LINE, HunterTable.Kind.EEL)
	var eel: MineHunter = sim.tales.hunter
	eel.at = sim.rigging.lines[0].way[20]
	for down: int in 4:
		var wet: Vector2i = sim.rigging.lines[0].way[19 + down]
		sim.water[MineWorld.index(wet.x, wet.y)] = 1
	assert_vector(eel.habit.goal(sim, eel)).is_equal(MineHunter.NOWHERE)
	assert_vector(RigPrey.of(sim, eel)).is_equal(RigPrey.NOWHERE)


func test_the_salamander_burns_the_line_until_it_meets_iron() -> void:
	var tied: MineSim = _tied(HunterTable.Kind.SALAMANDER)
	var beast: MineHunter = tied.tales.hunter
	beast.at = tied.rigging.lines[0].way[8]
	assert_int(beast.mood).is_equal(MineHunter.Mood.HOLD)
	_wait(tied, 60)
	assert_float(tied.rigging.lines[0].heat).is_greater(0.1)
	assert_float(tied.heat).is_less(tied.rigging.lines[0].heat)
	_wait(tied, 600)
	assert_bool(tied.tally.has("beat_salamander_piton")).is_true()
	var sim: MineSim = _is_prey(HunterTable.Kind.SALAMANDER)
	assert_float(sim.rigging.lines[0].heat).is_greater(0.4)


func test_the_crab_sits_on_a_tied_line_until_the_winch_has_it_off() -> void:
	var tied: MineSim = _tied(HunterTable.Kind.CRAB)
	_wait(tied, 60)
	assert_int(tied.tales.hunter.mood).is_equal(MineHunter.Mood.HOLD)
	assert_float(HunterPack.slow(tied)).is_equal(HuntCrab.SLOW)
	for tick: int in 200:
		tied.step(Vector2i.ZERO, true, false, false)
	(
		assert_bool(tied.tally.has("beat_crab_winch"))
		. override_failure_message(str(tied.tally))
		. is_true()
	)
	var sim: MineSim = _is_prey(HunterTable.Kind.CRAB)
	assert_int(sim.rigging.lines[0].clamped).is_greater(0)
	_wait(sim, RigTable.CLAMP_TICKS + 2)
	assert_int(sim.rigging.lines[0].clamped).is_equal(0)


func test_the_warden_sews_the_way_along_a_line_too() -> void:
	var tied: MineSim = _tied(HunterTable.Kind.WARDEN)
	tied.tales.hunter.at = tied.rigging.lines[0].way[2]
	_wait(tied, 200)
	assert_int(tied.tales.hunter.mood).is_equal(MineHunter.Mood.HOLD)
	assert_int(tied.tales.stitches.size()).is_greater(0)
	# No load is prey to it.
	assert_vector(RigPrey.of(tied, tied.tales.hunter)).is_equal(RigPrey.NOWHERE)


func test_the_way_he_hangs_on_runs_from_the_winch_over_the_ring() -> void:
	var sim: MineSim = _held(HunterTable.Kind.MOLE)
	var live: Array[Vector2i] = HunterHabit.hanging(sim)
	RigBench.press(sim, 2)
	RigBench.go(sim, Vector2i.DOWN, 3)
	var all: Array[Vector2i] = HunterHabit.hanging(sim)
	assert_int(all.size()).is_equal(live.size() + 3)
	assert_vector(all[-1]).is_equal(sim.cell)
	assert_bool(HunterHabit.is_iron(sim, sim.cell + Vector2i.UP * 3)).is_true()
