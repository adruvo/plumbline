extends GdUnitTestSuite
## What a blackout costs, and how he gets it back: StakeRules.

var _profile: Profile


## He fell in a mine that paid this much, with this much money in his purse.
func _fallen(money: int, banked: int) -> MineSim:
	var profile: Profile = Profile.new()
	_profile = profile
	profile.first_dives = TaleTable.OPENINGS
	profile.levels = {"cable": 3}
	profile.money = money
	var sim: MineSim = MineSim.new(7, profile.levels, MineWorld.generate_career(7, 0))
	TripDealer.begin(sim, profile)
	sim.banked = banked
	sim.cell = Vector2i(MineWorld.SHAFT_X, 30)
	sim.state = MineSim.State.LOST
	return sim


func test_a_blackout_takes_a_third_of_this_mine_and_no_upgrade() -> void:
	var sim: MineSim = _fallen(900, 600)
	var profile: Profile = _profile
	assert_int(StakeRules.note(profile, sim)).is_equal(200)
	assert_int(profile.money).is_equal(700)
	assert_int(profile.lost_pack.y).is_equal(200)
	assert_int(profile.level(&"cable")).is_equal(3)
	# A lighter pack does not take its place.
	sim.banked = 90
	StakeRules.note(profile, sim)
	assert_int(profile.lost_pack.y).is_equal(200)


func test_a_beginner_keeps_his_first_coins_and_a_win_costs_nothing() -> void:
	var sim: MineSim = _fallen(100, 600)
	assert_int(StakeRules.note(_profile, sim)).is_equal(40)
	# Too little for a pack is not taken either.
	sim = _fallen(70, 600)
	assert_int(StakeRules.note(_profile, sim)).is_equal(0)
	assert_int(_profile.money).is_equal(70)
	sim = _fallen(900, 600)
	sim.state = MineSim.State.WON
	assert_int(StakeRules.note(_profile, sim)).is_equal(0)


func test_the_pack_lies_in_the_next_mine_and_is_won_back() -> void:
	var profile: Profile = Profile.new()
	profile.first_dives = TaleTable.OPENINGS
	profile.levels = {"cable": 3}
	profile.lost_pack = Vector2i(60, 240)
	profile = Profile.from_dict(profile.to_dict())
	assert_object(profile.lost_pack).is_equal(Vector2i(60, 240))
	var sim: MineSim = MineSim.new(9, profile.levels, MineWorld.generate_career(9, 0))
	TripDealer.begin(sim, profile)
	var at: int = -1
	for key: int in sim.items:
		if sim.items[key] == RoomTable.Item.PACK:
			at = key
	assert_int(at).is_greater(0)
	var row: int = MineWorld.cell_of(at).y
	assert_int(row).is_less(int(MineCable.limit(sim)))
	sim.cell = MineWorld.cell_of(at)
	MineItems.arrive(sim)
	assert_int(sim.tales.purse).is_equal(240)
	StakeRules.note(profile, sim)
	assert_object(profile.lost_pack).is_equal(Vector2i.ZERO)
