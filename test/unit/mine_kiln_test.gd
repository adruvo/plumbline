extends GdUnitTestSuite
## The cable rules and the Kiln: MineCable (sawing, stretch, weight, heat, splicing),
## MineFluids (water, lava, vents), MineItems (rooms, items, relics) and MineAir.

const X: int = MineWorld.SHAFT_X
const DEEP: int = 80


## One kind of rock everywhere, bedrock borders.
func _world(fill: int = Tiles.DIRT) -> MineWorld:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(fill)
	for y: int in MineWorld.HEIGHT:
		world.set_tile(0, y, Tiles.BEDROCK)
		world.set_tile(MineWorld.WIDTH - 1, y, Tiles.BEDROCK)
	return world


func _open(world: MineWorld, from: Vector2i, to: Vector2i) -> void:
	for y: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			world.set_tile(x, y, Tiles.EMPTY)


func _sim(world: MineWorld, cable: int = CableTable.LINE, levels: Dictionary = {}) -> MineSim:
	var sim: MineSim = MineSim.new(1, levels, world, cable)
	sim.air = 1000000.0
	return sim


func _hold(sim: MineSim, move: Vector2i, ticks: int, reel: bool = false) -> Array[int]:
	var seen: Array[int] = []
	for tick: int in ticks:
		sim.step(move, reel, false, false)
		for event: Vector4i in sim.events:
			seen.append(event.x)
	return seen


func _go(sim: MineSim, move: Vector2i, cells: int) -> Array[int]:
	var seen: Array[int] = []
	for cell: int in cells:
		var from: Vector2i = sim.cell
		for tick: int in 600:
			seen.append_array(_hold(sim, move, 1))
			if sim.cell != from:
				break
		while sim.move_left > 0:
			seen.append_array(_hold(sim, Vector2i.ZERO, 1))
	return seen


## Puts the miner and his cable straight into the Kiln, hanging from the station.
func _kiln(world: MineWorld, cable: int = CableTable.LINE) -> MineSim:
	_open(
		world,
		Vector2i(1, MineWorld.LAYER3_ROW),
		Vector2i(MineWorld.WIDTH - 2, MineWorld.KILN_ROW - 1)
	)
	var sim: MineSim = _sim(world, cable, {"cable": 5})
	sim.begin_at_station()
	return sim


## An L shaped tunnel in the shale: down, then right, so the cable bends around one tile.
func _bend(cable: int, first_row: int) -> MineSim:
	var world: MineWorld = _world(Tiles.SHALE)
	_open(world, Vector2i(X, 0), Vector2i(X, first_row))
	_open(world, Vector2i(X, first_row), Vector2i(X + 12, first_row))
	var sim: MineSim = _sim(world, cable, {"cable": 5})
	_go(sim, Vector2i.DOWN, first_row + 1)
	_go(sim, Vector2i.RIGHT, 12)
	return sim


func test_reeling_saws_through_the_shale_at_a_bend() -> void:
	var row: int = MineWorld.LAYER2_ROW + 4
	var sim: MineSim = _bend(CableTable.LINE, row)
	var corner: Vector2i = sim.rope.corner_tile(sim.rope.points.size() - 1)
	assert_object(corner).is_equal(Vector2i(X + 1, row - 1))
	var bends: int = sim.rope.corner_count()
	var before: float = sim.rope.length()
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, 200, true)
	assert_array(seen).contains([MineSim.Ev.SAW, MineSim.Ev.SAWN])
	assert_bool(sim.world.is_solid(corner.x, corner.y)).is_false()
	assert_int(sim.tally.get("sawn", 0)).is_greater_equal(1)
	assert_int(bends).is_equal(1)
	assert_float(sim.rope.length()).is_less(before)


func test_a_chain_saws_twice_as_fast_and_dirt_is_not_sawn() -> void:
	var row: int = MineWorld.LAYER2_ROW + 4
	var counts: Array[int] = []
	for cable: int in [CableTable.LINE, CableTable.CHAIN]:
		var sim: MineSim = _bend(cable, row)
		var tile: Vector2i = sim.rope.corner_tile(sim.rope.points.size() - 1)
		var reeled: int = 0
		for tick: int in 2000:
			sim.step(Vector2i.ZERO, true, false, false)
			for event: Vector4i in sim.events:
				reeled += 1 if event.x == MineSim.Ev.REEL else 0
			if not sim.world.is_solid(tile.x, tile.y):
				break
		counts.append(reeled)
	assert_int(counts[1]).is_less(counts[0])
	assert_bool(Tiles.sawable(Tiles.DIRT, 1, false)).is_false()
	assert_bool(Tiles.sawable(Tiles.DIRT, 1, true)).is_true()
	assert_bool(Tiles.sawable(Tiles.GOLD, 2, false)).is_true()
	assert_bool(Tiles.sawable(Tiles.GOLD, 1, false)).is_false()
	assert_bool(Tiles.sawable(Tiles.BEDROCK, 2, true)).is_false()


func test_the_spring_line_stretches_slows_and_snaps_back() -> void:
	var world: MineWorld = _world()
	_open(world, Vector2i(X, 0), Vector2i(X, 40))
	var sim: MineSim = _sim(world, CableTable.SPRING)
	var limit: float = MineCable.limit(sim)
	assert_float(limit).is_equal_approx(17.0, 0.01)
	_hold(sim, Vector2i.DOWN, 2000)
	assert_float(sim.rope.length()).is_greater(limit + 3.0)
	assert_float(sim.rope.length()).is_less_equal(MineCable.reach(sim) + 0.001)
	assert_float(MineCable.strain(sim, sim.rope.length())).is_greater(0.6)
	assert_int(MineCable.drag(sim, sim.rope.length(), Vector2i.DOWN)).is_greater(3)
	assert_float(sim.cable_left()).is_equal(0.0)
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, 900)
	assert_array(seen).contains([MineSim.Ev.RECOIL])
	assert_float(sim.rope.length()).is_less_equal(limit)


func test_a_chain_is_heavy_on_the_way_up_and_easy_on_the_way_down() -> void:
	var sim: MineSim = _sim(_world(), CableTable.CHAIN)
	assert_int(MineCable.drag(sim, 60.0, Vector2i.UP)).is_greater(1)
	assert_int(MineCable.drag(sim, 60.0, Vector2i.DOWN)).is_less(0)
	assert_int(sim.sheath_left).is_equal(2)
	assert_bool(sim.cut_cable(sim.cell)).is_false()
	assert_bool(sim.cut_cable(sim.cell)).is_false()
	assert_bool(sim.cut_cable(sim.cell)).is_true()


func test_a_cut_line_is_spliced_at_the_broken_end() -> void:
	var world: MineWorld = _world()
	_open(world, Vector2i(X, 0), Vector2i(X, 14))
	var sim: MineSim = _sim(world)
	_go(sim, Vector2i.DOWN, 12)
	assert_bool(sim.cut_cable(Vector2i(X, 6))).is_true()
	assert_object(sim.stump).is_not_null()
	assert_int(sim.stump.end_cell().y).is_equal(5)
	_go(sim, Vector2i.UP, 3)
	assert_bool(sim.cable_cut).is_true()
	var seen: Array[int] = _go(sim, Vector2i.UP, 3)
	assert_array(seen).contains([MineSim.Ev.SPLICE])
	assert_bool(sim.cable_cut).is_false()
	assert_float(MineCable.limit(sim)).is_equal(20.0 - CableTable.SPLICE_LOSS)
	_go(sim, Vector2i.UP, 8)
	assert_bool(sim.at_surface()).is_true()
	assert_float(MineCable.limit(sim)).is_equal(20.0)


func test_an_end_that_lies_in_lava_is_not_tied_before_it_sets() -> void:
	var world: MineWorld = _world()
	_open(world, Vector2i(X, 0), Vector2i(X, 14))
	var sim: MineSim = _sim(world)
	_go(sim, Vector2i.DOWN, 10)
	sim.cut_cable(Vector2i(X, 6))
	assert_bool(sim.cable_cut).is_true()
	sim.lava[MineWorld.index(X, 3)] = 100
	sim.cell = sim.stump.end_cell()
	MineCable.try_splice(sim)
	assert_bool(sim.cable_cut).is_true()
	sim.lava.clear()
	MineCable.try_splice(sim)
	assert_bool(sim.cable_cut).is_false()


func test_other_cables_need_the_knife_to_splice() -> void:
	var world: MineWorld = _world()
	_open(world, Vector2i(X, 0), Vector2i(X, 14))
	var sim: MineSim = _sim(world, CableTable.SPRING)
	_go(sim, Vector2i.DOWN, 10)
	sim.cut_cable(Vector2i(X, 5))
	assert_object(sim.stump).is_null()
	# The knife knots pitons on every cable, so it is offered on the splice line too.
	assert_bool(RelicTable.is_useful(RelicTable.KNIFE, 1, CableTable.LINE)).is_true()
	assert_bool(RelicTable.is_useful(RelicTable.KNIFE, 1, CableTable.SPRING)).is_true()
	assert_bool(RelicTable.is_useful(RelicTable.COIL, 1, CableTable.LINE)).is_false()


func test_hot_rock_heats_the_cable_until_it_burns_through() -> void:
	var world: MineWorld = _world(Tiles.BASALT)
	_open(world, Vector2i(X, MineWorld.LAYER3_ROW), Vector2i(X, DEEP))
	for y: int in range(MineWorld.KILN_ROW + 1, DEEP):
		world.set_tile(X - 1, y, Tiles.HOTROCK)
	var sim: MineSim = _kiln(world)
	_go(sim, Vector2i.DOWN, DEEP - MineWorld.STATION.y)
	assert_float(sim.heat).is_greater(0.0)
	assert_int(sim.hot_cells.size()).is_greater(8)
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, 2000)
	assert_array(seen).contains([MineSim.Ev.HEAT_WARN, MineSim.Ev.BURN, MineSim.Ev.CUT])
	assert_bool(sim.cable_cut).is_true()
	assert_int(sim.tally.get("heat_peak", 0)).is_equal(100)


func test_a_cool_route_cools_the_cable_and_the_jacket_never_makes_it_immune() -> void:
	var world: MineWorld = _world(Tiles.BASALT)
	_open(world, Vector2i(X, MineWorld.LAYER3_ROW), Vector2i(X, DEEP))
	var sim: MineSim = _kiln(world)
	_go(sim, Vector2i.DOWN, 10)
	sim.heat = 0.5
	_hold(sim, Vector2i.ZERO, 400)
	assert_float(sim.heat).is_less(0.3)
	var best: int = UpgradeTable.max_level(UpgradeTable.JACKET)
	assert_float(UpgradeTable.value(UpgradeTable.JACKET, best)).is_greater(0.3)


func test_magma_runs_down_the_tunnel_burns_the_cable_and_sets() -> void:
	var world: MineWorld = _world(Tiles.BASALT)
	_open(world, Vector2i(X, MineWorld.LAYER3_ROW), Vector2i(X, DEEP))
	world.set_tile(X - 1, 70, Tiles.MAGMA)
	var sim: MineSim = _kiln(world)
	_go(sim, Vector2i.DOWN, DEEP - MineWorld.STATION.y)
	sim.break_tile(Vector2i(X - 1, 70), false)
	assert_int(sim.lava.size()).is_equal(1)
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, 200)
	assert_array(seen).contains([MineSim.Ev.BURN, MineSim.Ev.CUT])
	assert_int(sim.lava.size()).is_between(2, MineFluids.LAVA_VOLUME + 1)
	seen = _hold(sim, Vector2i.ZERO, MineFluids.LAVA_TICKS + 200)
	assert_array(seen).contains([MineSim.Ev.HARDEN])
	assert_int(sim.lava.size()).is_equal(0)
	assert_int(sim.world.count_of(Tiles.SLAG)).is_greater(0)
	assert_bool(sim.world.is_solid(sim.cell.x, sim.cell.y)).is_false()


func test_vents_blow_on_a_beat_after_a_warning() -> void:
	var world: MineWorld = _world(Tiles.BASALT)
	_open(world, Vector2i(X, MineWorld.LAYER3_ROW), Vector2i(X, 72))
	world.set_tile(X, 73, Tiles.VENT)
	var sim: MineSim = _kiln(world)
	var vent: Vector2i = Vector2i(X, 73)
	assert_array(sim.vents).contains([vent])
	assert_int(MineFluids.jet_cells(sim, vent).size()).is_equal(MineFluids.VENT_REACH)
	_go(sim, Vector2i.DOWN, 72 - MineWorld.STATION.y)
	var warned_at: int = -1
	var blown_at: int = -1
	var hurt: bool = false
	for tick: int in MineFluids.VENT_PERIOD * 2:
		sim.step(Vector2i.ZERO, false, false, false)
		for event: Vector4i in sim.events:
			if event.x == MineSim.Ev.VENT_WARN and warned_at < 0:
				warned_at = sim.ticks
			if event.x == MineSim.Ev.VENT and warned_at >= 0 and blown_at < 0:
				blown_at = sim.ticks
			hurt = hurt or event.x == MineSim.Ev.SCALD
	assert_int(blown_at - warned_at).is_equal(MineFluids.VENT_WARN)
	assert_bool(hurt).is_true()
	assert_float(sim.heat).is_greater(0.0)


func test_water_falls_slows_the_miner_and_turns_lava_to_rock() -> void:
	var world: MineWorld = _world(Tiles.BASALT)
	_open(world, Vector2i(5, 10), Vector2i(5, 20))
	world.water = PackedInt32Array([MineWorld.index(5, 10)])
	var sim: MineSim = _sim(world)
	sim.lava[MineWorld.index(5, 20)] = 400
	_hold(sim, Vector2i.ZERO, 200)
	assert_int(sim.water.size()).is_equal(0)
	assert_int(sim.world.tile(5, 20)).is_equal(Tiles.SLAG)
	sim.cell = Vector2i(5, 12)
	sim.water[MineWorld.index(5, 12)] = 1
	assert_bool(sim.in_water()).is_true()
	assert_float(MineAir.drain(sim)).is_equal(MineSim.WATER_DRAIN)


func test_the_station_takes_over_the_cable_and_sells() -> void:
	var world: MineWorld = _world(Tiles.SHALE)
	_open(world, Vector2i(X + 6, 0), Vector2i(X + 6, MineWorld.LAYER3_ROW))
	_open(world, Vector2i(X, 0), Vector2i(X + 6, 0))
	_open(
		world,
		Vector2i(1, MineWorld.LAYER3_ROW),
		Vector2i(MineWorld.WIDTH - 2, MineWorld.KILN_ROW - 1)
	)
	var sim: MineSim = _sim(world, CableTable.LINE, {"cable": 5})
	_go(sim, Vector2i.DOWN, 1)
	_go(sim, Vector2i.RIGHT, 6)
	var seen: Array[int] = _go(sim, Vector2i.DOWN, MineWorld.LAYER3_ROW)
	assert_array(seen).contains([MineSim.Ev.LAYER, MineSim.Ev.STATION])
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)
	assert_object(sim.anchor).is_equal(MineWorld.STATION)
	assert_float(sim.rope.length()).is_less(9.0)
	assert_bool(sim.at_base()).is_false()
	sim.cargo[0] = 2
	_go(sim, Vector2i.LEFT, 5)
	assert_bool(sim.at_base()).is_true()
	assert_int(sim.banked).is_equal(MineSim.WIN_BONUS + 2 * Tiles.ORE_VALUE[0])
	assert_int(sim.dives).is_equal(1)


func test_rooms_and_items_count_when_the_miner_gets_there() -> void:
	var world: MineWorld = _world()
	_open(world, Vector2i(X, 0), Vector2i(X, 12))
	world.rooms.append(Vector4i(RoomTable.CAMP, X - 2, 5, 0))
	world.items[MineWorld.index(X, 2)] = RoomTable.Item.SPARE_CABLE
	world.items[MineWorld.index(X, 3)] = RoomTable.Item.DYNAMITE
	world.items[MineWorld.index(X, 4)] = RoomTable.Item.STRONGBOX
	var sim: MineSim = _sim(world)
	var seen: Array[int] = _go(sim, Vector2i.DOWN, 8)
	assert_array(seen).contains([MineSim.Ev.ITEM, MineSim.Ev.ROOM])
	assert_int(sim.tally["rooms"]).is_equal(1)
	assert_float(MineCable.limit(sim)).is_equal(20.0 + RoomTable.SPARE_CABLE)
	assert_int(sim.dynamite_left).is_equal(2)
	assert_bool(sim.carries_strongbox).is_true()
	_go(sim, Vector2i.UP, 8)
	assert_int(sim.tally["strongbox"]).is_equal(1)
	assert_int(sim.tally["rooms"]).is_equal(1)


func test_the_survey_map_shows_rooms() -> void:
	var blind: MineSim = MineSim.new(4)
	var mapped: MineSim = MineSim.new(4, {"survey": 1})
	assert_int(mapped.light.explored_count()).is_greater(blind.light.explored_count() + 20)


func test_relics_that_change_rules() -> void:
	var world: MineWorld = _world()
	_open(world, Vector2i(X, 0), Vector2i(X, 12))
	var sim: MineSim = _sim(world)
	sim.relics = PackedInt32Array(
		[RelicTable.HOOK, RelicTable.AIRPIN, RelicTable.CHARGE, RelicTable.BALLAST]
	)
	sim.set_levels({})
	assert_int(sim.gear.pitons).is_equal(1)
	assert_int(sim.gear.dynamite).is_equal(1)
	_go(sim, Vector2i.DOWN, 8)
	MineItems.add_drop(sim, sim.cell + Vector2i(2, 0), 1, 2)
	assert_int(sim.cargo[1]).is_equal(2)
	assert_int(MineHazards.blast_cells(sim, sim.cell).size()).is_equal(RelicTable.CHARGE_ROWS + 1)
	sim.step(Vector2i.ZERO, false, true, false)
	assert_float(MineAir.drain(sim)).is_equal(0.0)
	var empty: int = MineCable.reel_ticks(sim)
	sim.cargo[0] = 4
	assert_int(MineCable.reel_ticks(sim)).is_less(empty)


func test_the_bell_saves_the_first_blackout_only() -> void:
	var world: MineWorld = _world()
	_open(world, Vector2i(X, 0), Vector2i(X, 12))
	var sim: MineSim = _sim(world)
	sim.relics = PackedInt32Array([RelicTable.BELL])
	sim.set_levels({})
	_go(sim, Vector2i.DOWN, 5)
	sim.cargo[0] = 3
	sim.air = 1.0
	assert_array(_hold(sim, Vector2i.ZERO, 3)).contains([MineSim.Ev.RESCUE])
	assert_bool(sim.at_surface()).is_true()
	assert_int(sim.banked).is_equal(0)
	_go(sim, Vector2i.DOWN, 5)
	sim.air = 1.0
	_hold(sim, Vector2i.ZERO, 3)
	assert_int(sim.state).is_equal(MineSim.State.LOST)


func test_the_beacon_sells_a_part_of_the_bag_after_a_blackout() -> void:
	var world: MineWorld = _world()
	_open(world, Vector2i(X, 0), Vector2i(X, 12))
	var sim: MineSim = _sim(world, CableTable.LINE, {"beacon": 2})
	_go(sim, Vector2i.DOWN, 5)
	sim.cargo[0] = 5
	sim.air = 1.0
	_hold(sim, Vector2i.ZERO, 3)
	assert_int(sim.state).is_equal(MineSim.State.LOST)
	assert_int(sim.banked).is_equal(roundi(5.0 * float(Tiles.ORE_VALUE[0]) * 0.6))


func test_geode_turns_a_boulder_into_ore_and_crystals_shatter_together() -> void:
	var world: MineWorld = _world()
	_open(world, Vector2i(5, 9), Vector2i(5, 12))
	world.set_tile(5, 8, Tiles.BOULDER)
	for x: int in range(10, 14):
		world.set_tile(x, 10, Tiles.CRYSTAL)
	var sim: MineSim = _sim(world)
	sim.relics = PackedInt32Array([RelicTable.GEODE])
	sim.set_levels({})
	MineDig.loosen_above(sim, Vector2i(5, 9))
	_hold(sim, Vector2i.ZERO, 120)
	assert_int(sim.drops.size()).is_equal(1)
	assert_int(sim.world.count_of(Tiles.BOULDER)).is_equal(0)
	sim.break_tile(Vector2i(11, 10), false)
	assert_int(sim.world.count_of(Tiles.CRYSTAL)).is_equal(0)


func test_a_descent_in_the_kiln_survives_the_save() -> void:
	var sim: MineSim = MineSim.new(21, {"cable": 4, "drill": 3, "tank": 3}, null, CableTable.SPRING)
	sim.begin_at_station()
	var bot: MineBot = MineBot.new()
	for tick: int in 2500:
		bot.decide(sim)
		sim.step(bot.move, bot.reel, false, false)
	sim.heat = 0.4
	sim.lava[MineWorld.index(3, 100)] = 99
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(MineSnapshot.save(sim)))
	var copy: MineSim = MineSnapshot.restore(parsed)
	assert_object(copy).is_not_null()
	assert_int(copy.cable).is_equal(CableTable.SPRING)
	assert_object(copy.anchor).is_equal(MineWorld.STATION)
	assert_int(copy.stations).is_greater(0)
	assert_float(copy.heat).is_equal_approx(0.4, 0.0001)
	assert_int(copy.items.size()).is_equal(sim.items.size())
	assert_int(copy.water.size()).is_equal(sim.water.size())
	assert_int(copy.lava.size()).is_equal(1)
	assert_int(copy.rooms.size()).is_equal(sim.rooms.size())
	assert_int(copy.drops.size()).is_equal(sim.drops.size())
	assert_dict(copy.tally).is_equal(sim.tally)
	assert_float(copy.rope.length()).is_equal_approx(sim.rope.length(), 0.0001)


## Water that found no way on is left alone until the rock or the water changes.
func test_still_water_flows_again_as_soon_as_the_rock_opens() -> void:
	var world: MineWorld = _world()
	_open(world, Vector2i(5, 10), Vector2i(8, 11))
	var sim: MineSim = _sim(world)
	for x: int in range(5, 9):
		sim.water[MineWorld.index(x, 11)] = 1
	_hold(sim, Vector2i.ZERO, 600)
	assert_int(sim.water_rest.z).is_greater_equal(2)
	assert_bool(sim.water.has(MineWorld.index(5, 11))).is_true()
	world.set_tile(5, 12, Tiles.EMPTY)
	_hold(sim, Vector2i.ZERO, 600)
	assert_bool(sim.water.has(MineWorld.index(5, 12))).is_true()
	assert_int(sim.water.size()).is_equal(4)
