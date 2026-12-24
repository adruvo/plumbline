extends GdUnitTestSuite
## PaidHelp: what late money is good for. Both relics of a chest, a mended cable, other charts.


func _sim() -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.DIRT)
	return MineSim.new(1, {"cable": 4}, world)


func _rich(money: int) -> Profile:
	var profile: Profile = Profile.new()
	profile.money = money
	return profile


func _open_chest(sim: MineSim, first: int, second: int) -> void:
	sim.offer = PackedInt32Array([first, second])


func test_both_relics_of_a_chest_cost_twice_as_much_every_time() -> void:
	var sim: MineSim = _sim()
	var profile: Profile = _rich(PaidHelp.BOTH_PRICE * 3)
	_open_chest(sim, RelicTable.LUNG, RelicTable.BIT)
	assert_bool(PaidHelp.take_both(sim, profile)).is_true()
	assert_int(profile.money).is_equal(PaidHelp.BOTH_PRICE * 2)
	sim.step(Vector2i.ZERO, false, false, false)
	assert_array(Array(sim.relics)).is_equal([RelicTable.LUNG, RelicTable.BIT])
	assert_array(Array(sim.offer)).is_empty()
	assert_int(PaidHelp.both_price(sim)).is_equal(PaidHelp.BOTH_PRICE * 2)
	_open_chest(sim, RelicTable.SPOOL, RelicTable.SAW)
	assert_bool(PaidHelp.take_both(sim, profile)).is_true()
	assert_int(profile.money).is_equal(0)
	# The price goes with the mine, also through the save.
	var again: MineSim = MineSnapshot.restore(MineSnapshot.save(sim))
	assert_int(PaidHelp.both_price(again)).is_equal(PaidHelp.BOTH_PRICE * 4)


func test_who_cannot_pay_still_picks_one() -> void:
	var sim: MineSim = _sim()
	var profile: Profile = _rich(PaidHelp.BOTH_PRICE - 1)
	assert_bool(PaidHelp.take_both(sim, profile)).is_false()
	_open_chest(sim, RelicTable.LUNG, RelicTable.BIT)
	assert_bool(PaidHelp.take_both(sim, profile)).is_false()
	assert_int(profile.money).is_equal(PaidHelp.BOTH_PRICE - 1)
	sim.offer_pick = 1
	sim.step(Vector2i.ZERO, false, false, false)
	assert_array(Array(sim.relics)).is_equal([RelicTable.BIT])


func test_a_lost_cable_is_mended_at_a_winch_by_the_metre() -> void:
	var sim: MineSim = _sim()
	var whole: float = MineCable.limit(sim)
	var profile: Profile = _rich(PaidHelp.MEND_PRICE * 10)
	assert_int(PaidHelp.metres_lost(sim)).is_equal(0)
	assert_bool(PaidHelp.mend(sim, profile)).is_false()
	sim.cut_loss = 5.0
	sim.drum_loss = 1.5
	assert_float(MineCable.limit(sim)).is_less(whole)
	assert_int(PaidHelp.metres_lost(sim)).is_equal(7)
	sim.cell = MineSim.ANCHOR + Vector2i(0, 6)
	assert_bool(PaidHelp.mend(sim, profile)).is_false()
	sim.cell = MineSim.ANCHOR
	assert_bool(PaidHelp.mend(sim, profile)).is_true()
	assert_int(profile.money).is_equal(PaidHelp.MEND_PRICE * 3)
	assert_float(MineCable.limit(sim)).is_equal_approx(whole, 0.001)
	sim.cut_loss = 5.0
	assert_bool(PaidHelp.mend(sim, profile)).is_false()


func test_other_charts_cost_more_every_time_until_the_next_mine() -> void:
	var profile: Profile = _rich(100000)
	assert_int(profile.redraw_price()).is_equal(PaidHelp.REDRAW_PRICE)
	assert_bool(profile.redraw_charts()).is_true()
	assert_bool(profile.redraw_charts()).is_true()
	assert_int(profile.money).is_equal(100000 - PaidHelp.REDRAW_PRICE * 3)
	assert_int(profile.redraw_price()).is_equal(PaidHelp.REDRAW_PRICE * 4)
	var loaded: Profile = Profile.from_dict(profile.to_dict())
	assert_int(loaded.redraw_price()).is_equal(PaidHelp.REDRAW_PRICE * 4)
	profile.record_descent(20, 0, false)
	assert_int(profile.redraw_price()).is_equal(PaidHelp.REDRAW_PRICE)
	assert_int(PaidHelp.redraw_price(1000)).is_greater(0)


func test_the_harness_is_made_over_the_heart_and_bears_half_of_it() -> void:
	var profile: Profile = Profile.new()
	profile.money = PaidHelp.HARNESS_PRICE
	var sim: MineSim = MineSim.new(3, {"cable": 5})
	assert_int(PaidHelp.harness_price(sim)).is_equal(0)
	sim.begin_at_station(3)
	assert_int(PaidHelp.harness_price(sim)).is_equal(PaidHelp.HARNESS_PRICE)
	var hard: float = MineHeart.pull(sim)
	assert_bool(PaidHelp.buy_harness(sim, profile)).is_true()
	assert_int(profile.money).is_equal(0)
	assert_float(MineHeart.pull(sim)).is_less(hard * 0.6)
	assert_bool(PaidHelp.buy_harness(sim, profile)).is_false()
	assert_int(PaidHelp.harness_price(MineSnapshot.restore(MineSnapshot.save(sim)))).is_equal(0)


func test_the_harness_comes_down_the_cable_to_who_carries_the_heart() -> void:
	var sim: MineSim = MineSim.new(3, {"cable": 5})
	sim.begin_at_station(3)
	sim.cell.y += 6
	assert_bool(sim.at_base()).is_false()
	assert_int(PaidHelp.harness_price(sim)).is_equal(0)
	assert_bool(MineHeart.take(sim)).is_true()
	assert_int(PaidHelp.harness_price(sim)).is_equal(PaidHelp.HARNESS_PRICE)
	sim.goal_layer = 3
	assert_int(PaidHelp.harness_price(sim)).is_equal(0)
