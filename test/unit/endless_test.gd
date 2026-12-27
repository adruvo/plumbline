extends GdUnitTestSuite
## The mine without a bottom beside its rounds: tales that never run out, the pack of the last
## descent, and the relics the keeper sells there.

const LEVELS: Dictionary = {"cable": 5, "drill": 5, "tank": 5, "winch": 4, "lamp": 3}


func _knows_everything() -> Profile:
	var profile: Profile = Profile.new()
	profile.first_dives = TaleTable.OPENINGS
	profile.deepest_layer = 5
	profile.hearts = 1
	profile.levels = LEVELS.duplicate()
	profile.levels.merge({"runner": 1, "fork": 1})
	for tale: int in TaleTable.COUNT:
		profile.tales_told.append(tale)
		profile.tales_known.append(tale)
	return profile


func _start(profile: Profile, world_seed: int = 7) -> MineSim:
	var sim: MineSim = EndlessRules.start(world_seed, profile.levels, CableTable.LINE)
	EndlessRules.lay_pack(sim, profile.pack)
	TripDealer.begin(sim, profile)
	return sim


func test_who_has_met_everybody_still_meets_somebody_down_there() -> void:
	var profile: Profile = _knows_everything()
	var sim: MineSim = _start(profile)
	assert_bool(sim.tales.deeper).is_true()
	var with_one: int = 0
	var kinds: Dictionary[int, bool] = {}
	for trip: int in 12:
		if TaleTable.is_valid(sim.tales.now):
			with_one += 1
			kinds[sim.tales.now] = true
			assert_bool(TaleTable.FIRST.has(sim.tales.now)).is_false()
		TripDealer.next(sim)
	assert_int(with_one).is_greater_equal(10)
	assert_int(kinds.size()).is_greater_equal(4)
	# A mine of a career rests now and then, and brings only what may come again.
	var above: MineSim = MineSim.new(7, LEVELS)
	TripDealer.join(above, profile)
	assert_bool(above.tales.deeper).is_false()


func test_the_tales_go_on_in_the_next_round() -> void:
	var sim: MineSim = _start(_knows_everything())
	sim.tales.purse = 90
	sim.tales.canary = true
	var before: int = sim.tales.trip
	var second: MineSim = EndlessRules.next(sim)
	assert_bool(second.tales.open).is_true()
	assert_bool(second.tales.deeper).is_true()
	assert_bool(second.tales.canary).is_true()
	assert_int(second.tales.trip).is_equal(before + 1)
	assert_int(second.tales.purse).is_equal(0)
	assert_int(second.banked).is_greater_equal(90)
	assert_bool(TaleTable.is_valid(second.tales.now)).is_true()


func test_the_keeper_knows_no_names_down_there_and_counts_all_metres() -> void:
	var sim: MineSim = _start(_knows_everything())
	sim.tales.now = TaleTable.Tale.CELLAR
	sim.tales.spot = Vector2i(8, 100)
	assert_array(Array(KeeperSays.keys_for(sim, 0, 0))).contains(["KEEPER_DEEPER_ROOM"])
	assert_int(sim.tales.depth_told(sim.depth_offset)).is_equal(101 + sim.depth_offset)
	assert_str(TaleTable.deeper_key(TaleTable.Tale.HERMIT)).is_equal("KEEPER_DEEPER_PERSON")
	assert_str(TaleTable.deeper_key(TaleTable.Tale.CRAB)).is_equal("KEEPER_CRAB")
	for key: String in ["KEEPER_DEEPER_PERSON", "KEEPER_DEEPER_ROOM", "KEEPER_PACK"]:
		assert_str(tr(key)).is_not_equal(key)


func test_his_own_pack_lies_where_he_fell() -> void:
	var profile: Profile = _knows_everything()
	var fallen: MineSim = _start(profile)
	fallen.cell.y = 150
	fallen.cargo[Tiles.ORE_COUNT - 1] = 5
	var worth: int = fallen.cargo_value()
	EndlessRules.leave_pack(profile, fallen)
	assert_that(profile.pack).is_equal(
		Vector2i(151 + fallen.depth_offset, maxi(worth, EndlessRules.PACK_LEAST))
	)
	var back: Profile = Profile.from_dict(profile.to_dict())
	assert_that(back.pack).is_equal(profile.pack)
	assert_that(Profile.from_dict({"pack": ["x", -4]}).pack).is_equal(Vector2i.ZERO)
	# The next one finds it there.
	var sim: MineSim = _start(profile, 21)
	assert_int(sim.tally[EndlessRules.PACK]).is_equal(profile.pack.y)
	assert_array(Array(KeeperSays.keys_for(sim, 0, 0))).contains(["KEEPER_PACK"])
	var at: Vector2i = Vector2i(-1, -1)
	for key: int in sim.items:
		if sim.items[key] == RoomTable.Item.PACK:
			at = MineWorld.cell_of(key)
	assert_int(absi(at.y - 150)).is_less_equal(EndlessRules.PACK_ROWS * 4)
	sim.cell = at
	MineItems.arrive(sim)
	assert_int(sim.tales.purse).is_equal(profile.pack.y)
	TripLog.note(profile, sim)
	assert_that(profile.pack).is_equal(Vector2i.ZERO)
	assert_bool(EndlessRules.lay_pack(sim, Vector2i(150 + sim.depth_offset, 500))).is_false()


func test_a_pack_waits_for_the_round_that_is_deep_enough() -> void:
	var sim: MineSim = _start(_knows_everything())
	var deep: Vector2i = Vector2i(sim.depth_offset + MineWorld.HEART_ROW + 60, 700)
	assert_bool(EndlessRules.lay_pack(sim, deep)).is_false()
	var second: MineSim = EndlessRules.next(sim)
	assert_bool(EndlessRules.lay_pack(second, deep)).is_true()
	# One worth more is not thrown away for one worth less.
	var profile: Profile = Profile.new()
	profile.pack = Vector2i(900, 5000)
	EndlessRules.leave_pack(profile, sim)
	assert_that(profile.pack).is_equal(Vector2i(900, 5000))


func test_the_keeper_sells_relics_in_the_depth_and_dearer_each_time() -> void:
	var profile: Profile = Profile.new()
	profile.money = 8000
	var career: MineSim = MineSim.new(3, LEVELS)
	assert_int(PaidHelp.relic_price(career)).is_equal(0)
	career.begin_at_station(1)
	assert_int(PaidHelp.relic_price(career)).is_equal(PaidHelp.RELIC_PRICE)
	var sim: MineSim = _start(_knows_everything())
	# First he chooses what is different in this round.
	assert_bool(PaidHelp.buy_relic(sim, profile)).is_false()
	TwistRules.take(sim, sim.offer[0])
	sim.offer.clear()
	assert_int(PaidHelp.relic_price(sim)).is_equal(PaidHelp.RELIC_PRICE)
	assert_bool(PaidHelp.buy_relic(sim, profile)).is_true()
	assert_int(profile.money).is_equal(8000 - PaidHelp.RELIC_PRICE)
	assert_int(sim.offer.size()).is_equal(2)
	assert_bool(PaidHelp.buy_relic(sim, profile)).is_false()
	sim.offer_pick = 1
	var wanted: int = sim.offer[1]
	sim.step(Vector2i.ZERO, false, false, false)
	assert_bool(sim.gear.has_relic(wanted)).is_true()
	assert_int(PaidHelp.relic_price(sim)).is_equal(PaidHelp.RELIC_PRICE * 2)
	assert_bool(PaidHelp.buy_relic(sim, profile)).is_false()
