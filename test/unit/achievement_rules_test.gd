extends GdUnitTestSuite
## AchievementTable and AchievementRules: every achievement can be earned, is earned once,
## and the ledger of the Profile keeps cables, shifts and natures.


func _sim() -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.DIRT)
	return MineSim.new(1, {}, world, CableTable.LINE, 0)


func test_every_achievement_has_a_unique_id_and_texts() -> void:
	var seen: Dictionary[String, bool] = {}
	for id: String in AchievementTable.IDS:
		assert_bool(seen.has(id)).is_false()
		seen[id] = true
		assert_bool(id.begins_with("ACH_")).is_true()
		for key: String in [id, AchievementTable.text_key(id)]:
			for locale: String in GameConfig.SUPPORTED_LOCALES:
				TranslationServer.set_locale(locale)
				assert_str(TranslationServer.translate(key)).is_not_equal(key)
	TranslationServer.set_locale("en")
	assert_int(AchievementTable.IDS.size()).is_greater_equal(30)


func test_a_new_profile_has_earned_nothing() -> void:
	assert_array(Array(AchievementRules.earned(Profile.new()))).is_empty()
	assert_array(Array(AchievementRules.earned(Profile.new(), _sim()))).is_empty()


## Every achievement is met by some profile or some mine: none is out of reach.
func test_every_achievement_can_be_earned() -> void:
	var profile: Profile = Profile.new()
	profile.total_sold = AchievementTable.RICH_SOLD
	profile.deepest_layer = 5
	profile.hearts = 3
	profile.cables_owned = PackedInt32Array([0, 1, 2, 3, 4, 5])
	for cable: int in CableTable.COUNT:
		profile.record_heart(cable, ShiftTable.LAST, cable)
	for nature: int in NatureTable.IDS.size():
		profile.record_heart(CableTable.LINE, 0, nature)
	profile.orders_done = RelicTable.COUNT
	profile.opened = RelicTable.closed()
	for relic: int in RelicTable.COUNT:
		profile.see_relic(relic)
	for contract: int in ContractTable.count():
		profile.finish_contract(contract)
	profile.best_endless = AchievementTable.ENDLESS_DEPTH
	profile.seeded = AchievementTable.SEEDED_COUNT
	for id: StringName in UpgradeTable.IDS:
		profile.levels[String(id)] = UpgradeTable.max_level(id)
	var sim: MineSim = _sim()
	sim.tally = {
		"heart": 1,
		"tension_peak": 40,
		"roots": AchievementTable.ROOTS_COUNT,
		"splices": 1,
		"sawn": AchievementTable.SAWN_COUNT,
		"plumb": AchievementTable.PLUMB_METRES,
		"strongbox": 1,
		"knots": AchievementTable.KNOTS_COUNT,
	}
	var earned: PackedStringArray = AchievementRules.earned(profile, sim)
	for id: String in AchievementTable.IDS:
		assert_bool(earned.has(id)).override_failure_message(id).is_true()


func test_grant_keeps_each_achievement_once() -> void:
	var profile: Profile = Profile.new()
	profile.total_sold = 10
	profile.deepest_layer = 2
	var first: PackedStringArray = AchievementRules.grant(profile)
	assert_array(Array(first)).contains_exactly(
		[AchievementTable.FIRST_SALE, AchievementTable.LAYER_2]
	)
	assert_array(Array(AchievementRules.grant(profile))).is_empty()
	assert_object(AchievementRules.progress(profile)).is_equal(
		Vector2i(2, AchievementTable.IDS.size())
	)
	var again: Profile = Profile.from_dict(profile.to_dict())
	assert_bool(again.feats.has(AchievementTable.LAYER_2)).is_true()


func test_a_lost_or_cut_heart_is_not_a_clean_one() -> void:
	var sim: MineSim = _sim()
	sim.tally = {"heart": 1, "tension_peak": 40, "heart_lost": 1, "cuts": 2}
	assert_bool(AchievementRules.is_met_in(AchievementTable.HEART_STRAIGHT, sim)).is_false()
	assert_bool(AchievementRules.is_met_in(AchievementTable.HEART_NO_CUT, sim)).is_false()
	sim.tally = {"heart": 1, "tension_peak": 80}
	assert_bool(AchievementRules.is_met_in(AchievementTable.HEART_STRAIGHT, sim)).is_false()
	assert_bool(AchievementRules.is_met_in(AchievementTable.HEART_NO_CUT, sim)).is_true()
	sim.tally = {"tension_peak": 10}
	assert_bool(AchievementRules.is_met_in(AchievementTable.HEART_STRAIGHT, sim)).is_false()


func test_the_ledger_keeps_the_hardest_shift_per_cable() -> void:
	var profile: Profile = Profile.new()
	assert_int(AchievementRules.cables_with_heart(profile)).is_equal(0)
	assert_bool(profile.record_heart(CableTable.HEMP, 0, NatureTable.PLAIN)).is_true()
	assert_bool(profile.record_heart(CableTable.HEMP, 0, NatureTable.PLAIN)).is_false()
	assert_bool(profile.record_heart(CableTable.HEMP, 4, NatureTable.IRON)).is_true()
	assert_bool(profile.record_heart(CableTable.HEMP, 2, NatureTable.IRON)).is_false()
	assert_int(profile.cable_shift[CableTable.HEMP]).is_equal(4)
	assert_int(AchievementRules.cables_with_heart(profile, 4)).is_equal(1)
	assert_int(AchievementRules.cables_with_heart(profile, 5)).is_equal(0)
	assert_int(profile.natures_won.size()).is_equal(2)
	assert_bool(profile.record_heart(99, 1, NatureTable.PLAIN)).is_false()
	var again: Profile = Profile.from_dict(profile.to_dict())
	assert_int(again.cable_shift[CableTable.HEMP]).is_equal(4)
	assert_int(again.cable_shift[CableTable.LINE]).is_equal(-1)
	assert_int(again.natures_won.size()).is_equal(2)


func test_the_ledger_survives_broken_data() -> void:
	var data: Dictionary = {
		"feats": ["ACH_NOPE", 5, AchievementTable.HEART, AchievementTable.HEART],
		"cable_shift": {"hemp": 99, "nope": 3, "line": "x"},
		"natures_won": ["iron", "lava", 7],
		"seeded": -4,
	}
	var profile: Profile = Profile.from_dict(data)
	assert_array(profile.feats).contains_exactly([AchievementTable.HEART])
	assert_int(profile.cable_shift[CableTable.HEMP]).is_equal(ShiftTable.LAST)
	assert_int(profile.cable_shift[CableTable.LINE]).is_equal(-1)
	assert_array(Array(profile.natures_won)).contains_exactly([NatureTable.IRON])
	assert_int(profile.seeded).is_equal(0)
