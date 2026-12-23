extends GdUnitTestSuite
## MineRunner: the bag that climbs the cable by itself.

const X: int = MineWorld.SHAFT_X
const GOLD: int = 2


func _sim(cable: int = CableTable.LINE, bags: int = 2, ground: int = Tiles.BASALT) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(ground)
	var kit: Dictionary = {"cable": 4, "drill": 5, "tank": 5, "bag": 3, "runner": bags}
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


func _send(sim: MineSim, gold: int = 5) -> void:
	sim.cargo[GOLD] = gold
	sim.send_now = true
	sim.step(Vector2i.ZERO, false, false, false)


func _ticks_home(sim: MineSim) -> int:
	for tick: int in 3000:
		if sim.runner.loads.is_empty():
			return tick
		sim.step(Vector2i.ZERO, false, false, false)
	return -1


func test_the_bag_goes_up_alone_and_is_paid_while_he_digs_on() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 14)
	_send(sim)
	assert_int(sim.cargo_count()).is_equal(0)
	assert_int(sim.runner.count()).is_equal(5)
	assert_int(sim.runner.left(sim)).is_equal(1)
	assert_int(sim.banked).is_equal(0)
	assert_int(_ticks_home(sim)).is_greater(30)
	assert_int(sim.banked).is_equal(5 * Tiles.ORE_VALUE[GOLD])
	assert_int(sim.tally.get("ore_2", 0)).is_equal(5)
	assert_bool(sim.at_base()).is_false()


func test_every_bend_slows_it() -> void:
	var straight: MineSim = _sim()
	_go(straight, Vector2i.DOWN, 16)
	_send(straight)
	var bent: MineSim = _sim()
	_go(bent, Vector2i.DOWN, 4)
	_go(bent, Vector2i.RIGHT, 3)
	_go(bent, Vector2i.DOWN, 4)
	_go(bent, Vector2i.LEFT, 3)
	_go(bent, Vector2i.DOWN, 4)
	assert_int(bent.rope.total_corners()).is_greater(1)
	_send(bent)
	var fast: float = straight.rope.length() / float(_ticks_home(straight))
	var slow: float = bent.rope.length() / float(_ticks_home(bent))
	assert_float(slow).is_less(fast * 0.9)


func test_it_saws_at_the_bends_it_passes_and_wears_hemp() -> void:
	var sim: MineSim = _sim(CableTable.HEMP)
	_go(sim, Vector2i.DOWN, 4)
	_go(sim, Vector2i.RIGHT, 3)
	_go(sim, Vector2i.DOWN, 5)
	var worn: float = sim.fray
	_send(sim)
	assert_int(_ticks_home(sim)).is_greater(0)
	assert_float(sim.fray).is_greater(worn)


func test_a_cut_drops_the_ore_where_it_hangs() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 20)
	_send(sim)
	for tick: int in 40:
		sim.step(Vector2i.ZERO, false, false, false)
	sim.cut_cable(sim.cell)
	assert_int(sim.runner.count()).is_equal(0)
	assert_int(sim.banked).is_equal(0)
	assert_int(sim.drops.size()).is_equal(1)
	for key: int in sim.drops:
		var cell: Vector2i = MineWorld.cell_of(key)
		assert_int(cell.x).is_equal(X)
		assert_int(cell.y).is_between(5, 18)
		assert_int(sim.drops[key][GOLD]).is_equal(5)


func test_a_blackout_does_not_take_what_is_on_its_way() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 20)
	_send(sim)
	sim.gives_up = true
	sim.step(Vector2i.ZERO, false, false, false)
	assert_int(sim.state).is_equal(MineSim.State.LOST)
	assert_int(sim.banked).is_equal(5 * Tiles.ORE_VALUE[GOLD])


func test_a_trip_that_sent_its_ore_up_is_not_an_empty_one() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 12)
	_send(sim)
	_ticks_home(sim)
	for tick: int in 2000:
		sim.step(Vector2i.ZERO, true, false, false)
		if sim.at_base() and sim.move_left == 0:
			break
	assert_int(sim.empty_dives).is_equal(0)
	assert_int(sim.dives).is_equal(1)
	assert_int(sim.runner.left(sim)).is_equal(2)


func test_it_says_why_it_does_not_go() -> void:
	assert_str(MineRunner.refusal(_sim(CableTable.LINE, 0))).is_equal("GAME_RUNNER_NONE")
	var sim: MineSim = _sim(CableTable.LINE, 1)
	assert_str(MineRunner.refusal(sim)).is_equal("GAME_RUNNER_NEAR")
	_go(sim, Vector2i.DOWN, 10)
	assert_str(MineRunner.refusal(sim)).is_equal("GAME_RUNNER_EMPTY")
	_send(sim)
	sim.cargo[GOLD] = 1
	assert_str(MineRunner.refusal(sim)).is_equal("GAME_RUNNER_OUT")
	sim.cut_cable(sim.cell)
	assert_str(MineRunner.refusal(sim)).is_equal("GAME_RUNNER_CUT")
	for key: String in ["NONE", "CUT", "OUT", "NEAR", "EMPTY", "LOST"]:
		assert_str(tr("GAME_RUNNER_%s" % key)).is_not_equal("GAME_RUNNER_%s" % key)


func test_a_save_keeps_the_bag_on_the_cable() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 20)
	_send(sim)
	var text: String = JSON.stringify(MineSnapshot.save(sim))
	var back: MineSim = MineSnapshot.restore(Loose.dict(JSON.parse_string(text)))
	assert_int(back.runner.count()).is_equal(5)
	assert_int(back.runner.sent).is_equal(1)
	assert_float(back.runner.places[0]).is_equal_approx(sim.runner.places[0], 0.01)
	var broken: MineRunner = MineRunner.new()
	broken.restore({"sent": "x", "bags": [3, {"ores": 4}]})
	assert_int(broken.count()).is_equal(0)


func test_the_bot_sends_a_full_bag_when_there_is_air_for_more() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 12)
	var bot: MineBot = MineBot.new()
	sim.cargo[GOLD] = sim.gear.bag_size
	sim.air = float(sim.gear.air_ticks)
	assert_bool(BotCraft.wants_to_send(bot, sim)).is_true()
	sim.air *= 0.05
	assert_bool(BotCraft.wants_to_send(bot, sim)).is_false()
