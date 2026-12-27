extends GdUnitTestSuite
## MineFork: the tone that runs up the cable, and what hears it.

const X: int = MineWorld.SHAFT_X


func _sim(cable: int = CableTable.LINE, level: int = 2) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.BASALT)
	var kit: Dictionary = {"cable": 5, "drill": 5, "tank": 5, "fork": level}
	var sim: MineSim = MineSim.new(1, kit, world, cable)
	sim.goal_layer = 9
	return sim


func _go(sim: MineSim, move: Vector2i, cells: int) -> void:
	for cell: int in cells:
		var from: Vector2i = sim.cell
		for tick: int in 200:
			sim.step(move, false, false, false)
			if sim.cell != from and sim.move_left == 0:
				break


func _strike(sim: MineSim) -> void:
	sim.strike_now = true
	for tick: int in 80:
		sim.step(Vector2i.ZERO, false, false, false)


func test_bends_swallow_the_tone() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 30)
	assert_int(MineFork.carried(sim.rope, 20.0).size()).is_equal(20)
	assert_that(MineFork.carried(sim.rope, 20.0)[0]).is_equal(sim.cell)
	var bent: MineSim = _sim()
	_go(bent, Vector2i.DOWN, 20)
	_go(bent, Vector2i.RIGHT, 4)
	_go(bent, Vector2i.DOWN, 6)
	assert_int(bent.rope.total_corners()).is_greater(0)
	var cells: int = MineFork.carried(bent.rope, 20.0).size()
	assert_int(cells).is_less_equal(20 - int(MineFork.BEND_COST) + 1)


func test_ore_beside_the_cable_answers_and_ore_far_off_does_not() -> void:
	var sim: MineSim = _sim()
	sim.gear.lamp_radius = 1.0
	sim.world.set_tile(X + 2, 12, Tiles.OPAL)
	sim.world.set_tile(X + 5, 12, Tiles.OPAL)
	_go(sim, Vector2i.DOWN, 24)
	sim.light.explored.fill(0)
	_strike(sim)
	assert_bool(sim.light.is_explored(X + 2, 12)).is_true()
	assert_bool(sim.light.is_explored(X + 5, 12)).is_false()
	assert_int(sim.fork.answers).is_equal(1)


func test_a_skin_tears_open_and_closes_but_never_through_the_cable() -> void:
	var sim: MineSim = _sim()
	for x: int in [X + 1, X + 2, X + 3]:
		sim.world.set_tile(x, 10, Tiles.SKIN)
	_go(sim, Vector2i.DOWN, 16)
	assert_int(Tiles.hit_damage(Tiles.SKIN, 99)).is_equal(0)
	_strike(sim)
	for x: int in [X + 1, X + 2, X + 3]:
		assert_bool(sim.world.is_solid(x, 10)).is_false()
	assert_int(sim.fork.open.size()).is_equal(3)
	sim.air = float(sim.gear.air_ticks)
	for tick: int in MineFork.OPEN_TICKS + 40:
		sim.air = 3000.0
		sim.step(Vector2i.ZERO, false, false, false)
	# The nearest one lies beside the cable and stays open.
	assert_bool(sim.world.is_solid(X + 1, 10)).is_false()
	assert_int(sim.world.tile(X + 3, 10)).is_equal(Tiles.SKIN)


func test_a_hunter_runs_off_and_a_sleeping_one_wakes() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 20)
	var hunter: MineHunter = sim.tales.hunter
	hunter.be(HunterTable.Kind.MOLE)
	hunter.at = Vector2i(X + 3, 12)
	hunter.mood = MineHunter.Mood.SEEK
	assert_bool(hunter.hear(sim, Vector2i(X, 12), MineFork.HUNTER_REACH)).is_true()
	assert_int(hunter.mood).is_equal(MineHunter.Mood.FLEE)
	hunter.mood = MineHunter.Mood.SLEEP
	assert_bool(hunter.hear(sim, Vector2i(X, 12), MineFork.HUNTER_REACH)).is_true()
	assert_int(hunter.mood).is_equal(MineHunter.Mood.SEEK)
	assert_bool(hunter.hear(sim, Vector2i(X, 40), MineFork.HUNTER_REACH)).is_false()


func test_valves_and_glands_hold_still_for_a_while() -> void:
	var sim: MineSim = _sim()
	sim.valves.append(Vector2i(X, 9))
	_go(sim, Vector2i.DOWN, 16)
	_strike(sim)
	assert_int(sim.fork.calm_left).is_greater(0)
	for tick: int in MineFork.CALM_TICKS - 100:
		sim.step(Vector2i.ZERO, false, false, false)
		assert_bool(MineLiving.blocks(sim, Vector2i(X, 9))).is_false()
	for tick: int in 1200:
		sim.step(Vector2i.ZERO, false, false, false)
	assert_int(sim.fork.calm_left).is_equal(0)


func test_the_heart_does_not_jerk_right_after_a_strike() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 16)
	sim.carries_heart = true
	sim.strike_now = true
	sim.step(Vector2i.ZERO, false, false, false)
	var before: float = sim.tension
	MineHeart.kick(sim)
	assert_float(sim.tension).is_equal(before)
	MineHeart.kick(sim)
	assert_float(sim.tension).is_greater(before)


func test_glass_does_not_like_it() -> void:
	var sim: MineSim = _sim(CableTable.GLASS)
	_go(sim, Vector2i.DOWN, 16)
	sim.strike_now = true
	sim.step(Vector2i.ZERO, false, false, false)
	assert_float(sim.strand.stress).is_greater(0.1)


func test_it_says_why_it_does_not_ring() -> void:
	assert_str(MineFork.refusal(_sim(CableTable.LINE, 0))).is_equal("GAME_FORK_NONE")
	var sim: MineSim = _sim()
	assert_str(MineFork.refusal(sim)).is_equal("GAME_FORK_NEAR")
	_go(sim, Vector2i.DOWN, 10)
	assert_str(MineFork.refusal(sim)).is_empty()
	_strike(sim)
	assert_str(MineFork.refusal(sim)).is_equal("GAME_FORK_REST")
	sim.cut_cable(sim.cell)
	assert_str(MineFork.refusal(sim)).is_equal("GAME_FORK_CUT")
	for key: String in ["NONE", "CUT", "REST", "NEAR"]:
		assert_str(tr("GAME_FORK_%s" % key)).is_not_equal("GAME_FORK_%s" % key)


func test_a_save_keeps_the_open_skin() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X + 2, 10, Tiles.SKIN)
	_go(sim, Vector2i.DOWN, 16)
	_strike(sim)
	var text: String = JSON.stringify(MineSnapshot.save(sim))
	var back: MineSim = MineSnapshot.restore(Loose.dict(JSON.parse_string(text)))
	assert_int(back.fork.open.size()).is_equal(1)
	assert_int(back.fork.rest).is_equal(sim.fork.rest)
	var broken: MineFork = MineFork.new()
	broken.restore({"rest": -4, "open": [1, [2], [-5, 3]]})
	assert_int(broken.open.size()).is_equal(0)


func test_the_bot_strikes_where_a_skin_is_beside_the_cable() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X + 2, 16, Tiles.SKIN)
	sim.world.has_skin = true
	_go(sim, Vector2i.DOWN, 16)
	assert_bool(BotCraft.wants_to_strike(MineBot.new(), sim)).is_true()
	sim.world.set_tile(X + 2, 16, Tiles.BASALT)
	assert_bool(BotCraft.wants_to_strike(MineBot.new(), sim)).is_false()


func test_magnets_let_go_of_a_cable_that_rings() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X + 1, 12, Tiles.MAGNET)
	_go(sim, Vector2i.DOWN, 16)
	assert_bool(MineMagnets.lets_go(sim)).is_false()
	_strike(sim)
	assert_bool(MineMagnets.lets_go(sim)).is_true()
	assert_float(MineMagnets.grip(sim, sim.rope)).is_equal(0.0)
