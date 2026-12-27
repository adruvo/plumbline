extends GdUnitTestSuite
## The lodes of RigLodes: how they get into a mine and how a lump gets out of it.


func _career_mine(kit: Dictionary, number: int = 7) -> MineSim:
	var sim: MineSim = MineSim.new(number, kit, MineWorld.generate_charted(number))
	sim.tales.open = true
	sim.blind = true
	return sim


## Ore in the rock, without what lies in the room that was built last.
func _ore_in(sim: MineSim, room: Vector4i = Vector4i.ZERO) -> int:
	var count: int = 0
	for kind: int in sim.world.tiles:
		count += 1 if Tiles.ore_index(kind) >= 0 else 0
	if room == Vector4i.ZERO:
		return count
	var size: Vector2i = RoomTable.size(room.x)
	for y: int in size.y:
		for x: int in size.x:
			count -= 1 if Tiles.ore_index(sim.world.tile(room.y + x, room.z + y)) >= 0 else 0
	return count


## He stands in a gallery beside the shaft, in the cell of a lump.
func _at_a_lump(cable: int = CableTable.LINE) -> MineSim:
	var sim: MineSim = RigBench.sim_in(Tiles.STONE, cable)
	RigBench.go(sim, Vector2i.DOWN, 8)
	RigBench.go(sim, Vector2i.RIGHT, 3)
	var ores: PackedInt32Array = RigLoads.pieces([10, 4])
	sim.rigging.lodes.put(sim.cell + Vector2i.RIGHT, ores)
	RigBench.go(sim, Vector2i.RIGHT, 1)
	return sim


func test_the_way_into_every_lump_room_is_open() -> void:
	for layer: int in range(LodeTable.FIRST_LAYER, 6):
		var kind: int = LodeTable.lump_room(layer)
		assert_bool(LodeTable.is_lump_room(kind) and LodeTable.is_lode_room(kind)).is_true()
		var size: Vector2i = RoomTable.size(kind)
		var door: Vector2i = Vector2i(-1, 0)
		for x: int in size.x:
			door.x = x if ".v".contains(RoomTable.mark(kind, x, 0)) else door.x
		var seen: Array[Vector2i] = [door]
		var bends: int = 0
		for at: Vector2i in seen:
			for way: Vector2i in MineSim.DIRS:
				var next: Vector2i = at + way
				var inside: bool = Rect2i(Vector2i.ZERO, size).has_point(next)
				if inside and not seen.has(next) and RoomTable.mark(kind, next.x, next.y) == ".":
					seen.append(next)
					bends += 1 if way.x != 0 else 0
		assert_bool(seen.has(LodeTable.LUMP_AT[layer - 1])).is_true()
		assert_int(bends).is_greater(1)
	assert_bool(LodeTable.is_lode_room(RoomTable.SEAM)).is_true()


func test_a_lode_takes_nothing_from_the_rock_around_it() -> void:
	for is_seam: bool in [false, true]:
		var sim: MineSim = _career_mine({"cable": 3, "drill": 3})
		sim.max_depth = 45
		var before: int = _ore_in(sim)
		assert_bool(RigLodes.lay_out(sim, is_seam, sim.max_depth)).is_true()
		# What gave way to it is made good in ore.
		assert_int(_ore_in(sim, sim.rooms[-1])).is_greater_equal(before)
		var kind: int = sim.rooms[-1].x
		assert_int(kind).is_equal(RoomTable.SEAM if is_seam else RoomTable.SUMP)


func test_nearly_every_mine_has_room_for_one_in_every_layer() -> void:
	var found: int = 0
	for number: int in range(1, 9):
		for layer: int in range(2, 6):
			var sim: MineSim = _career_mine({"cable": 3, "drill": 3}, number)
			if layer > 2:
				sim.begin_at_station(layer - 2)
			sim.max_depth = maxi(sim.anchor.y, 0) + 40
			var old: Array[Vector4i] = sim.rooms.duplicate()
			if not RigLodes.lay_out(sim, number % 3 == 0, sim.max_depth):
				continue
			found += 1
			var room: Vector4i = sim.rooms[-1]
			var area: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
			assert_int(MineWorld.layer_of(area.position.y)).is_equal(layer)
			for other: Vector4i in sim.rooms.slice(0, -1):
				var there: Rect2i = Rect2i(Vector2i(other.y, other.z), RoomTable.size(other.x))
				assert_bool(area.intersects(there)).is_false()
			for other: Vector4i in old:
				if not sim.rooms.has(other):
					assert_bool(LodeTable.GIVES_WAY.has(other.x)).is_true()
	assert_int(found).is_greater_equal(30)


func test_it_is_dealt_after_a_trip_into_the_shale_and_two_wait_at_most() -> void:
	var sim: MineSim = _career_mine({"cable": 3, "drill": 3})
	RigLodes.next(sim)
	assert_int(sim.rigging.lodes.lumps.size()).is_equal(0)
	sim.max_depth = 45
	for trip: int in 6:
		RigLodes.next(sim)
	assert_int(sim.rigging.lodes.lumps.size()).is_between(1, LodeTable.MOST)
	assert_int(sim.rigging.lodes.laid[sim.anchor.y]).is_between(1, LodeTable.MOST)
	var other: MineSim = _career_mine({"cable": 3})
	other.tales.open = false
	other.max_depth = 45
	RigLodes.next(other)
	assert_int(other.rigging.lodes.lumps.size()).is_equal(0)


func test_who_has_the_irons_sees_the_first_lode_on_his_first_way_down() -> void:
	for known: int in [1, 2]:
		for rig: int in [0, RigTable.HITCH]:
			var sim: MineSim = _career_mine({"cable": 3, "rig": rig})
			RigLodes.open(sim, known)
			var is_there: bool = known == 2 and rig > 0
			var count: int = sim.rigging.lodes.lumps.size()
			assert_bool(count > 0).is_equal(is_there)
			RigLodes.open(sim, known)
			assert_int(sim.rigging.lodes.lumps.size()).is_equal(count)


func test_no_cable_carries_a_lump_and_a_line_does() -> void:
	var sim: MineSim = _at_a_lump()
	assert_object(sim.rigging.lodes.lump_at(sim.cell)).is_not_null()
	assert_int(sim.cargo_count()).is_equal(0)
	RigBench.press(sim, 2)
	assert_int(sim.rigging.lines.size()).is_equal(1)
	assert_object(sim.rigging.lodes.lump_at(sim.cell)).is_null()
	assert_int(sim.rigging.loads.all.size()).is_equal(1)
	assert_bool(sim.rigging.loads.is_on(sim.rigging.lines[0])).is_true()
	var before: int = sim.banked
	for tick: int in 60 * 60:
		sim.air = 1000.0
		sim.step(Vector2i.ZERO, false, false, false)
		if sim.rigging.loads.all.is_empty():
			break
	assert_int(sim.banked - before).is_greater(0)
	assert_int(sim.rigging.lodes.home).is_equal(1)


func test_the_next_lump_of_a_vein_lies_ready_after_the_trip_and_needs_no_iron() -> void:
	var sim: MineSim = _at_a_lump()
	sim.tales.open = true
	var cell: Vector2i = sim.cell
	sim.rigging.lodes.lumps[0].more = 2
	RigBench.press(sim, 2)
	assert_int(sim.rigging.lodes.veins[cell]).is_equal(2)
	RigLodes.next(sim)
	assert_int(sim.rigging.lodes.lump_at(cell).more).is_equal(1)
	assert_int(sim.rigging.lodes.veins.size()).is_equal(0)
	RigLodes.touch(sim)
	assert_int(sim.rigging.loads.all.size()).is_equal(2)
	assert_int(sim.rigging.lodes.veins[cell]).is_equal(1)


func test_a_lump_that_came_up_is_worth_the_next_piece() -> void:
	var sim: MineSim = _career_mine({"cable": 3, "drill": 3, "rig": 1})
	sim.rigging.lodes.delivered(RigLoads.pieces([20]))
	RigFinds.at_winch(sim, -1)
	assert_int(sim.gear.rig).is_equal(RigTable.HOIST)
	RigFinds.at_winch(sim, -1)
	assert_int(sim.gear.rig).is_equal(RigTable.HOIST)


func test_a_lump_falls_with_its_line_and_waits_there() -> void:
	var sim: MineSim = _at_a_lump()
	RigBench.press(sim, 2)
	var line: FixedLine = sim.rigging.lines[0]
	RigRules.part(sim, line, line.way[2], MineRigging.Sign.PARTED)
	assert_int(sim.rigging.loads.all.size()).is_equal(0)
	assert_int(sim.rigging.lodes.lumps.size()).is_equal(1)
	assert_int(sim.rigging.lodes.lumps[0].ores[0]).is_equal(10)


func test_a_lump_goes_on_climbing_while_he_is_at_the_winch() -> void:
	var sim: MineSim = _at_a_lump()
	RigBench.press(sim, 2)
	sim.rigging.loads.come_home(sim)
	assert_int(sim.rigging.loads.all.size()).is_equal(1)
	RigHands.wind_in(sim)
	RigHands.wind_in(sim)
	RigHands.wind_in(sim)
	assert_int(sim.rigging.lines.size()).is_equal(1)
	RigHands.pull_in(sim)
	assert_int(sim.rigging.lodes.home).is_equal(1)


func test_lodes_come_back_from_a_save() -> void:
	var sim: MineSim = _at_a_lump()
	sim.rigging.lodes.put(Vector2i(4, 30), RigLoads.pieces([0, 0, 7]))
	sim.rigging.lodes.laid[-1] = 3
	sim.rigging.lodes.veins[Vector2i(6, 31)] = 2
	sim.rigging.lodes.owed = true
	RigBench.press(sim, 2)
	var saved: Variant = JSON.parse_string(JSON.stringify(sim.rigging.save()))
	sim.rigging.restore(sim, Loose.dict(saved))
	assert_bool(sim.rigging.loads.all[0].heavy).is_true()
	assert_int(sim.rigging.lodes.lump_at(Vector2i(4, 30)).ores[2]).is_equal(7)
	assert_int(sim.rigging.lodes.laid[-1]).is_equal(3)
	assert_int(sim.rigging.lodes.veins[Vector2i(6, 31)]).is_equal(2)
	assert_bool(sim.rigging.lodes.owed).is_true()


func test_the_bot_goes_for_a_lump_it_can_bring_up() -> void:
	var sim: MineSim = _career_mine({"cable": 3, "drill": 3, "tank": 3, "pitons": 1, "rig": 1})
	sim.rigging.lodes.put(Vector2i(sim.cell.x + 3, 10), RigLoads.pieces([0, 0, 0, 14]))
	var bot: MineBot = MineBot.new()
	assert_vector(RigCraft.goal(bot, sim)).is_equal(Vector2i(sim.cell.x + 3, 10))
	var lights: Dictionary[int, float] = {}
	RigCraft.add_lumps(bot, sim, lights)
	assert_int(lights.size()).is_equal(1)
	bot.rigs = RigCraft.Use.NONE
	assert_int(RigCraft.goal(bot, sim).x).is_equal(-1)


func test_the_bot_leaves_a_lump_over_its_winch_alone() -> void:
	var sim: MineSim = _career_mine({"cable": 3, "drill": 3, "pitons": 2, "rig": 2})
	sim.begin_at_station(1)
	var bot: MineBot = MineBot.new()
	for gap: int in [-6, 6]:
		sim.rigging.lodes.lumps.clear()
		sim.rigging.lodes.put(sim.anchor + Vector2i(3, gap), RigLoads.pieces([0, 0, 9]))
		var lights: Dictionary[int, float] = {}
		RigCraft.add_lumps(bot, sim, lights)
		assert_int(lights.size()).is_equal(0 if gap < 0 else 1)


func test_the_bot_does_not_hammer_on_where_no_ring_fits() -> void:
	var sim: MineSim = _career_mine({"cable": 3, "pitons": 2, "rig": 2})
	var bot: MineBot = MineBot.new()
	sim.cell = Vector2i(MineWorld.SHAFT_X, 12)
	sim.rope.move_end(sim.cell)
	sim.rope.place_piton()
	assert_int(RigHands.press_does(sim)).is_equal(RigHands.Press.TIE)
	assert_bool(RigCraft.presses(bot, sim, false)).is_true()
	sim.emit(MineSim.Ev.RIG, sim.cell, MineRigging.Sign.REFUSED)
	assert_bool(RigCraft.presses(bot, sim, false)).is_false()
	sim.events.clear()
	assert_bool(RigCraft.presses(bot, sim, false)).is_false()


## Bots went back and forth to a lump three cells below the winch for the rest of the evening.
func test_a_bot_leaves_a_lump_alone_that_no_line_can_reach() -> void:
	for far: int in [2, 9]:
		var sim: MineSim = RigBench.sim_in()
		sim.rigging.lodes.put(sim.anchor + Vector2i.DOWN * far, RigLoads.pieces([10, 4]))
		var found: Vector2i = RigCraft.lump(MineBot.new(), sim)
		assert_bool(found.x >= 0).is_equal(far >= int(RigTable.LEAST))
