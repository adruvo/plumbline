extends GdUnitTestSuite
## Profile: money, the shop rules, records and hints.


func test_new_profile_owns_nothing() -> void:
	var profile: Profile = Profile.new()
	assert_int(profile.money).is_equal(0)
	assert_int(profile.level(UpgradeTable.CABLE)).is_equal(0)
	assert_bool(profile.can_buy(UpgradeTable.CABLE)).is_false()
	assert_bool(profile.buy(UpgradeTable.CABLE)).is_false()
	assert_float(profile.loadout().cable_length).is_equal(20.0)


func test_buying_takes_money_and_raises_the_level() -> void:
	var profile: Profile = Profile.new()
	profile.earn(60)
	profile.earn(-500)
	assert_int(profile.money).is_equal(60)
	assert_int(profile.total_sold).is_equal(60)
	assert_bool(profile.buy(UpgradeTable.CABLE)).is_true()
	assert_int(profile.money).is_equal(10)
	assert_int(profile.level(UpgradeTable.CABLE)).is_equal(1)
	assert_float(profile.loadout().cable_length).is_equal(30.0)
	assert_bool(profile.buy(UpgradeTable.CABLE)).is_false()


func test_lines_end_at_their_top_level() -> void:
	var profile: Profile = Profile.new()
	profile.money = 100000
	var bought: int = 0
	while profile.buy(UpgradeTable.SCANNER):
		bought += 1
	assert_int(bought).is_equal(UpgradeTable.max_level(UpgradeTable.SCANNER))
	assert_bool(profile.is_maxed(UpgradeTable.SCANNER)).is_true()
	assert_int(profile.next_cost(UpgradeTable.SCANNER)).is_equal(-1)


func test_next_goal_is_the_cheapest_open_step() -> void:
	var profile: Profile = Profile.new()
	assert_str(String(profile.next_goal())).is_equal("tank")
	profile.money = 1000000
	for id: StringName in UpgradeTable.IDS:
		while profile.buy(id):
			pass
	assert_str(String(profile.next_goal())).is_equal("")


func test_records_and_hints() -> void:
	var profile: Profile = Profile.new()
	assert_bool(profile.record_descent(12, 300, false)).is_true()
	assert_bool(profile.record_descent(9, 500, true)).is_false()
	assert_int(profile.best_depth).is_equal(12)
	assert_int(profile.best_value).is_equal(500)
	assert_int(profile.descents).is_equal(2)
	assert_int(profile.wins).is_equal(1)
	assert_bool(profile.claim_hint("dig")).is_true()
	assert_bool(profile.claim_hint("dig")).is_false()
	profile.see_relic(2)
	profile.see_relic(2)
	assert_int(profile.relics_seen.size()).is_equal(1)


func test_dictionary_round_trip_through_json() -> void:
	var profile: Profile = Profile.new()
	profile.money = 321
	profile.levels = {"cable": 2, "drill": 1}
	profile.record_descent(30, 900, true)
	profile.claim_hint("reel")
	profile.see_relic(4)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(profile.to_dict()))
	var copy: Profile = Profile.from_dict(parsed)
	assert_int(copy.money).is_equal(321)
	assert_int(copy.level(UpgradeTable.CABLE)).is_equal(2)
	assert_int(copy.level(UpgradeTable.DRILL)).is_equal(1)
	assert_int(copy.best_depth).is_equal(30)
	assert_int(copy.wins).is_equal(1)
	assert_bool(copy.claim_hint("reel")).is_false()
	assert_bool(copy.relics_seen.has(4)).is_true()


func test_broken_data_gives_a_clean_profile() -> void:
	var data: Dictionary = {
		"money": -5,
		"levels": {"cable": 99, "drill": "x"},
		"hints_seen": [1, "a", "a"],
		"relics_seen": [77, 1],
		"best_depth": "deep",
	}
	var profile: Profile = Profile.from_dict(data)
	assert_int(profile.money).is_equal(0)
	assert_int(profile.level(UpgradeTable.CABLE)).is_equal(
		UpgradeTable.max_level(UpgradeTable.CABLE)
	)
	assert_int(profile.level(UpgradeTable.DRILL)).is_equal(0)
	assert_int(profile.hints_seen.size()).is_equal(1)
	assert_int(profile.relics_seen.size()).is_equal(1)
	assert_int(profile.best_depth).is_equal(0)
	assert_int(Profile.from_dict({"levels": 3, "hints_seen": 4}).money).is_equal(0)


func test_cables_are_bought_once_and_stay() -> void:
	var profile: Profile = Profile.new()
	assert_bool(profile.owns_cable(CableTable.LINE)).is_true()
	assert_bool(profile.take_cable(CableTable.SPRING)).is_false()
	assert_bool(profile.take_cable(99)).is_false()
	profile.money = CableTable.PRICE[CableTable.SPRING] + 5
	assert_bool(profile.take_cable(CableTable.SPRING)).is_true()
	assert_int(profile.money).is_equal(5)
	assert_int(profile.cable).is_equal(CableTable.SPRING)
	assert_bool(profile.take_cable(CableTable.LINE)).is_true()
	assert_bool(profile.take_cable(CableTable.SPRING)).is_true()
	assert_int(profile.money).is_equal(5)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(profile.to_dict()))
	var copy: Profile = Profile.from_dict(parsed)
	assert_int(copy.cable).is_equal(CableTable.SPRING)
	assert_bool(copy.owns_cable(CableTable.CHAIN)).is_false()


func test_contracts_and_the_deepest_layer_are_kept() -> void:
	var profile: Profile = Profile.new()
	assert_bool(profile.finish_contract(2)).is_true()
	assert_bool(profile.finish_contract(2)).is_false()
	profile.reach_layer(3)
	profile.reach_layer(2)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(profile.to_dict()))
	var copy: Profile = Profile.from_dict(parsed)
	assert_bool(copy.is_contract_done(2)).is_true()
	assert_bool(copy.is_contract_done(1)).is_false()
	assert_int(copy.deepest_layer).is_equal(3)
	var broken: Profile = Profile.from_dict(
		{"cable": "gold", "cables_owned": ["x", 3], "contracts_done": ["nope", 4, "rush"]}
	)
	assert_int(broken.cable).is_equal(CableTable.LINE)
	assert_int(broken.contracts_done.size()).is_equal(1)


func test_the_shop_starts_small_and_grows_with_what_was_earned() -> void:
	var profile: Profile = Profile.new()
	assert_bool(profile.sells(UpgradeTable.CABLE)).is_true()
	assert_bool(profile.sells(UpgradeTable.WINCH)).is_false()
	profile.earn(60)
	assert_bool(profile.sells(UpgradeTable.WINCH)).is_true()
	assert_bool(profile.sells(UpgradeTable.SCANNER)).is_false()
	# Spending does not take the cards away again.
	profile.money = 0
	assert_bool(profile.sells(UpgradeTable.WINCH)).is_true()
	profile.earn(UpgradeTable.opens_at(UpgradeTable.SCANNER))
	assert_bool(profile.can_buy(UpgradeTable.SCANNER)).is_true()
	# What is owned stays in the shop, whatever an old save says about earnings.
	var old: Profile = Profile.new()
	old.levels = {"survey": 1}
	assert_bool(old.sells(UpgradeTable.SURVEY)).is_true()


func test_a_choice_of_one_is_no_choice() -> void:
	var profile: Profile = Profile.new()
	profile.descents = 3
	assert_bool(profile.has_a_choice()).is_false()
	profile.money = CableTable.PRICE[CableTable.SPRING]
	assert_bool(profile.has_a_choice()).is_true()
	profile.money = 0
	profile.reach_layer(2)
	assert_bool(profile.has_a_choice()).is_true()
