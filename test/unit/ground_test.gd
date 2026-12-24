extends GdUnitTestSuite
## The ground over the Kiln (MineBeds, BedTable, TopsoilGenerator), the small finds in it
## (CurioTable), and the places made for the tools (VerbGenerator, RoomSpot).

const SEEDS: int = 24


func test_the_tables_are_whole() -> void:
	for list: int in [
		BedTable.IDS.size(), BedTable.GROUND.size(), BedTable.WALLS.size(), BedTable.ROCK_DYE.size()
	]:
		assert_int(list).is_equal(BedTable.COUNT)
	for list: int in [CurioTable.IDS.size(), CurioTable.BED.size(), CurioTable.VALUE.size()]:
		assert_int(list).is_equal(CurioTable.COUNT)
	assert_bool(BedTable.is_valid(BedTable.NONE)).is_false()
	assert_bool(BedTable.is_soil(Tiles.CLAY)).is_true()
	assert_bool(BedTable.is_soil(Tiles.SHALE)).is_false()
	for curio: int in CurioTable.COUNT:
		assert_bool(BedTable.is_valid(CurioTable.BED[curio])).is_true()
		for key: String in [CurioTable.name_key(curio), CurioTable.text_key(curio)]:
			assert_str(tr(key)).is_not_equal(key)


func test_the_way_down_crosses_a_few_thick_beds() -> void:
	for world_seed: int in SEEDS:
		var beds: MineBeds = MineBeds.new(world_seed)
		assert_bool(beds.map() == MineBeds.new(world_seed).map()).is_true()
		var met: Dictionary[int, bool] = {}
		for y: int in MineWorld.SEAL_ROW:
			var bed: int = beds.at(MineWorld.SHAFT_X, y)
			assert_bool(BedTable.is_valid(bed)).is_true()
			met[bed] = true
		assert_int(met.size()).is_equal(1 + MineBeds.THICK * 2)
		assert_int(beds.at(3, MineWorld.SEAL_ROW + 2)).is_equal(BedTable.NONE)
		assert_int(beds.map().size()).is_equal(MineWorld.WIDTH * MineBeds.ROWS)
		# No more than two of them in one picture, away from the thin humus.
		for y: int in range(9, MineWorld.LAYER2_ROW - 12):
			var seen: Dictionary[int, bool] = {}
			for row: int in range(y, y + 11):
				seen[beds.at(MineWorld.SHAFT_X, row)] = true
			assert_int(seen.size()).is_less_equal(2)


func test_a_mine_of_an_older_version_keeps_its_beds() -> void:
	var old: MineBeds = MineBeds.new(7, MineBeds.Plan.THIN)
	assert_int(old.topsoil.size()).is_equal(BedTable.TOPSOIL.size())
	assert_int(old.shale.size()).is_equal(BedTable.SHALE.size())
	assert_bool(BedTable.is_valid(old.lens)).is_true()
	var data: Dictionary = MineSnapshot.save(MineSim.new(7, {}))
	assert_int(MineSnapshot.restore(data).world.bed_plan).is_equal(MineBeds.Plan.THICK)
	data.erase("beds")
	assert_int(MineSnapshot.restore(data).world.bed_plan).is_equal(MineBeds.Plan.THIN)


func test_the_living_rock_has_three_beds_with_hollows_and_pockets() -> void:
	for world_seed: int in SEEDS:
		var fixed: MineWorld = MineWorld.generate_charted(
			world_seed, NatureTable.PLAIN, PackedInt32Array(), true
		)
		var world: MineWorld = MineWorld.generate_charted(world_seed)
		var living: PackedInt32Array = world.beds().living
		assert_int(living.size()).is_equal(MineBeds.LIVING)
		var open: Vector2i = Vector2i.ZERO
		for y: int in range(MineWorld.LIVING_ROW + 1, MineWorld.HEART_ROW - 3):
			for x: int in range(1, MineWorld.WIDTH - 1):
				open.x += 1 if world.tile(x, y) == Tiles.EMPTY else 0
				open.y += 1 if fixed.tile(x, y) == Tiles.EMPTY else 0
		assert_int(open.x).is_greater(open.y + 60)
		for bed: int in living:
			assert_bool(BedTable.is_living(bed)).is_true()
			assert_int(world.count_of(BedTable.GROUND[bed])).is_greater(50)
			if LivingGenerator.POCKETS.has(bed):
				assert_int(world.count_of(LivingGenerator.POCKETS[bed])).is_greater(5)


func test_what_sits_in_the_living_beds_answers_the_drill() -> void:
	var sim: MineSim = MineSim.new(4, {"cable": 4})
	sim.cell = Vector2i(12, MineWorld.LIVING_ROW + 8)
	sim.air = 100.0
	MineLiving.open_pocket(sim, sim.cell, Tiles.AIRSAC)
	assert_float(sim.air).is_greater(100.0)
	assert_int(sim.strand.braking(4)).is_equal(4)
	MineLiving.open_pocket(sim, sim.cell, Tiles.RESIN)
	assert_int(sim.strand.braking(4)).is_equal(0)
	var copy: MineStrand = MineStrand.new()
	copy.restore(sim.strand.save())
	assert_int(copy.slick).is_equal(MineLiving.SLICK_TICKS)
	sim.world.set_tile(14, MineWorld.LIVING_ROW + 8, Tiles.PEARL)
	MineLiving.open_pocket(sim, sim.cell, Tiles.KNOT)
	assert_bool(sim.light.is_explored(14, MineWorld.LIVING_ROW + 8)).is_true()
	assert_int(sim.tally.get("pockets", 0)).is_equal(3)


func test_the_beds_change_no_ore_and_no_room_of_the_mine() -> void:
	for world_seed: int in SEEDS:
		var plain: MineWorld = MineWorld.generate_charted(
			world_seed, NatureTable.PLAIN, PackedInt32Array(), true
		)
		var laid: MineWorld = MineWorld.generate_charted(world_seed)
		var again: MineWorld = MineWorld.generate_charted(world_seed)
		assert_bool(laid.tiles == again.tiles).is_true()
		for room: Vector4i in plain.rooms:
			assert_bool(laid.rooms.has(room)).is_true()
		var lost: int = 0
		var all: int = 0
		for at: int in plain.tiles.size():
			var was: bool = Tiles.ore_index(plain.tiles[at]) >= 0
			var gone: bool = was and laid.tiles[at] != plain.tiles[at]
			if at >= MineWorld.index(0, MineWorld.LAYER5_ROW):
				# Down there a hollow moves the ore into the rock around it: it is counted.
				gone = was
				lost -= 1 if Tiles.ore_index(laid.tiles[at]) >= 0 else 0
			all += 1 if was else 0
			lost += 1 if gone else 0
		# Only where a new room was dug.
		assert_int(lost).is_less(all / 12)


func test_new_rooms_lie_clear_of_the_others_and_of_the_first_shaft() -> void:
	for world_seed: int in SEEDS:
		var world: MineWorld = MineWorld.generate_charted(world_seed)
		var early: int = 0
		for at: int in world.rooms.size():
			var room: Vector4i = world.rooms[at]
			var area: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
			early += 1 if room.x >= RoomTable.SPRING and room.x <= RoomTable.WHALE else 0
			for other: int in at:
				var next: Vector4i = world.rooms[other]
				var place: Rect2i = Rect2i(Vector2i(next.y, next.z), RoomTable.size(next.x))
				assert_bool(area.intersects(place)).is_false()
		assert_int(early).is_greater_equal(2)
		assert_int(world.tile(MineWorld.SHAFT_X, 3)).is_not_equal(Tiles.EMPTY)


func test_a_room_is_refused_on_what_must_stay() -> void:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.DIRT)
	assert_bool(RoomSpot.is_free(world, Rect2i(3, 20, 5, 4))).is_true()
	world.set_tile(5, 21, Tiles.RELIC)
	assert_bool(RoomSpot.is_free(world, Rect2i(3, 20, 5, 4))).is_false()
	world.set_tile(5, 21, Tiles.DIRT)
	world.set_tile(5, 19, Tiles.BOULDER)
	assert_bool(RoomSpot.is_free(world, Rect2i(3, 20, 5, 4))).is_false()
	assert_bool(RoomSpot.is_free(world, Rect2i(MineWorld.SHAFT_X - 2, 3, 5, 4))).is_false()
	world.tiles.fill(Tiles.RELIC)
	var none: Vector2i = RoomSpot.find(world, SimRng.new(1), Vector2i(5, 4), Vector2i(10, 40))
	assert_that(none).is_equal(Vector2i(-1, -1))


func test_every_mine_has_work_for_the_tools_and_a_contract_has_none() -> void:
	for world_seed: int in SEEDS:
		var world: MineWorld = MineWorld.generate_charted(world_seed)
		var bunkers: int = 0
		var drums: int = 0
		for room: Vector4i in world.rooms:
			if room.x == RoomTable.BUNKER:
				bunkers += 1
				assert_int(MineWorld.layer_of(room.z)).is_greater_equal(2)
			elif room.x == RoomTable.DRUM:
				drums += 1
				assert_int(MineWorld.layer_of(room.z)).is_greater_equal(2)
		assert_int(bunkers).is_greater_equal(2)
		assert_int(drums).is_greater_equal(1)
		assert_bool(world.has_skin).is_true()
	var fixed: MineWorld = MineWorld.generate_charted(
		3, NatureTable.PLAIN, PackedInt32Array(), true
	)
	for room: Vector4i in fixed.rooms:
		assert_int(room.x).is_less(RoomTable.SPRING)
	assert_bool(MineWorld.generate_endless(7, 1).has_skin).is_true()


func test_a_find_is_paid_and_stays_on_the_shelf() -> void:
	var sim: MineSim = MineSim.new(4, {"cable": 2}, MineWorld.generate_charted(4))
	var found: int = -1
	for key: int in sim.items:
		if sim.items[key] == RoomTable.Item.CURIO:
			var cell: Vector2i = MineWorld.cell_of(key)
			found = MineItems.curio_at(sim, cell)
			assert_bool(CurioTable.is_valid(found)).is_true()
			sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
			sim.cell = cell
			break
	assert_int(found).is_greater_equal(0)
	MineItems.arrive(sim)
	assert_int(sim.tales.purse).is_equal(CurioTable.VALUE[found])
	var profile: Profile = Profile.new()
	TripLog.note_curios(profile, sim.tally)
	TripLog.note_curios(profile, sim.tally)
	assert_array(Array(profile.curios)).is_equal([found])
	var back: Profile = Profile.from_dict(profile.to_dict())
	assert_array(Array(back.curios)).is_equal([found])
	assert_int(CurioTable.numbers_of(["nope", 3]).size()).is_equal(0)


func test_a_tool_that_was_found_is_kept_and_nobody_goes_without() -> void:
	var profile: Profile = Profile.new()
	profile.money = 99999
	assert_bool(profile.sells(UpgradeTable.RUNNER)).is_false()
	var sim: MineSim = MineSim.new(4, {"cable": 4})
	sim.tales.open = true
	TaleRules.use(sim, RoomTable.Item.RUNNER)
	assert_int(sim.gear.runner).is_equal(1)
	sim.set_levels(profile.levels)
	assert_int(sim.gear.runner).is_equal(1)
	TripDealer.note(profile, sim)
	assert_int(profile.level(UpgradeTable.RUNNER)).is_equal(1)
	assert_bool(profile.sells(UpgradeTable.RUNNER)).is_true()
	assert_bool(profile.sells(UpgradeTable.FORK)).is_false()
	profile.hearts = 1
	assert_bool(profile.sells(UpgradeTable.FORK)).is_true()
	# A second one is worth money.
	var rich: MineSim = MineSim.new(5, {"fork": 1})
	TaleRules.use(rich, RoomTable.Item.FORK)
	assert_int(rich.tales.purse).is_greater(0)


func test_the_keeper_speaks_of_a_tool_until_it_is_found() -> void:
	var profile: Profile = Profile.new()
	profile.first_dives = TaleTable.OPENINGS
	profile.deepest_layer = 3
	var sim: MineSim = MineSim.new(11, {"cable": 4, "drill": 3}, MineWorld.generate_charted(11))
	sim.begin_at_station(1)
	TripDealer.begin(sim, profile)
	for trip: int in TaleTable.PATIENCE:
		assert_int(sim.tales.now).is_equal(TaleTable.Tale.RUNNER)
		assert_int(sim.gear.runner).is_equal(0)
		TripDealer.next(sim)
	# He looked long enough: the keeper has it, and speaks of the hammer from now on.
	assert_int(sim.tales.gift).is_equal(TaleTable.Tale.RUNNER)
	assert_int(sim.gear.runner).is_equal(1)
	assert_str(KeeperSays.keys_for(sim, 0, 0)[0]).is_equal("KEEPER_RUNNER_GIFT")
	sim.count("sent", TaleTable.FORK_BAGS)
	TripDealer.next(sim)
	assert_int(sim.tales.now).is_equal(TaleTable.Tale.FORK)


func test_the_runner_waits_for_a_longer_cable_and_the_hammer_for_some_bags() -> void:
	var runner: int = TaleTable.Tale.RUNNER
	var fork: int = TaleTable.Tale.FORK
	assert_bool(TaleRules.is_due(MineSim.new(4, {"cable": 2}), runner, 2)).is_false()
	assert_bool(TaleRules.is_due(MineSim.new(4, {"cable": 3}), runner, 2)).is_true()
	assert_bool(TaleRules.is_due(MineSim.new(4, {"cable": 3}), fork, 3)).is_false()
	var sim: MineSim = MineSim.new(4, {"cable": 3, "runner": 1})
	assert_bool(TaleRules.is_due(sim, fork, 2)).is_false()
	assert_bool(TaleRules.is_due(sim, fork, 3)).is_true()
	sim.count("sent", TaleTable.FORK_BAGS)
	assert_bool(TaleRules.is_due(sim, fork, 2)).is_true()
	assert_bool(TaleRules.is_due(MineSim.new(4, {"runner": 1, "fork": 1}), fork, 3)).is_false()


func test_the_new_ground_has_a_sound_of_its_own() -> void:
	for kind: int in (
		[Tiles.CLAY, Tiles.SAND, Tiles.CHALK, Tiles.COAL, Tiles.HUMUS, Tiles.MOSS]
		+ [Tiles.FLESH, Tiles.GILL, Tiles.NERVE, Tiles.COMB, Tiles.AIRSAC, Tiles.KNOT, Tiles.RESIN]
	):
		assert_bool(RockSounds.DIG.has(kind)).is_true()
	var layers: Dictionary[StringName, Array] = GroundSounds.layers()
	for sound: StringName in [&"dig_sand", &"dig_clay", &"curio", &"runner_send", &"strike"]:
		assert_bool(layers.has(sound)).is_true()


func test_the_earth_under_the_yard_is_not_always_brown() -> void:
	var seen: Dictionary[Color, bool] = {}
	for world_seed: int in BedTable.EARTH_DYE.size():
		seen[BedTable.dye_of(BedTable.Bed.HUMUS, world_seed)] = true
	assert_int(seen.size()).is_equal(BedTable.EARTH_DYE.size())
	assert_bool(BedTable.takes_dye(Tiles.HUMUS)).is_true()
	assert_bool(BedTable.takes_dye(Tiles.CHALK)).is_false()
	var plain: Color = Color(0.4, 0.3, 0.2, 0.6)
	assert_that(BedTable.dyed(plain, BedTable.Bed.HUMUS, 0)).is_equal(plain)
	assert_float(BedTable.dyed(plain, BedTable.Bed.HUMUS, 1).a).is_equal_approx(0.6, 0.001)
	assert_that(BedTable.dye_of(BedTable.NONE, 1)).is_equal(Color(0, 0, 0, 0))
