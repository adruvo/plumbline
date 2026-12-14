extends GdUnitTestSuite


func _all_but(open: StringName) -> Profile:
	var profile: Profile = Profile.new()
	for id: StringName in UpgradeTable.IDS:
		profile.levels[String(id)] = UpgradeTable.max_level(id)
	if open != &"":
		profile.levels[String(open)] = 0
	return profile


func test_a_new_miner_saves_for_the_cheapest_step() -> void:
	var goal: GoalRules = GoalRules.next(Profile.new(), 12, 4)
	assert_int(goal.kind).is_equal(GoalRules.Kind.SAVE)
	assert_str(String(goal.upgrade)).is_equal("tank")
	assert_int(goal.have).is_equal(12)
	assert_int(goal.need).is_equal(40)
	assert_float(goal.share()).is_equal_approx(0.3, 0.001)


func test_what_can_be_bought_is_said_and_the_best_of_it_named() -> void:
	var profile: Profile = Profile.new()
	profile.money = 15450
	var goal: GoalRules = GoalRules.next(profile, 0, 4)
	assert_int(goal.kind).is_equal(GoalRules.Kind.BUY)
	assert_str(String(goal.upgrade)).is_equal("jacket")
	assert_int(goal.more).is_equal(UpgradeTable.IDS.size() - 1)
	# Boots for 60 are no goal for somebody with 15450 coins, they are a purchase.
	goal = GoalRules.next(_rich(&"boots"), 0, 4)
	assert_int(goal.kind).is_equal(GoalRules.Kind.BUY)
	assert_int(goal.more).is_equal(0)


func _rich(open: StringName) -> Profile:
	var profile: Profile = _all_but(open)
	profile.money = 15450
	return profile


func test_the_bag_counts_and_a_goal_is_never_affordable() -> void:
	var profile: Profile = Profile.new()
	profile.money = 30
	assert_int(GoalRules.next(profile, 9, 4).kind).is_equal(GoalRules.Kind.SAVE)
	assert_int(GoalRules.next(profile, 10, 4).kind).is_equal(GoalRules.Kind.BUY)
	for money: int in range(0, 20000, 170):
		profile.money = money
		var goal: GoalRules = GoalRules.next(profile, 0, 4)
		if goal.kind == GoalRules.Kind.SAVE:
			assert_int(goal.need).is_greater(money)
		else:
			assert_int(goal.need).is_less_equal(money)


func test_with_every_upgrade_come_cables_and_then_depth() -> void:
	var profile: Profile = _all_but(&"")
	profile.best_depth = 80
	var goal: GoalRules = GoalRules.next(profile, 0, 4)
	assert_int(goal.kind).is_equal(GoalRules.Kind.CABLE)
	assert_int(goal.cable).is_equal(CableTable.SPRING)
	profile.money = 100000
	for type: int in CableTable.COUNT:
		profile.take_cable(type)
	goal = GoalRules.next(profile, 0, 59)
	assert_int(goal.kind).is_equal(GoalRules.Kind.DEPTH)
	assert_int(goal.need).is_equal(MineWorld.LAYER4_ROW + 1)
	profile.best_depth = 400
	profile.hearts = 1
	assert_int(GoalRules.next(profile, 0, 59).need).is_equal(401)


func test_the_demo_does_not_ask_for_cables_it_does_not_sell() -> void:
	var profile: Profile = _all_but(&"")
	profile.money = 100000
	profile.take_cable(CableTable.SPRING)
	assert_int(GoalRules.next(profile, 0, 4, false).kind).is_equal(GoalRules.Kind.DEPTH)


func test_who_has_seen_the_living_hall_wants_the_heart() -> void:
	var profile: Profile = _all_but(&"")
	for cable: int in CableTable.COUNT:
		profile.money = 1000
		profile.take_cable(cable)
	profile.money = 0
	profile.best_depth = MineWorld.LAYER5_ROW + 4
	assert_int(GoalRules.next(profile, 0, 180).kind).is_equal(GoalRules.Kind.HEART)
	profile.hearts = 1
	assert_int(GoalRules.next(profile, 0, 180).kind).is_equal(GoalRules.Kind.DEPTH)
