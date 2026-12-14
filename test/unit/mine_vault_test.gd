extends GdUnitTestSuite
## Layer 4 and what came with it: VaultGenerator, MineMagnets (grip, sparks, pulse stones),
## MineHalls, the hemp rope and the spilling spring line in MineCable.

const X: int = MineWorld.SHAFT_X
const TOP: int = MineWorld.VAULT_ROW
const LEVELS: Dictionary = {"cable": 5}


## A vault of one soft rock with a shaft under the winch of the Iron Hall.
func _sim(cable: int = CableTable.LINE, bottom: int = TOP + 20, shift: int = 0) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.RUST)
	for y: int in range(MineWorld.LAYER4_ROW, bottom + 1):
		world.set_tile(X, y, Tiles.EMPTY)
	for x: int in range(1, MineWorld.WIDTH - 1):
		for y: int in range(MineWorld.LAYER4_ROW, TOP):
			world.set_tile(x, y, Tiles.EMPTY)
	var sim: MineSim = MineSim.new(1, LEVELS, world, cable, shift)
	sim.begin_at_station(2)
	return sim


func _hold(sim: MineSim, move: Vector2i, ticks: int, reel: bool = false) -> Array[int]:
	var seen: Array[int] = []
	for tick: int in ticks:
		sim.step(move, reel, false, false)
		for event: Vector4i in sim.events:
			seen.append(event.x)
	return seen


func test_the_vault_lies_under_an_unchanged_mine() -> void:
	for world_seed: int in 12:
		var upper: MineWorld = MineGenerator.new(world_seed).build()
		var world: MineWorld = MineWorld.generate(world_seed)
		# A new room goes into the Kiln, layers 1 and 2 stay as they were.
		var rows: int = MineWorld.LAYER3_ROW * MineWorld.WIDTH
		assert_bool(upper.tiles.slice(0, rows) == world.tiles.slice(0, rows)).is_true()
		assert_int(world.count_of(Tiles.MAGNET)).is_greater(40)
		assert_int(world.count_of(Tiles.SPARK)).is_between(6, 60)
		assert_int(world.count_of(Tiles.PULSE)).is_between(4, 20)
		assert_int(world.count_of(Tiles.STARIRON)).is_greater(15)
		assert_int(world.count_of(Tiles.AURORITE)).is_greater(5)
		for x: int in range(1, MineWorld.WIDTH - 1):
			assert_int(world.tile(x, MineWorld.LOCK_ROW)).is_equal(Tiles.LOCK)
			assert_int(world.tile(x, MineWorld.LAYER5_ROW)).is_equal(Tiles.EMPTY)
		var at: Vector2i = MineWorld.DEEP_STATION
		for x: int in range(at.x - 2, at.x + 3):
			assert_bool(world.is_solid(x, at.y)).is_false()
			assert_bool(world.is_solid(x, at.y + 1)).is_true()


## The cable must find a lane through every row of the ribs that no magnet touches.
func test_every_rib_band_leaves_a_free_lane() -> void:
	for world_seed: int in 30:
		var world: MineWorld = MineWorld.generate(world_seed)
		for first: int in VaultGenerator.RIB_ROWS:
			var free: int = 0
			for x: int in range(1, MineWorld.WIDTH - 1):
				var clear: bool = true
				for y: int in range(first, first + VaultGenerator.RIB_LENGTH.y):
					if world.tile(x, y) == Tiles.MAGNET or world.beside(x, y, Tiles.MAGNET):
						clear = false
				free += 1 if clear else 0
			(
				assert_int(free)
				. override_failure_message("seed %d rows from %d" % [world_seed, first])
				. is_greater_equal(2)
			)


func test_magnet_rock_ties_up_cable_and_slows_the_winch() -> void:
	var plain: MineSim = _sim()
	var held: MineSim = _sim()
	for y: int in range(TOP + 2, TOP + 12):
		held.world.set_tile(X + 1, y, Tiles.MAGNET)
	_hold(plain, Vector2i.DOWN, 400)
	var seen: Array[int] = _hold(held, Vector2i.DOWN, 400)
	assert_object(plain.cell).is_equal(held.cell)
	assert_float(plain.grip).is_equal(0.0)
	assert_float(held.grip).is_equal(10.0)
	assert_int(held.held_cells.size()).is_equal(10)
	assert_float(held.cable_used()).is_equal_approx(plain.cable_used() + 10.0, 0.01)
	assert_int(MineCable.reel_ticks(held)).is_greater(MineCable.reel_ticks(plain))
	assert_array(seen).contains([MineSim.Ev.GRIPPED])


func test_a_chain_is_held_harder_and_hemp_not_at_all() -> void:
	var grips: Array[float] = []
	for cable: int in [CableTable.LINE, CableTable.CHAIN, CableTable.HEMP]:
		var sim: MineSim = _sim(cable)
		for y: int in range(TOP + 2, TOP + 7):
			sim.world.set_tile(X + 1, y, Tiles.MAGNET)
		_hold(sim, Vector2i.DOWN, 500)
		grips.append(sim.grip)
	assert_float(grips[1]).is_greater(grips[0])
	assert_float(grips[2]).is_equal(0.0)


func test_a_spark_vein_shocks_through_the_cable() -> void:
	for cable: int in [CableTable.LINE, CableTable.HEMP]:
		var sim: MineSim = _sim(cable)
		sim.world.set_tile(X + 1, TOP + 3, Tiles.SPARK)
		_hold(sim, Vector2i.DOWN, 200)
		var seen: Array[int] = _hold(sim, Vector2i.ZERO, MineMagnets.SPARK_EVERY)
		assert_int(seen.count(MineSim.Ev.SPARK)).is_equal(1)
		# Iron carries the shock down to the miner, hemp starts to smoulder.
		assert_bool(sim.heat > 0.2).is_equal(cable == CableTable.HEMP)
		assert_int(sim.tally.get("sparks", 0)).is_equal(seen.count(MineSim.Ev.SPARK))


func test_a_pulse_stone_drags_the_miner_and_stops_the_winch() -> void:
	var sim: MineSim = _sim()
	var stone: Vector2i = Vector2i(X, TOP + 12)
	sim.world.set_tile(stone.x, stone.y, Tiles.PULSE)
	sim.pulses = [stone]
	_hold(sim, Vector2i.DOWN, 100)
	var dug: int = 0
	while sim.cell.y < TOP + 7 and dug < 400:
		_hold(sim, Vector2i.DOWN, 1)
		dug += 1
	var phases: Dictionary[int, bool] = {}
	var seen: Array[int] = []
	var lowest: int = sim.cell.y
	for tick: int in MineMagnets.PULSE_PERIOD:
		phases[MineMagnets.pulse_phase(sim, stone)] = true
		seen.append_array(_hold(sim, Vector2i.ZERO, 1))
		lowest = maxi(lowest, sim.cell.y)
	assert_int(phases.size()).is_equal(3)
	assert_int(lowest).is_equal(stone.y - 1)
	assert_array(seen).contains([MineSim.Ev.PULSE_WARN, MineSim.Ev.PULSE, MineSim.Ev.PULSE_HIT])
	assert_int(seen.count(MineSim.Ev.PULSE_HIT)).is_equal(1)
	assert_bool(MineMagnets.pull_cells(sim, stone).has(stone + Vector2i.UP)).is_true()


func test_hemp_frays_at_bends_and_parts() -> void:
	var sim: MineSim = _sim(CableTable.HEMP)
	for x: int in range(X, X + 8):
		sim.world.set_tile(x, TOP + 20, Tiles.EMPTY)
	_hold(sim, Vector2i.DOWN, 600)
	assert_float(sim.fray).is_equal(0.0)
	_hold(sim, Vector2i.RIGHT, 200)
	_hold(sim, Vector2i.ZERO, 30, true)
	assert_float(sim.fray).is_greater(0.0)
	sim.fray = MineCable.FRAY_WARN - 0.001
	var seen: Array[int] = _hold(sim, Vector2i.RIGHT, 60)
	seen.append_array(_hold(sim, Vector2i.ZERO, 30, true))
	assert_array(seen).contains([MineSim.Ev.FRAY_WARN])
	_hold(sim, Vector2i.RIGHT, 60)
	sim.fray = 0.999
	seen = _hold(sim, Vector2i.ZERO, 40, true)
	assert_array(seen).contains([MineSim.Ev.FRAYED, MineSim.Ev.CUT])
	assert_bool(sim.cable_cut).is_true()


func test_a_line_never_frays() -> void:
	var sim: MineSim = _sim(CableTable.LINE)
	for x: int in range(X, X + 8):
		sim.world.set_tile(x, TOP + 20, Tiles.EMPTY)
	_hold(sim, Vector2i.DOWN, 600)
	_hold(sim, Vector2i.RIGHT, 200)
	_hold(sim, Vector2i.ZERO, 200, true)
	assert_float(sim.fray).is_equal(0.0)


func test_a_spring_line_shakes_ore_out_once_per_stretch() -> void:
	var sim: MineSim = _sim(CableTable.SPRING, MineWorld.HEIGHT - 3)
	sim.gear.cable_length = 20.0
	_hold(sim, Vector2i.DOWN, 60)
	sim.cargo[0] = 4
	sim.cargo[5] = 6
	for tick: int in 900:
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.DOWN, false, false, false)
	assert_float(MineCable.strain(sim, sim.cable_used())).is_greater(MineCable.WHIP_STRAIN)
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, 60, true)
	assert_int(seen.count(MineSim.Ev.SPILL)).is_equal(1)
	assert_int(sim.cargo_count()).is_equal(8)
	# The best ore lies on top.
	assert_int(sim.cargo[5]).is_equal(4)


func test_a_full_bag_slows_the_winch() -> void:
	var sim: MineSim = _sim()
	_hold(sim, Vector2i.DOWN, 200)
	var light: int = MineCable.reel_ticks(sim)
	sim.cargo[0] = sim.gear.bag_size
	assert_float(MineCable.load_share(sim)).is_equal(1.0)
	assert_int(MineCable.reel_ticks(sim)).is_greater(light)


func test_the_winch_of_the_iron_hall_is_a_base() -> void:
	var sim: MineSim = _sim()
	assert_int(MineHalls.winch_near(sim)).is_equal(1)
	assert_bool(sim.at_base()).is_true()
	assert_object(sim.anchor).is_equal(MineWorld.DEEP_STATION)
	_hold(sim, Vector2i.DOWN, 300)
	sim.cargo[7] = 2
	assert_int(MineHalls.winch_near(sim)).is_equal(-1)
	_hold(sim, Vector2i.ZERO, 900, true)
	assert_bool(sim.at_base()).is_true()
	assert_int(sim.banked).is_equal(Tiles.ORE_VALUE[7] * 2)
	assert_int(sim.dives).is_equal(1)


func test_coming_through_the_gate_starts_the_second_winch() -> void:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.EMPTY)
	var sim: MineSim = MineSim.new(1, LEVELS, world)
	sim.begin_at_station(1)
	for tick: int in 900:
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.DOWN, false, false, false)
		if sim.stations == 2:
			break
	assert_int(sim.stations).is_equal(2)
	assert_int(sim.banked).is_equal(MineSim.GATE_BONUS)
	assert_int(sim.tally.get("gate", 0)).is_equal(1)
	assert_object(sim.anchor).is_equal(MineWorld.DEEP_STATION)
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)


func test_behind_the_lock_the_third_winch_runs() -> void:
	var sim: MineSim = _sim(CableTable.LINE, MineWorld.LAYER5_ROW)
	for tick: int in 2000:
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.DOWN, false, false, false)
		if sim.state != MineSim.State.PLAYING:
			break
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)
	assert_int(sim.banked).is_equal(MineSim.CORE_BONUS)
	assert_int(sim.stations).is_equal(3)
	assert_object(sim.anchor).is_equal(MineWorld.HEART_STATION)
	assert_int(sim.tally.get("lock", 0)).is_equal(1)
	assert_int(sim.deepest_layer).is_equal(5)
	assert_int(Tiles.hit_damage(Tiles.LOCK, 5)).is_equal(0)
	assert_int(Tiles.hit_damage(Tiles.LOCK, 7)).is_greater(0)
