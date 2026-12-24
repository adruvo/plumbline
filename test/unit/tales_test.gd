extends GdUnitTestSuite
## The trips after the first five: what is dealt, what every tale does, and that a career is
## told all of it. TaleTable, MineTales, TaleRules and LateRoom.

const X: int = MineWorld.SHAFT_X
const SEEDS: int = 12
const LATE: Dictionary = {"cable": 5, "drill": 4, "tank": 4}


func _mine(world_seed: int = 4, station: int = 0, levels: Dictionary = {"cable": 3}) -> MineSim:
	var sim: MineSim = MineSim.new(world_seed, levels, null, CableTable.LINE)
	sim.goal_layer = 9
	if station > 0:
		sim.begin_at_station(station)
	sim.tales.open = true
	return sim


## Lays a tale out as the one of this trip.
func _tell(sim: MineSim, tale: int) -> bool:
	var layer: int = TaleTable.LAYER[tale]
	if not TaleRules.lay_out(sim, tale, layer, SimRng.new(sim.world.seed_value + tale)):
		return false
	sim.tales.now = tale
	return true


func _winch_of(tale: int) -> int:
	return maxi(TaleTable.LAYER[tale] - 2, 0)


func _dive(sim: MineSim, row: int) -> void:
	for y: int in range(maxi(sim.anchor.y, 0), row + 1):
		sim.world.set_tile(X, y, Tiles.EMPTY)
	for tick: int in 6000:
		if sim.cell.y >= row and sim.move_left == 0:
			return
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.DOWN if sim.cell.y < row else Vector2i.ZERO, false, false, false)


func _home(sim: MineSim) -> void:
	for tick: int in 6000:
		if sim.at_base() and sim.move_left == 0:
			return
		sim.step(Vector2i.ZERO, true, false, false)


func test_the_table_is_whole_and_every_tale_has_its_words() -> void:
	for list: int in [
		TaleTable.IDS.size(), TaleTable.LAYER.size(), TaleTable.KIND.size(), TaleTable.ROOM.size()
	]:
		assert_int(list).is_equal(TaleTable.COUNT)
	assert_bool(TaleTable.is_valid(TaleTable.NONE)).is_false()
	var layers: Dictionary[int, bool] = {}
	for tale: int in TaleTable.COUNT:
		layers[TaleTable.LAYER[tale]] = true
		var keys: PackedStringArray = [TaleTable.before_key(tale), TaleTable.after_key(tale)]
		keys.append(TaleTable.after_key(tale, false))
		for key: String in keys:
			assert_str(tr(key)).is_not_equal(key)
		if TaleTable.is_bet(tale):
			assert_str(tr("%s_GOAL" % TaleTable.IDS[tale].to_upper())).contains(":")
	assert_int(layers.size()).is_equal(5)
	for layer: int in range(1, 6):
		assert_bool(TaleTable.is_hunter(TaleTable.hunter_of(layer))).is_true()
	assert_str(tr(TaleTable.tip_key(TaleTable.Tale.ENGINE))).is_not_equal("TIP_ENGINE")


func test_every_tale_finds_room_in_most_mines() -> void:
	for tale: int in TaleTable.COUNT:
		var found: int = 0
		for world_seed: int in SEEDS:
			if _tell(_mine(world_seed + 1, _winch_of(tale)), tale):
				found += 1
		(
			assert_int(found)
			. override_failure_message("%s: %d of %d" % [TaleTable.IDS[tale], found, SEEDS])
			. is_greater_equal(SEEDS * 2 / 3)
		)


func test_a_room_lies_in_whole_rock_beside_the_way_down_and_in_reach() -> void:
	for world_seed: int in SEEDS:
		var sim: MineSim = _mine(world_seed + 1)
		if not _tell(sim, TaleTable.Tale.SMITH):
			continue
		var room: Vector4i = sim.rooms[sim.rooms.size() - 1]
		assert_int(room.x).is_equal(RoomTable.SMITHY)
		var size: Vector2i = RoomTable.size(room.x)
		assert_bool(room.y > X or room.y + size.x <= X).is_true()
		var way: int = room.z + absi(room.y + size.x / 2 - X)
		assert_float(float(way)).is_less_equal(MineCable.limit(sim))
		assert_int(sim.tales.depth_told()).is_equal(sim.tales.spot.y + 1)
		assert_bool(LateRoom.is_free(sim, Rect2i(room.y, room.z, 2, 2), false)).is_false()


func test_only_the_mine_of_a_career_has_tales() -> void:
	var sim: MineSim = MineSim.new(4, {})
	MineTales.next(sim)
	assert_int(sim.tales.now).is_equal(TaleTable.NONE)
	var fresh: Profile = Profile.new()
	MineTales.begin(sim, fresh)
	assert_int(sim.tales.trip).is_equal(0)
	fresh.first_dives = FirstDives.COUNT
	MineTales.begin(sim, fresh)
	assert_int(sim.tales.trip).is_equal(1)
	assert_int(sim.tales.now).is_equal(TaleTable.Tale.SMITH)
	assert_bool(sim.tales.is_new).is_true()


func test_all_tales_of_a_layer_are_told_before_any_comes_again() -> void:
	var profile: Profile = Profile.new()
	profile.first_dives = FirstDives.COUNT
	var heard: PackedInt32Array = PackedInt32Array()
	for mine: int in 14:
		var sim: MineSim = _mine(mine + 20, 0, {"cable": 2})
		MineTales.begin(sim, profile)
		for trip: int in 3:
			if sim.tales.is_new:
				assert_bool(heard.has(sim.tales.now)).is_false()
				heard.append(sim.tales.now)
			for tale: int in sim.tales.more:
				# Untold ones first, then those he went past.
				if not heard.has(tale):
					heard.append(tale)
			MineTales.next(sim)
		var waiting: int = sim.tales.now if sim.tales.is_new else TaleTable.NONE
		MineTales.note(profile, sim)
		assert_bool(profile.tales_told.has(waiting)).is_false()
	for tale: int in TaleTable.COUNT:
		# The two tools have rules of their own, see ground_test.
		if TaleTable.LAYER[tale] <= 2 and not TaleTable.FIRST.has(tale):
			assert_bool(heard.has(tale)).override_failure_message(TaleTable.IDS[tale]).is_true()
	assert_int(profile.tales_told.size()).is_greater_equal(16)


func test_who_begins_at_a_lower_winch_hears_of_that_layer() -> void:
	var profile: Profile = Profile.new()
	profile.first_dives = FirstDives.COUNT
	var gear: Dictionary = {"cable": 3, "runner": 1, "fork": 1}
	var sim: MineSim = MineSim.new(4, gear, null, CableTable.LINE)
	MineTales.begin(sim, profile)
	sim.begin_at_station(1)
	assert_int(TaleTable.LAYER[sim.tales.now]).is_equal(3)
	assert_bool(sim.tales.told.has(TaleTable.Tale.SMITH)).is_false()
	assert_int(MineTales.layer_of_trip(sim)).is_equal(3)


func test_a_tale_survives_saving() -> void:
	var sim: MineSim = _mine()
	assert_bool(_tell(sim, TaleTable.Tale.CANARY)).is_true()
	sim.tales.told.append(TaleTable.Tale.CANARY)
	sim.tales.canary = true
	sim.tales.more = PackedInt32Array([TaleTable.Tale.EEL])
	sim.tales.unheard = PackedInt32Array([TaleTable.Tale.EEL])
	sim.tales.seen = PackedInt32Array([TaleTable.Tale.SMITH])
	sim.tales.light = true
	sim.tales.calm = true
	sim.tales.hush = 40
	sim.tales.engine = Vector3i(3, 20, 5)
	sim.tales.purse = 33
	var again: MineSim = MineSnapshot.restore(MineSnapshot.save(sim))
	assert_dict(again.tales.save()).is_equal(sim.tales.save())
	assert_array(again.rooms).is_equal(sim.rooms)
	var broken: MineTales = MineTales.new()
	broken.restore({"now": 7, "told": "x", "spot": [1], "engine": {}, "hunter": []})
	assert_int(broken.now).is_equal(TaleTable.NONE)


func test_people_leave_him_with_something() -> void:
	var sim: MineSim = _mine()
	TaleRules.use(sim, RoomTable.Item.SMITH)
	assert_int(sim.tales.edge).is_equal(TaleRules.EDGE)
	TaleRules.use(sim, RoomTable.Item.STOKER)
	assert_float(TaleRules.heat_rate(sim)).is_less(1.0)
	var spare: float = sim.spare_cable
	TaleRules.use(sim, RoomTable.Item.HERMIT)
	assert_float(sim.spare_cable).is_greater(spare)
	TaleRules.use(sim, RoomTable.Item.CANARY)
	assert_bool(sim.tales.canary).is_true()
	TaleRules.use(sim, RoomTable.Item.SCHOLAR)
	assert_int(sim.world.tile(sim.tales.spot.x, sim.tales.spot.y)).is_equal(Tiles.RELIC)
	assert_bool(sim.light.is_explored(sim.tales.spot.x, sim.tales.spot.y)).is_true()


func test_the_star_cools_and_the_crucible_adds_to_the_bag() -> void:
	var sim: MineSim = _mine()
	sim.tales.left = TaleRules.STAR_TICKS
	var hot: int = TaleRules.star_pay(sim)
	sim.tales.left = 0
	assert_int(TaleRules.star_pay(sim)).is_less(hot)
	sim.cargo[0] = 4
	TaleRules.use(sim, RoomTable.Item.CRUCIBLE)
	assert_int(sim.tales.purse).is_equal(roundi(sim.cargo_value() * TaleRules.MELT_SHARE))
	assert_int(sim.tales.deliver()).is_greater(0)
	assert_int(sim.tales.purse).is_equal(0)


func test_the_letter_leads_to_gold() -> void:
	var sim: MineSim = _mine()
	_dive(sim, 14)
	TaleRules.use(sim, RoomTable.Item.LETTER)
	var at: Vector2i = sim.tales.spot
	assert_bool(sim.drops.has(MineWorld.index(at.x, at.y))).is_true()


func test_the_machine_digs_down_and_stops() -> void:
	var sim: MineSim = _mine()
	_dive(sim, 8)
	sim.tales.engine = Vector3i(X + 5, 8, TaleRules.ENGINE_ROWS)
	for tick: int in TaleRules.ENGINE_ROWS * TaleRules.ENGINE_TICKS * 2:
		sim.step(Vector2i.ZERO, false, false, false)
	assert_int(sim.tales.engine.z).is_equal(0)
	assert_int(sim.tales.engine.y).is_greater(9)
	assert_bool(sim.world.is_solid(X + 5, sim.tales.engine.y)).is_false()


func test_the_flood_and_the_eruption_warn_before_they_come() -> void:
	for tale: int in [TaleTable.Tale.FLOOD, TaleTable.Tale.ERUPTION]:
		var sim: MineSim = _mine(4, _winch_of(tale))
		assert_bool(_tell(sim, tale)).is_true()
		var signs: PackedInt32Array = PackedInt32Array()
		var flood: bool = tale == TaleTable.Tale.FLOOD
		_dive(sim, MineWorld.LAYER2_ROW - 2 if flood else MineWorld.KILN_ROW + 2)
		for row: int in 9:
			sim.world.set_tile(X, sim.cell.y + 1, Tiles.EMPTY)
			for tick: int in 40:
				sim.step(Vector2i.DOWN, false, false, false)
				for event: Vector4i in sim.events:
					if event.x == MineSim.Ev.TALE:
						signs.append(event.w)
			if signs.size() >= 2:
				break
		assert_array(Array(signs)).is_equal([TaleRules.Sign.WARN, TaleRules.Sign.DONE])
		var came: int = sim.water.size() if flood else sim.lava.size()
		assert_int(came).is_greater(0)


func test_the_magnets_sleep_and_the_lights_show_the_way() -> void:
	var sim: MineSim = _mine(4, 2)
	_tell(sim, TaleTable.Tale.STILL)
	_dive(sim, MineWorld.VAULT_ROW + 2)
	assert_bool(sim.tales.still).is_true()
	sim = _mine(4, 3)
	_tell(sim, TaleTable.Tale.GUIDE)
	_dive(sim, MineWorld.LIVING_ROW + TaleRules.EVENT_ROWS + 1)
	assert_bool(sim.tales.met).is_true()


func test_a_quick_trip_wins_the_bet_and_a_slow_one_does_not() -> void:
	for slow: bool in [false, true]:
		var sim: MineSim = _mine()
		_tell(sim, TaleTable.Tale.BET_FAST)
		assert_bool(TaleRules.bet_stands(sim)).is_true()
		_dive(sim, sim.tales.goal)
		var asked: Vector3i = TaleRules.bet_progress(sim)
		assert_int(asked.x).is_equal(asked.y)
		if slow:
			sim.tales.left = 0
			assert_bool(TaleRules.bet_stands(sim)).is_false()
		var before: int = sim.banked
		_home(sim)
		assert_bool(sim.banked > before).is_equal(not slow)
		var end: MineTales.End = MineTales.End.LOST if slow else MineTales.End.MET
		assert_int(sim.tales.last_end).is_equal(end)


func test_bets_about_the_bag_and_about_bends() -> void:
	var sim: MineSim = _mine()
	_tell(sim, TaleTable.Tale.BET_BAG)
	_dive(sim, 8)
	sim.cargo[0] = sim.gear.bag_size
	assert_int(TaleRules.bet_progress(sim).x).is_equal(sim.gear.bag_size)
	assert_int(TaleRules.settle(sim)).is_equal(TaleTable.BET_PAY[1])
	sim = _mine()
	_tell(sim, TaleTable.Tale.BET_PLUMB)
	assert_int(TaleRules.bet_progress(sim).z).is_equal(TaleRules.BET_BENDS)
	sim.strand.trip_bends = TaleRules.BET_BENDS + 1
	assert_bool(TaleRules.bet_stands(sim)).is_false()
	assert_int(TaleRules.settle(sim)).is_equal(0)


func test_the_canary_points_at_gas() -> void:
	var sim: MineSim = _mine()
	_dive(sim, 10)
	sim.tales.canary = true
	sim.world.set_tile(X + 4, 10, Tiles.GAS)
	var sang: bool = false
	for tick: int in TaleRules.CANARY_STEP * 2:
		sim.step(Vector2i.ZERO, false, false, false)
		sang = sang or sim.events.has(Vector4i(MineSim.Ev.TALE, X, 10, TaleRules.Sign.SING))
	assert_bool(sang).is_true()
	assert_bool(sim.light.is_explored(X + 4, 10)).is_true()


func test_the_deep_has_as_much_to_tell_as_the_top() -> void:
	var by_layer: PackedInt32Array = [0, 0, 0, 0, 0]
	for tale: int in TaleTable.COUNT:
		by_layer[TaleTable.LAYER[tale] - 1] += 1
	assert_int(by_layer[3]).is_greater_equal(by_layer[0])
	assert_int(by_layer[4]).is_greater_equal(by_layer[0])
	var more: int = 0
	for world_seed: int in SEEDS:
		var profile: Profile = Profile.new()
		profile.first_dives = FirstDives.COUNT
		var sim: MineSim = MineSim.new(world_seed + 1, LATE, null, CableTable.LINE)
		sim.goal_layer = 9
		MineTales.begin(sim, profile)
		sim.begin_at_station(3)
		more += sim.tales.more.size()
		for tale: int in sim.tales.more:
			assert_int(tale).is_not_equal(sim.tales.now)
			assert_int(TaleTable.LAYER[tale]).is_equal(5)
			assert_bool(sim.tales.told.has(tale)).is_true()
	assert_int(more).is_greater_equal(SEEDS)


func test_what_he_finds_on_the_way_counts_and_the_keeper_speaks_of_it() -> void:
	var sim: MineSim = _mine(4, 3)
	sim.tales.now = TaleTable.Tale.CYST
	TaleRules.use(sim, RoomTable.Item.GARDENER)
	assert_bool(sim.tales.met).is_false()
	assert_bool(sim.tales.known.has(TaleTable.Tale.GARDENER)).is_true()
	assert_bool(sim.tales.calm).is_true()
	MineTales.next(sim)
	assert_int(sim.tales.last).is_equal(TaleTable.Tale.GARDENER)
	assert_int(sim.tales.last_end).is_equal(MineTales.End.MET)
	assert_bool(sim.tales.calm).is_false()


## A room nobody has looked into is not built twice: the keeper speaks of it again.
func test_a_room_he_went_past_is_still_there() -> void:
	var sim: MineSim = _mine(4, 0, {"runner": 1, "fork": 1})
	assert_bool(_tell(sim, TaleTable.Tale.SMITH)).is_true()
	for tale: int in TaleTable.COUNT:
		if tale != TaleTable.Tale.SMITH:
			sim.tales.known.append(tale)
		sim.tales.told.append(tale)
	var place: Vector2i = sim.tales.spot
	var rooms: int = sim.rooms.size()
	sim.tales.now = TaleTable.NONE
	MineTales.next(sim)
	assert_int(sim.tales.now).is_equal(TaleTable.Tale.SMITH)
	assert_bool(sim.tales.is_new).is_false()
	assert_object(sim.tales.spot).is_equal(place)
	assert_int(sim.rooms.size()).is_equal(rooms)
	var words: String = KeeperSays.keys_for(sim, 0, 0)[0]
	assert_str(words).is_equal("KEEPER_AGAIN_PERSON")
	assert_str(tr(words)).is_not_equal(words)
	assert_str(tr(TaleTable.again_key(TaleTable.Tale.RAILS))).is_not_equal("KEEPER_AGAIN_ROOM")
	assert_str(TaleTable.again_key(TaleTable.Tale.EEL)).is_equal("KEEPER_EEL")


func test_the_clock_the_drift_and_the_breath_help_for_one_trip() -> void:
	var sim: MineSim = _mine(4, 2)
	_dive(sim, MineWorld.VAULT_ROW + 1)
	TaleRules.use(sim, RoomTable.Item.CLOCK)
	var air: float = sim.air
	for tick: int in 60:
		sim.step(Vector2i.ZERO, false, false, false)
	assert_float(sim.air).is_equal(air)
	sim.cargo[0] = 5
	assert_float(MineCable.load_share(sim)).is_greater(0.0)
	_tell(sim, TaleTable.Tale.DRIFT)
	_dive(sim, MineWorld.VAULT_ROW + TaleRules.DRIFT_ROWS)
	assert_float(MineCable.load_share(sim)).is_equal(0.0)
	sim = _mine(4, 3)
	_tell(sim, TaleTable.Tale.BREATH)
	_dive(sim, MineWorld.LIVING_ROW + TaleRules.BREATH_ROWS - 1)
	sim.world.set_tile(X, sim.cell.y + 1, Tiles.EMPTY)
	sim.air = float(sim.gear.air_ticks) * 0.3
	for tick: int in 60:
		sim.step(Vector2i.DOWN, false, false, false)
	assert_float(sim.air_fraction()).is_greater(0.6)


func test_the_brass_sky_points_at_ore() -> void:
	var sim: MineSim = _mine(4, 2)
	_dive(sim, MineWorld.VAULT_ROW + 6)
	sim.world.set_tile(X + 6, sim.cell.y, Tiles.AURORITE)
	TaleRules.enter(sim, RoomTable.ORRERY)
	assert_bool(sim.light.is_explored(X + 6, sim.cell.y)).is_true()
	assert_bool(sim.tales.known.has(TaleTable.Tale.ORRERY)).is_true()


## Somebody who hears of a place and sees a light goes and looks.
func test_the_bot_goes_to_what_the_keeper_told_it_about() -> void:
	var sim: MineSim = _mine()
	assert_bool(_tell(sim, TaleTable.Tale.RAILS)).is_true()
	assert_int(BotCraft.lights(sim).size()).is_greater(0)
	sim.cell = sim.tales.spot - Vector2i(6, 6)
	assert_object(BotCraft.wonder(sim)).is_equal(sim.tales.spot)
	sim.air = 1.0
	assert_int(BotCraft.wonder(sim).x).is_equal(-1)
	sim.air = float(sim.gear.air_ticks)
	TaleRules.enter(sim, RoomTable.RAILS)
	assert_int(BotCraft.wonder(sim).x).is_equal(-1)
	assert_int(BotCraft.lights(sim).size()).is_equal(0)
