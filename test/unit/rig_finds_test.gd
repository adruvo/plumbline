extends GdUnitTestSuite
## RigFinds and RigCraft: how the pieces of the rigging come to the miner, and how a bot uses them.


func _career_mine(kit: Dictionary) -> MineSim:
	var sim: MineSim = MineSim.new(7, kit, MineWorld.generate_charted(7))
	sim.goal_layer = 9
	sim.blind = true
	sim.tales.open = true
	return sim


func test_the_old_line_is_laid_for_who_has_sent_a_bag_up() -> void:
	var sim: MineSim = _career_mine({"cable": 3, "drill": 3})
	RigFinds.next(sim)
	assert_object(sim.rigging.old).is_null()
	sim.set_levels({"cable": 3, "drill": 3, "runner": 1})
	RigFinds.next(sim)
	assert_object(sim.rigging.old).is_not_null()
	var line: FixedLine = sim.rigging.old
	assert_int(line.bends.size()).is_greater_equal(2)
	for cell: Vector2i in line.way:
		assert_bool(sim.world.is_solid(cell.x, cell.y)).is_false()
	var at: int = MineWorld.index(line.hitch().x, line.hitch().y)
	assert_int(sim.items[at]).is_equal(RoomTable.Item.IRONS)


func test_touching_it_ties_his_cable_and_the_irons_are_at_its_end() -> void:
	var sim: MineSim = _career_mine({"cable": 3, "drill": 5, "tank": 5, "runner": 1})
	RigFinds.next(sim)
	var line: FixedLine = sim.rigging.old
	var top: Vector2i = line.way[0]
	RigBench.go(sim, Vector2i.DOWN, top.y)
	while sim.cell.x != top.x:
		RigBench.go(sim, Vector2i(signi(top.x - sim.cell.x), 0), 1)
	RigBench.go(sim, Vector2i.DOWN, 1)
	assert_int(sim.rigging.lines.size()).is_equal(2)
	assert_object(sim.rigging.old).is_null()
	assert_bool(sim.rigging.lines[1].old).is_true()
	var out: float = sim.cable_used()
	sim.rigging.follows = true
	for tick: int in 400:
		sim.step(Vector2i.DOWN, false, false, false)
		if sim.gear.rig > 0:
			break
	assert_int(sim.gear.rig).is_equal(RigTable.HITCH)
	assert_float(sim.cable_used()).is_equal_approx(out, 0.01)
	assert_int(sim.pitons_left).is_equal(sim.gear.pitons)
	var profile: Profile = Profile.new()
	RigFinds.keep(profile, sim)
	assert_int(RigTable.level_of(profile.levels)).is_equal(RigTable.HITCH)


func test_the_irons_lie_at_the_winch_after_two_trips_in_vain() -> void:
	var sim: MineSim = _career_mine({"cable": 3, "drill": 3, "runner": 1})
	for trip: int in RigFinds.PATIENCE + 1:
		RigFinds.next(sim)
	assert_int(sim.gear.rig).is_equal(RigTable.HITCH)


func test_the_halls_have_the_hoist_and_the_weight() -> void:
	var sim: MineSim = _career_mine({"cable": 5, "drill": 5})
	sim.stations = 2
	sim.begin_at_station(1)
	MineHalls.arrive(sim)
	assert_int(sim.gear.rig).is_equal(RigTable.HOIST)
	sim.begin_at_station(2)
	MineHalls.arrive(sim)
	assert_int(sim.gear.rig).is_equal(RigTable.WEIGHT)


func test_a_mine_outside_a_career_has_none_of_it() -> void:
	var sim: MineSim = MineSim.new(7, {"cable": 5, "drill": 5, "runner": 1})
	sim.stations = 1
	sim.begin_at_station(1)
	MineHalls.arrive(sim)
	RigFinds.next(sim)
	assert_int(sim.gear.rig).is_equal(0)
	assert_object(sim.rigging.old).is_null()


func test_the_bot_ties_a_long_way_when_it_turns_round() -> void:
	var sim: MineSim = RigBench.bent(Tiles.STONE, CableTable.LINE, 2)
	var bot: MineBot = MineBot.new()
	assert_bool(RigCraft.presses(bot, sim, false)).is_false()
	assert_bool(RigCraft.presses(bot, sim, true)).is_true()
	RigBench.press(sim, 1)
	assert_bool(RigCraft.presses(bot, sim, true)).is_true()
	RigBench.press(sim, 1)
	assert_bool(RigCraft.presses(bot, sim, true)).is_false()
	sim.cargo[0] = sim.gear.bag_size
	assert_bool(RigCraft.hoists(bot, sim)).is_true()
	bot.rigs = RigCraft.Use.NONE
	assert_bool(RigCraft.hoists(bot, sim)).is_false()


func test_careers_play_with_it_against_it_and_without() -> void:
	for use: RigCraft.Use in [RigCraft.Use.NONE, RigCraft.Use.WELL, RigCraft.Use.BADLY]:
		var career: Career = Career.new()
		career.rigs = use
		career.goal_layer = 4
		assert_bool(career.run(2, 60 * 60 * 60)).is_true()
		var tied: int = career.rigged.get("rig_tied", 0)
		assert_bool(tied > 0).is_equal(use != RigCraft.Use.NONE)
