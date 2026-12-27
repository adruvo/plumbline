extends GdUnitTestSuite
## RigRules and RigLoads: what the mine does to fixed lines, and what climbs them.

const X: int = MineWorld.SHAFT_X
const DOWN: Vector2i = Vector2i.DOWN


func _tied(ground: int, cable: int = CableTable.LINE, rig: int = 3) -> MineSim:
	var sim: MineSim = RigBench.bent(ground, cable, rig)
	RigBench.press(sim, 2)
	return sim


func _wait(sim: MineSim, ticks: int) -> void:
	for tick: int in ticks:
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.ZERO, false, false, false)


## Hot rock along a stretch of the first line.
func _heat(sim: MineSim, cells: int) -> void:
	for step: int in cells:
		var cell: Vector2i = sim.rigging.lines[0].way[-2 - step]
		sim.world.set_tile(cell.x - 1, cell.y, Tiles.HOTROCK)


## A line deep enough for the rules of the lower layers.
func _deep(rows: int, cable: int = CableTable.LINE, rig: int = 3) -> MineSim:
	var sim: MineSim = RigBench.sim_in(Tiles.STONE, cable, rig)
	sim.stations = 3
	sim.begin_at_station(rows)
	for at: int in sim.world.tiles.size():
		sim.world.tiles[at] = Tiles.STONE
	for y: int in range(sim.cell.y - 2, sim.cell.y + 1):
		sim.world.set_tile(X, y, Tiles.EMPTY)
	RigBench.go(sim, DOWN, 12)
	RigBench.press(sim, 2)
	return sim


func test_a_ride_saws_the_shale_a_line_bends_around() -> void:
	var sim: MineSim = _tied(Tiles.SHALE)
	assert_int(sim.rigging.lines[0].bends.size()).is_greater(0)
	for turn: int in 20:
		RigBench.reel(sim, 30)
		sim.rigging.follows = true
		for tick: int in 120:
			sim.step(DOWN, false, false, false)
			if sim.cell == sim.rigging.lines[0].hitch():
				break
	assert_int(sim.tally.get("rig_sawn", 0)).is_greater(0)
	assert_int(sim.tally.get("rig_x_line_shale", 0)).is_greater(0)


func test_a_weight_saws_any_rock_by_itself_until_the_line_is_straight() -> void:
	var sim: MineSim = _tied(Tiles.STONE)
	sim.cargo[0] = 10
	RigBench.press(sim, 1)
	assert_bool(sim.rigging.lines[0].has_weight()).is_true()
	assert_int(sim.cargo_count()).is_equal(2)
	var long: float = sim.rigging.lines[0].length
	RigBench.reel(sim, 30)
	_wait(sim, 60 * 200)
	assert_int(sim.rigging.lines[0].bends.size()).is_equal(0)
	assert_float(sim.rigging.lines[0].length).is_less(long)


func test_a_weight_comes_back_with_the_line() -> void:
	var sim: MineSim = _tied(Tiles.STONE)
	sim.cargo[1] = 8
	RigBench.press(sim, 2)
	assert_int(sim.rigging.lines.size()).is_equal(0)
	assert_int(sim.cargo[1]).is_equal(8)


func test_a_weight_pulls_him_up_faster() -> void:
	var plain: MineSim = _tied(Tiles.STONE)
	var heavy: MineSim = _tied(Tiles.STONE)
	heavy.cargo[0] = 8
	RigBench.press(heavy, 1)
	assert_int(RigBench.reel(heavy, 12)).is_less(RigBench.reel(plain, 12))


func test_hot_rock_burns_a_line_through_and_not_the_cable_beside_it() -> void:
	var sim: MineSim = _deep(1, CableTable.HEMP)
	RigBench.reel(sim, 30)
	_heat(sim, 10)
	_wait(sim, 400)
	assert_float(sim.rigging.lines[0].heat).is_greater(0.0)
	assert_float(sim.heat).is_equal(0.0)
	_wait(sim, 6000)
	assert_int(sim.rigging.lines.size()).is_equal(0)
	assert_int(sim.tally.get("rig_burnt", 0)).is_equal(1)


func test_a_few_hot_cells_do_a_line_no_harm() -> void:
	var sim: MineSim = _deep(1)
	RigBench.reel(sim, 30)
	_heat(sim, 2)
	_wait(sim, 3000)
	assert_float(sim.rigging.lines[0].heat).is_equal(0.0)


func test_a_common_line_holds_over_the_tear_and_others_are_gone() -> void:
	for cable: int in [CableTable.LINE, CableTable.HEMP]:
		var sim: MineSim = _tied(Tiles.STONE, cable)
		var line: FixedLine = sim.rigging.lines[0]
		RigBench.reel(sim, 30)
		RigRules.strike(sim, line.way[-3])
		var kept: int = 1 if cable == CableTable.LINE else 0
		assert_int(sim.rigging.lines.size()).is_equal(kept)
		assert_bool(sim.cable_cut).is_false()
		assert_float(sim.rigging.lost_length).is_greater(0.0)
		RigBench.press(sim, 2)
		sim.step(DOWN, false, false, false)
		RigBench.go(sim, DOWN, 1)
		RigBench.reel(sim, 3)
		assert_float(sim.rigging.lost_length).is_equal(0.0)


func test_new_irons_come_off_the_sale_but_never_more_than_half() -> void:
	var sim: MineSim = _tied(Tiles.STONE)
	RigRules.part(sim, sim.rigging.lines[0], sim.rigging.lines[0].way[1], MineRigging.Sign.PARTED)
	var bill: int = sim.rigging.owes
	assert_int(bill).is_greater(0)
	assert_int(RigHands.after_the_bill(sim, bill)).is_equal(bill - bill / 2)
	assert_int(RigHands.after_the_bill(sim, bill * 10)).is_equal(bill * 10 - (bill - bill / 2))
	assert_int(RigHands.after_the_bill(sim, 100)).is_equal(100)


func test_no_rock_parts_a_chain() -> void:
	var sim: MineSim = _tied(Tiles.STONE, CableTable.CHAIN)
	RigRules.strike(sim, sim.rigging.lines[0].way[4])
	assert_int(sim.rigging.lines.size()).is_equal(1)


func test_who_hangs_below_the_tear_loses_his_cable_unless_a_sheath_takes_it() -> void:
	var sim: MineSim = _tied(Tiles.STONE, CableTable.HEMP)
	RigRules.strike(sim, sim.rigging.lines[0].way[4])
	assert_bool(sim.cable_cut).is_true()
	assert_int(sim.rigging.lines.size()).is_equal(0)
	var safe: MineSim = _tied(Tiles.STONE, CableTable.HEMP)
	safe.sheath_left = 1
	RigRules.strike(safe, safe.rigging.lines[0].way[4])
	assert_bool(safe.cable_cut).is_false()
	assert_int(safe.rigging.lines.size()).is_equal(1)


func test_a_line_takes_the_lines_below_it_along() -> void:
	var sim: MineSim = _tied(Tiles.STONE, CableTable.HEMP)
	RigBench.go(sim, DOWN, 5)
	RigBench.press(sim, 2)
	RigBench.reel(sim, 40)
	assert_int(sim.rigging.lines.size()).is_equal(2)
	RigRules.strike(sim, sim.rigging.lines[0].way[4])
	assert_int(sim.rigging.lines.size()).is_equal(0)
	assert_int(sim.rigging.lost_irons).is_equal(2)


func test_every_ride_wears_a_line_of_hemp() -> void:
	var sim: MineSim = _tied(Tiles.STONE, CableTable.HEMP)
	var before: float = sim.rigging.lines[0].wear
	RigBench.reel(sim, 14)
	assert_float(sim.rigging.lines[0].wear).is_greater(before)


func test_a_root_line_grows_on_and_costs_less() -> void:
	var sim: MineSim = _tied(Tiles.STONE, CableTable.ROOT)
	var before: float = sim.cable_used()
	_wait(sim, int(RigTable.GROW_TICKS) + 60)
	assert_float(sim.cable_used()).is_equal_approx(before * RigTable.GROWN_COST, 0.3)


func test_magnets_hold_a_line_but_not_one_with_a_weight() -> void:
	var sim: MineSim = _deep(2)
	var line: FixedLine = sim.rigging.lines[0]
	var free: float = sim.cable_used()
	for step: int in range(3, 9):
		sim.world.set_tile(line.way[step].x + 1, line.way[step].y, Tiles.MAGNET)
	sim.rigging.renew(sim)
	assert_float(sim.cable_used()).is_greater(free + 3.0)
	sim.cargo[0] = 8
	RigBench.press(sim, 1)
	assert_float(sim.cable_used()).is_equal_approx(free, 0.01)


func test_the_living_rock_stays_open_along_a_line() -> void:
	var sim: MineSim = _deep(3)
	var line: FixedLine = sim.rigging.lines[0]
	RigBench.reel(sim, 40)
	_wait(sim, MineLiving.BEAT * (MineLiving.HEAL_BEATS + 3))
	for cell: Vector2i in line.way:
		assert_bool(sim.world.is_solid(cell.x, cell.y)).is_false()
	assert_int(sim.rigging.lines.size()).is_equal(1)


func test_a_valve_stays_open_on_a_line_with_a_weight() -> void:
	var sim: MineSim = _deep(3)
	var valve: Vector2i = sim.rigging.lines[0].way[5]
	sim.valves.append(valve)
	while MineLiving.valve_phase(sim, valve) != 2:
		_wait(sim, 1)
	assert_bool(MineLiving.blocks(sim, valve)).is_true()
	sim.cargo[0] = 8
	RigBench.press(sim, 1)
	while MineLiving.valve_phase(sim, valve) != 2:
		_wait(sim, 1)
	assert_bool(MineLiving.blocks(sim, valve)).is_false()


func test_hunters_part_heat_and_hold_a_line() -> void:
	var sim: MineSim = _tied(Tiles.STONE, CableTable.HEMP)
	var line: FixedLine = sim.rigging.lines[0]
	RigBench.reel(sim, 40)
	assert_bool(RigRules.bitten(sim, line.way[6], HunterTable.Kind.SALAMANDER)).is_true()
	assert_float(line.heat).is_greater(0.5)
	RigRules.bitten(sim, line.way[6], HunterTable.Kind.CRAB)
	assert_int(line.clamped).is_greater(0)
	RigRules.bitten(sim, line.way[6], HunterTable.Kind.MOLE)
	assert_int(sim.rigging.lines.size()).is_equal(0)
	assert_bool(RigRules.bitten(sim, line.way[6], HunterTable.Kind.MOLE)).is_false()


func test_a_tone_runs_through_the_whole_net() -> void:
	var sim: MineSim = _tied(Tiles.STONE)
	RigBench.reel(sim, 3)
	RigBench.go(sim, Vector2i.LEFT, 5)
	RigBench.press(sim, 2)
	var cells: Array[Vector2i] = RigRules.tone(sim)
	assert_bool(cells.has(sim.rigging.lines[0].hitch())).is_true()
	assert_vector(cells[0]).is_equal(sim.cell)


func test_the_bag_of_a_runner_changes_onto_the_line() -> void:
	var sim: MineSim = RigBench.bent(Tiles.STONE, CableTable.LINE, 1)
	sim.levels["runner"] = 2
	sim.set_levels(sim.levels)
	RigBench.press(sim, 2)
	RigBench.go(sim, DOWN, 4)
	sim.cargo[2] = 5
	sim.send_now = true
	_wait(sim, 1)
	assert_int(sim.runner.loads.size()).is_equal(1)
	_wait(sim, 90)
	assert_int(sim.rigging.loads.all.size()).is_equal(1)
	_wait(sim, 600)
	assert_int(sim.rigging.loads.all.size()).is_equal(0)
	assert_int(sim.banked).is_equal(5 * Tiles.ORE_VALUE[2])


func test_the_hoist_takes_one_bag_and_no_hook() -> void:
	var sim: MineSim = _tied(Tiles.STONE, CableTable.LINE, RigTable.HOIST)
	sim.cargo[2] = 5
	sim.send_now = true
	_wait(sim, 1)
	assert_int(sim.runner.sent).is_equal(0)
	assert_int(sim.cargo_count()).is_equal(0)
	assert_int(sim.rigging.loads.all.size()).is_equal(1)
	sim.cargo[2] = 5
	assert_str(RigLoads.refusal(sim)).is_equal("GAME_HOIST_BUSY")
	_wait(sim, 900)
	assert_int(sim.banked).is_equal(5 * Tiles.ORE_VALUE[2])
	assert_str(RigLoads.refusal(sim)).is_empty()


func test_the_hoist_does_not_run_on_a_line_in_the_heat() -> void:
	var sim: MineSim = _tied(Tiles.STONE, CableTable.LINE, RigTable.HOIST)
	sim.cargo[2] = 5
	sim.rigging.line_at(sim.cell).load = RigTable.HEAT_FREE + 1.0
	assert_str(RigLoads.refusal(sim)).is_equal("GAME_HOIST_HOT")
	var above: Vector2i = sim.rigging.line_at(sim.cell).way[-2]
	assert_float(sim.rigging.pace(sim.cell, above)).is_equal(1.0)
	sim.rigging.line_at(sim.cell).load = RigTable.HEAT_FREE
	assert_float(sim.rigging.pace(sim.cell, above)).is_equal(RigTable.SLIDE)
	assert_str(RigLoads.refusal(sim)).is_empty()


func test_glass_carries_neither_weight_nor_hoist() -> void:
	var sim: MineSim = _tied(Tiles.STONE, CableTable.GLASS)
	sim.cargo[0] = 9
	assert_str(RigLoads.refusal(sim)).is_equal("GAME_HOIST_NONE")
	assert_int(RigHands.press_does(sim)).is_equal(RigHands.Press.UNTIE)


func test_twelve_lines_are_the_most_and_quick_enough() -> void:
	var sim: MineSim = RigBench.sim_in(Tiles.STONE, CableTable.LINE, 3)
	sim.gear.cable_length = 900.0
	sim.gear.pitons = 40
	sim.pitons_left = 40
	for turn: int in 14:
		RigBench.go(sim, Vector2i.RIGHT if turn % 2 == 0 else Vector2i.LEFT, 5)
		RigBench.go(sim, DOWN, 3)
		RigBench.press(sim, 2)
	assert_int(sim.rigging.lines.size()).is_equal(RigTable.MOST_LINES)
	var from: int = Time.get_ticks_usec()
	for tick: int in 600:
		sim.rigging.update(sim)
	assert_int((Time.get_ticks_usec() - from) / 600).is_less(400)
