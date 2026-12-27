extends GdUnitTestSuite
## MineHazards: falling rock, cut cables, gas and dynamite, and MineSnapshot round trips.

const X: int = MineWorld.SHAFT_X

## Every event kind seen by _go since the test started.
var _seen: Array[int] = []


func before_test() -> void:
	_seen.clear()


func _sim(levels: Dictionary = {}) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.DIRT)
	for y: int in MineWorld.HEIGHT:
		world.set_tile(0, y, Tiles.BEDROCK)
		world.set_tile(MineWorld.WIDTH - 1, y, Tiles.BEDROCK)
	world.set_tile(X, 0, Tiles.EMPTY)
	world.set_tile(X, 1, Tiles.EMPTY)
	return MineSim.new(1, levels, world)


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
			_note(sim)
			if sim.cell != from:
				break
		while sim.move_left > 0:
			sim.step(Vector2i.ZERO, false, false, false)
			_note(sim)


func _note(sim: MineSim) -> void:
	for event: Vector4i in sim.events:
		_seen.append(event.x)


func test_undermined_boulder_wobbles_then_falls_and_lands() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X + 2, 2, Tiles.BOULDER)
	for y: int in range(3, 6):
		sim.world.set_tile(X + 2, y, Tiles.EMPTY)
	sim.world.set_tile(X + 2, 3, Tiles.DIRT)
	_go(sim, Vector2i.DOWN, 4)
	_go(sim, Vector2i.RIGHT, 1)
	# Dig the support out from the side, then step back out of the way.
	var seen: Array[int] = _hold(sim, Vector2i.RIGHT, 19)
	assert_array(seen).contains([MineSim.Ev.WOBBLE])
	assert_int(sim.wobbles.size()).is_equal(1)
	seen = _hold(sim, Vector2i.ZERO, 120)
	assert_array(seen).contains([MineSim.Ev.ROCK_START, MineSim.Ev.ROCK_LAND])
	assert_int(sim.world.tile(X + 2, 2)).is_equal(Tiles.EMPTY)
	assert_int(sim.world.tile(X + 2, 5)).is_equal(Tiles.BOULDER)
	assert_int(sim.rocks.size()).is_equal(0)
	assert_bool(sim.cable_cut).is_false()


func test_rock_through_the_cable_cuts_it_and_strands_the_cargo() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X + 1, 2, Tiles.BOULDER)
	sim.world.set_tile(X, 2, Tiles.COPPER)
	_go(sim, Vector2i.DOWN, 4)
	assert_int(sim.cargo_count()).is_equal(1)
	# The tunnel runs under the boulder: it comes down on the cable behind the miner.
	_go(sim, Vector2i.RIGHT, 3)
	assert_array(_seen).contains([MineSim.Ev.WOBBLE, MineSim.Ev.CUT, MineSim.Ev.STRANDED])
	assert_bool(sim.cable_cut).is_true()
	assert_int(sim.cargo_count()).is_equal(0)
	assert_bool(sim.drops.has(MineWorld.index(X + 2, 3))).is_true()
	assert_float(sim.cable_used()).is_equal(0.0)
	assert_float(sim.cable_left()).is_equal(sim.gear.cable_length)
	# No winch now: reel does nothing, the miner digs and walks out, slower.
	_hold(sim, Vector2i.ZERO, 30, true)
	assert_object(sim.cell).is_equal(Vector2i(X + 3, 3))
	_go(sim, Vector2i.UP, 4)
	assert_bool(sim.at_surface()).is_true()
	assert_array(_seen).contains([MineSim.Ev.CABLE_BACK])
	assert_bool(sim.cable_cut).is_false()
	assert_float(sim.cable_used()).is_equal_approx(3.0, 0.001)
	# Coming back down, the stranded ore is picked up again.
	_go(sim, Vector2i.DOWN, 4)
	_go(sim, Vector2i.LEFT, 1)
	assert_int(sim.cargo_count()).is_equal(1)
	assert_int(sim.drops.size()).is_equal(0)


func test_sheath_saves_the_cable_once() -> void:
	var sim: MineSim = _sim()
	sim.sheath_left = 1
	sim.world.set_tile(X + 1, 2, Tiles.BOULDER)
	_go(sim, Vector2i.DOWN, 4)
	_go(sim, Vector2i.RIGHT, 3)
	_hold(sim, Vector2i.ZERO, 60)
	assert_array(_seen).contains([MineSim.Ev.SHEATH])
	assert_bool(sim.cable_cut).is_false()
	assert_int(sim.sheath_left).is_equal(0)
	assert_int(sim.rocks.size()).is_equal(0)


func test_rock_on_the_miner_costs_air() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X, 2, Tiles.EMPTY)
	sim.world.set_tile(X, 3, Tiles.EMPTY)
	_go(sim, Vector2i.DOWN, 4)
	sim.world.set_tile(X, 1, Tiles.BOULDER)
	sim.wobbles.append(Vector3i(X, 1, 2))
	var before: float = sim.air
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, 40)
	assert_array(seen).contains([MineSim.Ev.ROCK_HIT])
	assert_float(sim.air).is_less(before - float(sim.gear.air_ticks) * 0.2)
	assert_bool(sim.rock_at(sim.cell)).is_false()


func test_gravel_column_comes_down_as_a_cave_in() -> void:
	var sim: MineSim = _sim()
	for y: int in range(1, 4):
		sim.world.set_tile(X + 2, y, Tiles.GRAVEL)
	sim.world.set_tile(X + 2, 5, Tiles.EMPTY)
	sim.world.set_tile(X + 2, 6, Tiles.EMPTY)
	_go(sim, Vector2i.DOWN, 5)
	_go(sim, Vector2i.RIGHT, 1)
	_hold(sim, Vector2i.RIGHT, 28)
	_hold(sim, Vector2i.LEFT, 400)
	assert_int(sim.world.tile(X + 2, 1)).is_equal(Tiles.EMPTY)
	assert_int(sim.world.tile(X + 2, 6)).is_equal(Tiles.GRAVEL)
	assert_int(sim.world.tile(X + 2, 5)).is_equal(Tiles.GRAVEL)
	assert_int(sim.world.tile(X + 2, 4)).is_equal(Tiles.GRAVEL)


func test_gas_pocket_fills_the_tunnel_and_eats_air() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X, 4, Tiles.GAS)
	_go(sim, Vector2i.DOWN, 5)
	assert_bool(sim.in_gas()).is_true()
	assert_int(sim.gas.size()).is_greater(3)
	var before: float = sim.air
	_hold(sim, Vector2i.ZERO, 10)
	assert_float(before - sim.air).is_equal_approx(10.0 * MineSim.GAS_DRAIN, 0.01)
	_hold(sim, Vector2i.ZERO, MineSim.GAS_TICKS)
	assert_bool(sim.in_gas()).is_false()
	assert_int(sim.gas.size()).is_equal(0)


func test_canary_relic_breathes_gas_and_ignores_steam() -> void:
	var sim: MineSim = _sim()
	sim.relics.append(RelicTable.CANARY)
	sim.set_levels({})
	sim.world.set_tile(X, 4, Tiles.GAS)
	_go(sim, Vector2i.DOWN, 5)
	var before: float = sim.air
	_hold(sim, Vector2i.ZERO, 10)
	assert_float(sim.air).is_greater(before)
	# Steam takes nothing either, without the relic it does.
	for proof: bool in [true, false]:
		var steamy: MineSim = _sim()
		steamy.air = 1000000.0
		steamy.gear.gas_proof = proof
		_go(steamy, Vector2i.DOWN, 3)
		steamy.world.set_tile(X + 1, steamy.cell.y, Tiles.VENT)
		steamy.vents.append(Vector2i(X + 1, steamy.cell.y))
		var scalds: int = 0
		for tick: int in MineFluids.VENT_PERIOD * 2:
			steamy.step(Vector2i.ZERO, false, false, false)
			for event: Vector4i in steamy.events:
				scalds += 1 if event.x == MineSim.Ev.SCALD else 0
		assert_bool(scalds > 0).is_equal(not proof)


func test_dynamite_opens_rock_and_drops_ore() -> void:
	var sim: MineSim = _sim({"dynamite": 1})
	sim.world.set_tile(X + 1, 6, Tiles.GOLD)
	sim.world.set_tile(X - 1, 6, Tiles.HARDROCK)
	sim.world.set_tile(X, 7, Tiles.BEDROCK)
	_go(sim, Vector2i.DOWN, 6)
	sim.step(Vector2i.ZERO, false, false, true)
	assert_int(sim.bombs.size()).is_equal(1)
	assert_int(sim.dynamite_left).is_equal(0)
	sim.step(Vector2i.ZERO, false, false, true)
	assert_int(sim.bombs.size()).is_equal(1)
	# Back off up the shaft: the cable does not run through the blast.
	_go(sim, Vector2i.UP, 3)
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, MineSim.FUSE_TICKS)
	assert_array(seen).contains([MineSim.Ev.BOOM])
	assert_bool(sim.cable_cut).is_false()
	assert_int(sim.world.tile(X - 1, 6)).is_equal(Tiles.EMPTY)
	assert_int(sim.world.tile(X + 1, 6)).is_equal(Tiles.EMPTY)
	assert_int(sim.world.tile(X, 7)).is_equal(Tiles.BEDROCK)
	assert_bool(sim.drops.has(MineWorld.index(X + 1, 6))).is_true()


func test_dynamite_under_your_own_cable_cuts_it() -> void:
	var sim: MineSim = _sim({"dynamite": 1})
	_go(sim, Vector2i.DOWN, 4)
	sim.step(Vector2i.ZERO, false, false, true)
	_go(sim, Vector2i.DOWN, 4)
	var before: float = sim.air
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, MineSim.FUSE_TICKS)
	assert_array(seen).contains([MineSim.Ev.BOOM, MineSim.Ev.CUT])
	assert_bool(sim.cable_cut).is_true()
	assert_float(sim.air).is_greater(
		before - float(MineSim.FUSE_TICKS) * MineAir.FREE_CLIMB_DRAIN - 5.0
	)


func test_blast_hurts_a_miner_who_stays() -> void:
	var sim: MineSim = _sim({"dynamite": 1})
	_go(sim, Vector2i.DOWN, 4)
	sim.step(Vector2i.ZERO, false, false, true)
	var before: float = sim.air
	_hold(sim, Vector2i.ZERO, MineSim.FUSE_TICKS)
	assert_float(sim.air).is_less(before - float(sim.gear.air_ticks) * 0.25)


func test_snapshot_round_trip_continues_the_same_descent() -> void:
	var sim: MineSim = MineSim.new(9, {"cable": 2, "pitons": 1, "dynamite": 1})
	var bot: MineBot = MineBot.new()
	for tick: int in 1500:
		bot.decide(sim)
		sim.step(bot.move, bot.reel, tick == 400, tick == 600)
	for tick: int in 60:
		if sim.move_left == 0:
			break
		sim.step(Vector2i.ZERO, false, false, false)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(MineSnapshot.save(sim)))
	var copy: MineSim = MineSnapshot.restore(parsed)
	assert_object(copy).is_not_null()
	assert_object(copy.cell).is_equal(sim.cell)
	assert_bool(copy.world.tiles == sim.world.tiles).is_true()
	assert_bool(copy.light.explored == sim.light.explored).is_true()
	assert_float(copy.air).is_equal_approx(sim.air, 0.001)
	assert_int(copy.banked).is_equal(sim.banked)
	assert_int(copy.cargo_count()).is_equal(sim.cargo_count())
	assert_float(copy.rope.length()).is_equal_approx(sim.rope.length(), 0.0001)
	assert_int(copy.damage.size()).is_equal(sim.damage.size())
	assert_int(copy.drops.size()).is_equal(sim.drops.size())
	assert_int(copy.ticks).is_equal(sim.ticks)
	# Both keep going identically (the copy's move in progress is finished at once).
	sim.move_left = 0
	var bot_a: MineBot = MineBot.new()
	var bot_b: MineBot = MineBot.new()
	for tick: int in 900:
		bot_a.decide(sim)
		sim.step(bot_a.move, bot_a.reel, false, false)
		bot_b.decide(copy)
		copy.step(bot_b.move, bot_b.reel, false, false)
	assert_object(copy.cell).is_equal(sim.cell)
	assert_int(copy.banked).is_equal(sim.banked)


func test_snapshot_keeps_hazards_and_relics() -> void:
	var sim: MineSim = _sim({"dynamite": 2})
	sim.relics.append(RelicTable.LUNG)
	sim.world.set_tile(X, 3, Tiles.GAS)
	_go(sim, Vector2i.DOWN, 5)
	sim.step(Vector2i.ZERO, false, false, true)
	sim.wobbles.append(Vector3i(3, 3, 20))
	sim.rocks.append(Vector4i(4, 4, Tiles.BOULDER, 3))
	sim.cable_cut = true
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(MineSnapshot.save(sim)))
	var copy: MineSim = MineSnapshot.restore(parsed)
	assert_int(copy.bombs.size()).is_equal(1)
	assert_int(copy.wobbles.size()).is_equal(1)
	assert_int(copy.rocks.size()).is_equal(1)
	assert_int(copy.gas.size()).is_equal(sim.gas.size())
	assert_bool(copy.relics.has(RelicTable.LUNG)).is_true()
	assert_bool(copy.cable_cut).is_true()
	assert_int(copy.gear.air_ticks).is_equal(Loadout.from_levels(sim.levels, sim.relics).air_ticks)


func test_snapshot_rejects_broken_data() -> void:
	assert_object(MineSnapshot.restore({})).is_null()
	assert_object(MineSnapshot.restore({"format": 1, "tiles": "AAAA"})).is_null()
	var sim: MineSim = _sim()
	var data: Dictionary = MineSnapshot.save(sim)
	data["rope"] = []
	assert_object(MineSnapshot.restore(data)).is_null()
	data = MineSnapshot.save(sim)
	data["cell"] = [3, 9]
	assert_object(MineSnapshot.restore(data)).is_null()
	data = MineSnapshot.save(sim)
	data["format"] = 99
	assert_object(MineSnapshot.restore(data)).is_null()
