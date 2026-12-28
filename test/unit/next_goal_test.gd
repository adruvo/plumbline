extends GdUnitTestSuite
## NextGoal: every last screen names something to go for.


func test_before_the_heart_the_goal_panel_speaks() -> void:
	var goal: NextGoal = NextGoal.after(Profile.new(), NextGoal.After.MINE)
	assert_int(goal.kind).is_equal(NextGoal.Kind.SAVE)
	assert_str(String(goal.upgrade)).is_equal("cable")
	assert_int(goal.need).is_equal(50)
	assert_str(goal.key()).is_equal("NEXT_SAVE")


func test_after_the_old_drum_a_closed_shift_comes_first() -> void:
	var profile: Profile = Profile.new()
	profile.hearts = 7
	profile.natures_won = PackedInt32Array(range(HeartTable.COUNT))
	profile.drums = 1
	profile.shifts_open = 2
	var goal: NextGoal = NextGoal.after(profile, NextGoal.After.MINE)
	assert_int(goal.kind).is_equal(NextGoal.Kind.SHIFT)
	assert_int(goal.shift).is_equal(3)


func test_after_the_first_heart_the_missing_ones_are_next() -> void:
	var profile: Profile = Profile.new()
	profile.hearts = 1
	var goal: NextGoal = NextGoal.after(profile, NextGoal.After.MINE)
	assert_int(goal.kind).is_equal(NextGoal.Kind.HOOK)
	assert_bool(GreatWinch.has(profile, goal.nature)).is_false()


## The demo has no shifts, no other hearts and no endless mine to send anybody to.
func test_after_the_heart_the_demo_asks_only_for_what_it_has() -> void:
	var profile: Profile = Profile.new()
	profile.hearts = 1
	var asked: NextGoal.Kind = NextGoal.after(profile, NextGoal.After.MINE, -1, false).kind
	assert_array([NextGoal.Kind.BUY, NextGoal.Kind.SAVE]).contains([asked])


func test_with_every_shift_open_the_weakest_seal_is_next() -> void:
	var profile: Profile = Profile.new()
	profile.hearts = 7
	profile.natures_won = PackedInt32Array(range(HeartTable.COUNT))
	profile.drums = 1
	profile.shifts_open = ShiftTable.LAST
	profile.cables_owned = PackedInt32Array([CableTable.LINE, CableTable.SPRING])
	profile.cable_shift[CableTable.LINE] = 5
	profile.cable_shift[CableTable.SPRING] = 2
	var goal: NextGoal = NextGoal.after(profile, NextGoal.After.MINE)
	assert_int(goal.kind).is_equal(NextGoal.Kind.SEAL)
	assert_int(goal.cable).is_equal(CableTable.SPRING)
	assert_int(goal.shift).is_equal(3)
	# Every owned cable sealed on the last shift: the endless depth is left.
	profile.cable_shift[CableTable.LINE] = ShiftTable.LAST
	profile.cable_shift[CableTable.SPRING] = ShiftTable.LAST
	profile.best_endless = 260
	goal = NextGoal.after(profile, NextGoal.After.MINE)
	assert_int(goal.kind).is_equal(NextGoal.Kind.ENDLESS)
	assert_int(goal.have).is_equal(260)


func test_modes_have_their_own_goal() -> void:
	var profile: Profile = Profile.new()
	assert_int(NextGoal.after(profile, NextGoal.After.DAILY).kind).is_equal(NextGoal.Kind.DAILY)
	assert_int(NextGoal.after(profile, NextGoal.After.WEEKLY).kind).is_equal(NextGoal.Kind.WEEKLY)
	profile.best_endless = 30
	var deep: NextGoal = NextGoal.after(profile, NextGoal.After.ENDLESS)
	assert_int(deep.kind).is_equal(NextGoal.Kind.ENDLESS)
	assert_int(deep.need).is_equal(31)


func test_the_next_contract_is_open_and_not_done() -> void:
	var profile: Profile = Profile.new()
	profile.deepest_layer = 5
	profile.finish_contract(1)
	var goal: NextGoal = NextGoal.after(profile, NextGoal.After.CONTRACT, 0)
	assert_int(goal.kind).is_equal(NextGoal.Kind.CONTRACT)
	assert_int(goal.contract).is_not_equal(0)
	assert_int(goal.contract).is_not_equal(1)
	assert_bool(profile.is_contract_done(goal.contract)).is_false()
	assert_bool(ContractRules.is_unlocked(goal.contract, profile.deepest_layer)).is_true()


func test_every_key_is_translated_in_both_languages() -> void:
	var file: FileAccess = FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	var text: String = file.get_as_text()
	for key: String in NextGoal.KEYS:
		assert_bool(text.contains("\n%s," % key)).is_true()
