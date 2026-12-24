extends GdUnitTestSuite
## What held the miner back on a trip (TripLog), the part the shop names for it (ShopAdvice),
## and the boards the parts hang on (ShelfBox, ShopCard).


func _profile(money: int, stops: Array[int] = []) -> Profile:
	var profile: Profile = Profile.new()
	profile.money = money
	profile.total_sold = 900
	profile.stops = PackedInt32Array(stops)
	return profile


func test_a_trip_remembers_what_stopped_it() -> void:
	var sim: MineSim = MineSim.new(4, {"cable": 2}, null, CableTable.LINE)
	for y: int in 9:
		sim.world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
	for tick: int in 2000:
		if sim.cell.y == 8 and sim.move_left == 0:
			break
		sim.step(Vector2i.DOWN if sim.cell.y < 8 else Vector2i.ZERO, false, false, false)
	sim.cargo[0] = sim.gear.bag_size
	sim.air = float(sim.gear.air_ticks) * 0.15
	sim.step(Vector2i.ZERO, false, false, false)
	for tick: int in 2000:
		if sim.at_surface() and sim.move_left == 0:
			break
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.ZERO, true, false, false)
	assert_array(Array(sim.log.stops)).is_equal([TripLog.Stop.AIR, TripLog.Stop.BAG])
	assert_bool(sim.log.full).is_false()
	var profile: Profile = Profile.new()
	TripLog.note(profile, sim)
	assert_array(Array(profile.stops)).is_equal(Array(sim.log.stops))
	assert_array(Array(Profile.from_dict(profile.to_dict()).stops)).is_equal(Array(profile.stops))


func test_every_stop_is_told_apart_and_saved() -> void:
	var log: TripLog = TripLog.new()
	log.air = 0.1
	log.full = true
	log.cable = 0.0
	log.blows = TripLog.BLOWS
	log.heat = 1.0
	log.bends = TripLog.MANY_BENDS
	var copy: TripLog = TripLog.new()
	copy.restore(log.save())
	copy.close()
	assert_int(copy.stops.size()).is_equal(TripLog.COUNT)
	copy.close()
	assert_array(Array(copy.stops)).is_empty()
	assert_array(Array(TripLog.numbers_of(["bag", "nothing", 4, "bag"]))).is_equal(
		[TripLog.Stop.BAG]
	)
	assert_array(Array(TripLog.numbers_of("bag"))).is_empty()


func test_the_shop_names_what_helps_against_the_last_stop() -> void:
	var advice: ShopAdvice = ShopAdvice.of(_profile(5000, [TripLog.Stop.BAG]), 5000)
	assert_str(String(advice.id)).is_equal("bag")
	assert_bool(advice.buy).is_true()
	assert_str(advice.tag_key()).is_equal("SHOP_TAG_BAG")
	# Nothing stopped him: the one that gives the most for its price.
	advice = ShopAdvice.of(_profile(5000), 5000)
	assert_int(advice.why).is_equal(ShopAdvice.VALUE)
	# Too poor for anything: what he is nearest to, or what stopped him if that is not far.
	advice = ShopAdvice.of(_profile(0), 0)
	assert_bool(advice.buy).is_false()
	assert_int(advice.why).is_equal(ShopAdvice.NEXT)


func test_every_reason_has_words_and_every_cure_exists() -> void:
	for why: int in ShopAdvice.NEXT + 1:
		var advice: ShopAdvice = ShopAdvice.new()
		advice.why = why
		for key: String in [advice.tag_key(), advice.text_key()]:
			assert_str(tr(key)).is_not_equal(key)
	for stop: int in TripLog.COUNT:
		for part: StringName in ShopAdvice.CURES[stop]:
			assert_bool(UpgradeTable.IDS.has(part)).is_true()


func test_nothing_is_advised_to_who_owns_it_all() -> void:
	var profile: Profile = _profile(9000, [TripLog.Stop.AIR])
	for id: StringName in UpgradeTable.IDS:
		profile.levels[String(id)] = UpgradeTable.max_level(id)
	assert_str(String(ShopAdvice.of(profile, 9000).id)).is_empty()


func test_every_part_hangs_in_one_group_with_its_own_board() -> void:
	var seen: Array[StringName] = []
	for group: int in UpgradeTable.GROUPS.size():
		assert_str(tr(UpgradeTable.GROUP_KEYS[group])).is_not_equal(UpgradeTable.GROUP_KEYS[group])
		for id: StringName in UpgradeTable.GROUPS[group]:
			assert_int(UpgradeTable.group(id)).is_equal(group)
			seen.append(id)
		var lit: ImageTexture = ShelfBox.picture_of(group, true)
		assert_object(lit).is_not_same(ShelfBox.picture_of(group, false))
		assert_int(lit.get_width()).is_equal(ShelfBox.SIDE * ShelfBox.PIXEL)
	# The two tools for the cable have a shelf of their own.
	for id: StringName in UpgradeTable.TOOLS:
		assert_bool(seen.has(id)).is_false()
	assert_int(seen.size() + UpgradeTable.TOOLS.size()).is_equal(UpgradeTable.IDS.size())


func test_a_card_shows_whether_it_can_be_had() -> void:
	var profile: Profile = _profile(0, [TripLog.Stop.BAG])
	var card: ShopCard = auto_free(ShopCard.create(UpgradeTable.BAG))
	add_child(card)
	var dark: ShelfBox = null
	for money: int in [0, 900]:
		profile.money = money
		card.fill(profile, "6 > 9", ShopAdvice.of(profile, money))
		var board: ShelfBox = card.get_theme_stylebox("normal")
		assert_bool(board.lit).is_equal(money > 0)
		assert_int(board.group).is_equal(UpgradeTable.Group.HAUL)
		assert_object(board).is_not_same(dark)
		dark = board


## With 420 coins and a wall of small parts lit it used to name the dearest one.
func test_with_little_money_the_small_parts_come_first() -> void:
	var profile: Profile = _profile(420, [TripLog.Stop.AIR])
	for id: StringName in [UpgradeTable.CABLE, UpgradeTable.DRILL, UpgradeTable.TANK]:
		profile.levels[String(id)] = 2
	profile.levels["bag"] = 2
	profile.levels["winch"] = 1
	profile.levels["lamp"] = 1
	var advice: ShopAdvice = ShopAdvice.of(profile, 420)
	assert_int(advice.price).is_less(100)
	assert_bool(advice.buy).is_true()
	assert_str(String(advice.id)).is_equal("boots")
	assert_int(advice.why).is_equal(TripLog.Stop.AIR)


func test_it_says_to_wait_only_when_nothing_else_comes_close() -> void:
	var profile: Profile = _profile(170)
	for id: StringName in UpgradeTable.IDS:
		profile.levels[String(id)] = UpgradeTable.max_level(id)
	profile.levels["tank"] = 1
	profile.levels["survey"] = 0
	var tank: int = UpgradeTable.cost(UpgradeTable.TANK, 1)
	profile.money = tank
	assert_str(String(ShopAdvice.of(profile, tank).id)).is_equal("tank")
	assert_bool(ShopAdvice.of(profile, tank).buy).is_true()
	# One coin short: the survey could be had today, but it is not what he lacks.
	var advice: ShopAdvice = ShopAdvice.of(profile, tank - 1)
	assert_str(String(advice.id)).is_equal("tank")
	assert_bool(advice.buy).is_false()
	assert_int(advice.why).is_equal(ShopAdvice.NEXT)
	assert_int(ShopAdvice.WEIGHTS.size()).is_equal(UpgradeTable.IDS.size())
