extends GdUnitTestSuite
## MineSim: moving, digging, the cable limit, reeling, air, selling, winning and losing.

const X: int = MineWorld.SHAFT_X


## Plain dirt everywhere, bedrock borders, the two start cells open.
func _world() -> MineWorld:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.DIRT)
	for y: int in MineWorld.HEIGHT:
		world.set_tile(0, y, Tiles.BEDROCK)
		world.set_tile(MineWorld.WIDTH - 1, y, Tiles.BEDROCK)
	world.set_tile(X, 0, Tiles.EMPTY)
	world.set_tile(X, 1, Tiles.EMPTY)
	return world


func _sim(levels: Dictionary = {}) -> MineSim:
	return MineSim.new(1, levels, _world())


func _open(sim: MineSim, from: Vector2i, to: Vector2i) -> void:
	for y: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			sim.world.set_tile(x, y, Tiles.EMPTY)


## Holds a direction for some ticks. Returns every event kind seen.
func _hold(sim: MineSim, move: Vector2i, ticks: int, reel: bool = false) -> Array[int]:
	var seen: Array[int] = []
	for tick: int in ticks:
		sim.step(move, reel, false, false)
		for event: Vector4i in sim.events:
			seen.append(event.x)
	return seen


func _go(sim: MineSim, move: Vector2i, cells: int) -> void:
	for cell: int in cells:
		var from: Vector2i = sim.cell
		for tick: int in 400:
			sim.step(move, false, false, false)
			if sim.cell != from:
				break
		while sim.move_left > 0:
			sim.step(Vector2i.ZERO, false, false, false)


func test_starts_on_the_surface_with_full_air() -> void:
	var sim: MineSim = _sim()
	assert_object(sim.cell).is_equal(MineSim.ANCHOR)
	assert_bool(sim.at_surface()).is_true()
	assert_int(sim.depth()).is_equal(0)
	assert_float(sim.air_fraction()).is_equal(1.0)
	assert_float(sim.cable_left()).is_equal(20.0)
	assert_int(sim.cargo_count()).is_equal(0)


func test_walking_takes_walk_ticks_per_cell() -> void:
	var sim: MineSim = _sim()
	sim.step(Vector2i.DOWN, false, false, false)
	assert_object(sim.cell).is_equal(Vector2i(X, 0))
	assert_int(sim.move_left).is_equal(sim.gear.walk_ticks)
	assert_float(sim.move_progress()).is_equal(0.0)
	_hold(sim, Vector2i.ZERO, sim.gear.walk_ticks)
	assert_int(sim.move_left).is_equal(0)
	assert_float(sim.move_progress()).is_equal(1.0)
	assert_int(sim.depth()).is_equal(1)
	assert_float(sim.cable_used()).is_equal_approx(1.0, 0.001)


func test_cannot_leave_the_world() -> void:
	var sim: MineSim = _sim()
	_hold(sim, Vector2i.UP, 30)
	assert_object(sim.cell).is_equal(MineSim.ANCHOR)
	_go(sim, Vector2i.LEFT, 20)
	assert_int(sim.cell.x).is_equal(1)


func test_digging_needs_hits_and_then_the_miner_moves_in() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 2)
	assert_object(sim.cell).is_equal(Vector2i(X, 1))
	var seen: Array[int] = _hold(sim, Vector2i.DOWN, 10)
	assert_array(seen).contains([MineSim.Ev.DIG_HIT])
	assert_bool(sim.world.is_solid(X, 2)).is_true()
	assert_float(sim.tile_health(X, 2)).is_less(1.0)
	seen = _hold(sim, Vector2i.DOWN, 20)
	assert_array(seen).contains([MineSim.Ev.BREAK, MineSim.Ev.STEP])
	assert_bool(sim.world.is_solid(X, 2)).is_false()
	assert_float(sim.tile_health(X, 2)).is_equal(1.0)
	assert_object(sim.cell).is_equal(Vector2i(X, 2))
	assert_bool(sim.dirty_cells.has(Vector2i(X, 2))).is_true()


func test_stronger_drill_digs_faster() -> void:
	var weak: MineSim = _sim()
	var strong: MineSim = _sim({"drill": 2})
	_go(weak, Vector2i.DOWN, 2)
	_go(strong, Vector2i.DOWN, 2)
	_hold(weak, Vector2i.DOWN, 12)
	_hold(strong, Vector2i.DOWN, 12)
	assert_bool(weak.world.is_solid(X, 2)).is_true()
	assert_bool(strong.world.is_solid(X, 2)).is_false()


func test_hard_rock_needs_a_better_drill() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X, 2, Tiles.HARDROCK)
	_go(sim, Vector2i.DOWN, 2)
	var seen: Array[int] = _hold(sim, Vector2i.DOWN, 60)
	assert_array(seen).contains([MineSim.Ev.DIG_BLOCKED])
	assert_bool(sim.world.is_solid(X, 2)).is_true()
	sim.set_levels({"drill": 1})
	_hold(sim, Vector2i.DOWN, 200)
	assert_bool(sim.world.is_solid(X, 2)).is_false()


func test_ore_goes_into_the_bag_until_it_is_full() -> void:
	var sim: MineSim = _sim()
	for y: int in range(2, 10):
		sim.world.set_tile(X, y, Tiles.COPPER)
	_go(sim, Vector2i.DOWN, 9)
	assert_int(sim.cargo_count()).is_equal(sim.gear.bag_size)
	assert_int(sim.cargo_value()).is_equal(sim.gear.bag_size * Tiles.ORE_VALUE[0])
	assert_int(sim.ore_streak).is_equal(sim.gear.bag_size)
	# The seventh ore stayed where it was dug: the bag was full.
	assert_int(sim.drops.size()).is_equal(1)


func test_cable_length_is_a_hard_limit() -> void:
	var sim: MineSim = _sim()
	_open(sim, Vector2i(X, 0), Vector2i(X, 30))
	_go(sim, Vector2i.DOWN, 19)
	assert_int(sim.depth()).is_equal(19)
	assert_float(sim.cable_left()).is_equal_approx(1.0, 0.001)
	_go(sim, Vector2i.DOWN, 1)
	assert_float(sim.cable_left()).is_equal_approx(0.0, 0.001)
	var seen: Array[int] = _hold(sim, Vector2i.DOWN, 40)
	assert_array(seen).contains([MineSim.Ev.TAUT])
	assert_int(sim.depth()).is_equal(20)
	# Digging next to the miner still works at the end of the cable.
	sim.world.set_tile(X - 1, 19, Tiles.DIRT)
	_hold(sim, Vector2i.LEFT, 40)
	assert_bool(sim.world.is_solid(X - 1, 19)).is_false()
	assert_int(sim.cell.x).is_equal(X)


func test_reel_pulls_the_miner_back_to_the_surface() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 6)
	_go(sim, Vector2i.RIGHT, 3)
	assert_int(sim.rope.corner_count()).is_equal(1)
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, 200, true)
	assert_array(seen).contains([MineSim.Ev.REEL, MineSim.Ev.SURFACE])
	assert_bool(sim.at_surface()).is_true()
	assert_float(sim.cable_used()).is_equal_approx(0.0, 0.001)
	assert_int(sim.dives).is_equal(1)
	assert_int(sim.empty_dives).is_equal(1)


func test_corners_make_the_way_up_slower() -> void:
	var straight: MineSim = _sim()
	var bent: MineSim = _sim()
	_go(straight, Vector2i.DOWN, 12)
	for leg: int in 3:
		_go(bent, Vector2i.DOWN, 2)
		_go(bent, Vector2i.RIGHT if leg % 2 == 0 else Vector2i.LEFT, 2)
	assert_int(bent.rope.corner_count()).is_greater_equal(4)
	var ticks_straight: int = 0
	while not straight.at_surface() and ticks_straight < 2000:
		straight.step(Vector2i.ZERO, true, false, false)
		ticks_straight += 1
	var ticks_bent: int = 0
	while not bent.at_surface() and ticks_bent < 2000:
		bent.step(Vector2i.ZERO, true, false, false)
		ticks_bent += 1
	assert_float(bent.rope.length()).is_less(12.5)
	assert_int(ticks_bent).is_greater(ticks_straight)


func test_surface_sells_the_cargo_and_refills_air() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X, 2, Tiles.COPPER)
	sim.world.set_tile(X, 3, Tiles.SILVER)
	_go(sim, Vector2i.DOWN, 4)
	assert_int(sim.cargo_count()).is_equal(2)
	assert_float(sim.air_fraction()).is_less(1.0)
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, 200, true)
	assert_array(seen).contains([MineSim.Ev.SOLD])
	assert_int(sim.banked).is_equal(Tiles.ORE_VALUE[0] + Tiles.ORE_VALUE[1])
	assert_int(sim.cargo_count()).is_equal(0)
	assert_float(sim.air_fraction()).is_equal(1.0)
	assert_int(sim.empty_dives).is_equal(0)
	assert_int(sim.score()).is_equal(sim.banked + sim.max_depth * 5)


## Two of them make the shop say that the mine is empty: a step out of the winch is none.
func test_only_a_real_dive_can_come_home_empty() -> void:
	var sim: MineSim = _sim()
	_open(sim, Vector2i(X, 0), Vector2i(X, MineSim.DIVE_REACH + 1))
	for turn: int in 3:
		_go(sim, Vector2i.DOWN, 2)
		_go(sim, Vector2i.UP, 2)
	assert_int(sim.dives).is_equal(0)
	assert_int(sim.empty_dives).is_equal(0)
	_go(sim, Vector2i.DOWN, MineSim.DIVE_REACH + 1)
	_go(sim, Vector2i.UP, MineSim.DIVE_REACH + 1)
	assert_int(sim.dives).is_equal(1)
	assert_int(sim.empty_dives).is_equal(1)


func test_running_out_of_air_ends_the_descent() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 2)
	sim.air = 5.0
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, 10)
	assert_array(seen).contains([MineSim.Ev.BLACKOUT])
	assert_int(sim.state).is_equal(MineSim.State.LOST)
	var ticks: int = sim.ticks
	_hold(sim, Vector2i.DOWN, 10)
	assert_int(sim.ticks).is_equal(ticks)


func test_reaching_layer_three_wins_and_sells() -> void:
	var sim: MineSim = _sim({"cable": 4})
	sim.goal_layer = 3
	_open(sim, Vector2i(X, 0), Vector2i(X, MineWorld.LAYER3_ROW))
	sim.cargo[2] = 2
	sim.air = 1000000.0
	var seen: Array[int] = []
	for tick: int in 2000:
		sim.step(Vector2i.DOWN, false, false, false)
		for event: Vector4i in sim.events:
			seen.append(event.x)
	assert_array(seen).contains([MineSim.Ev.WIN, MineSim.Ev.LAYER])
	assert_int(sim.state).is_equal(MineSim.State.WON)
	assert_int(sim.deepest_layer).is_equal(3)
	assert_int(sim.banked).is_equal(2 * Tiles.ORE_VALUE[2] + MineSim.WIN_BONUS)


func test_relic_chest_gives_a_relic_and_new_gear() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X, 2, Tiles.RELIC)
	sim.world.set_tile(X, 3, Tiles.RELIC)
	_go(sim, Vector2i.DOWN, 4)
	assert_int(sim.relics.size()).is_equal(2)
	assert_bool(sim.relics[0] != sim.relics[1]).is_true()
	assert_array(Array(sim.gear.relics)).is_equal(Array(sim.relics))


func test_pitons_reset_friction_and_come_back() -> void:
	var sim: MineSim = _sim({"pitons": 1})
	assert_int(sim.pitons_left).is_equal(1)
	_go(sim, Vector2i.DOWN, 4)
	_go(sim, Vector2i.RIGHT, 2)
	assert_int(sim.rope.corner_count()).is_equal(1)
	sim.step(Vector2i.ZERO, false, true, false)
	assert_int(sim.pitons_left).is_equal(0)
	assert_int(sim.rope.corner_count()).is_equal(0)
	sim.step(Vector2i.ZERO, false, true, false)
	assert_int(sim.rope.piton_count()).is_equal(1)
	_go(sim, Vector2i.DOWN, 2)
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, 300, true)
	assert_array(seen).contains([MineSim.Ev.PITON_TAKEN])
	assert_bool(sim.at_surface()).is_true()
	assert_int(sim.pitons_left).is_equal(1)


func test_the_winch_takes_the_piton_under_the_miner_along() -> void:
	var sim: MineSim = _sim({"pitons": 1})
	_go(sim, Vector2i.DOWN, 4)
	sim.step(Vector2i.ZERO, false, true, false)
	assert_int(sim.rope.piton_count()).is_equal(1)
	_hold(sim, Vector2i.ZERO, 200, true)
	assert_bool(sim.at_surface()).is_true()
	assert_int(sim.pitons_left).is_equal(1)


func test_no_items_without_the_upgrade() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 3)
	sim.step(Vector2i.ZERO, false, true, true)
	assert_int(sim.rope.piton_count()).is_equal(0)
	assert_int(sim.bombs.size()).is_equal(0)


func test_same_inputs_give_the_same_descent() -> void:
	var a: MineSim = MineSim.new(42, {"cable": 1})
	var b: MineSim = MineSim.new(42, {"cable": 1})
	var bot_a: MineBot = MineBot.new()
	var bot_b: MineBot = MineBot.new()
	for tick: int in 2500:
		bot_a.decide(a)
		a.step(bot_a.move, bot_a.reel, bot_a.piton, bot_a.dynamite)
		bot_b.decide(b)
		b.step(bot_b.move, bot_b.reel, bot_b.piton, bot_b.dynamite)
	assert_object(a.cell).is_equal(b.cell)
	assert_int(a.banked).is_equal(b.banked)
	assert_float(a.air).is_equal(b.air)
	assert_bool(a.world.tiles == b.world.tiles).is_true()
	assert_int(a.banked).is_greater(0)


func test_what_happened_is_told_for_one_step_only() -> void:
	var sim: MineSim = MineSim.new(4, {})
	sim.step(Vector2i.DOWN, false, false, false)
	var kinds: Array[int] = []
	for event: Vector4i in sim.events:
		kinds.append(event.x)
	assert_array(kinds).contains([MineEvents.Ev.STEP])
	assert_int(MineSim.Ev.JOB).is_equal(MineEvents.Ev.JOB)
	sim.step(Vector2i.ZERO, false, false, false)
	for event: Vector4i in sim.events:
		assert_int(event.x).is_not_equal(MineEvents.Ev.STEP)
