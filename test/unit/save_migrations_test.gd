extends GdUnitTestSuite


func test_defaults_are_current_version() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_bool(SaveMigrations.can_migrate(data)).is_true()
	assert_int(SaveProfile.best_score(data)).is_equal(0)


func test_version_of_handles_json_numbers_and_garbage() -> void:
	assert_int(SaveMigrations.version_of({"version": 2.0})).is_equal(2)
	assert_int(SaveMigrations.version_of({"version": 2})).is_equal(2)
	assert_int(SaveMigrations.version_of({"version": 2.5})).is_equal(0)
	assert_int(SaveMigrations.version_of({"version": "3"})).is_equal(0)
	assert_int(SaveMigrations.version_of({})).is_equal(0)


func test_v1_migrates_through_every_step() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 1.0, "score": 42.0})
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_int(SaveProfile.best_score(data)).is_equal(42)
	assert_int(SaveProfile.runs(data)).is_equal(1)
	assert_int(SaveProfile.pickups(data)).is_equal(0)
	assert_bool(data.has("score")).is_false()
	assert_bool(data.has("unlocked")).is_true()


func test_v1_with_zero_score_has_no_runs() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 1, "score": 0})
	assert_int(SaveProfile.runs(data)).is_equal(0)


func test_v2_migrates() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 2, "best_score": 17, "runs": 5})
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_int(SaveProfile.best_score(data)).is_equal(17)
	assert_int(SaveProfile.runs(data)).is_equal(5)


func test_current_version_is_kept_and_missing_keys_filled() -> void:
	var source: Dictionary = {"version": 3, "profile": {"best_score": 9}, "extra": "kept"}
	var data: Dictionary = SaveMigrations.migrate(source)
	assert_int(SaveProfile.best_score(data)).is_equal(9)
	assert_int(SaveProfile.runs(data)).is_equal(0)
	assert_str(str(data["extra"])).is_equal("kept")
	assert_bool(data.has("daily")).is_true()
	assert_bool(source.has("daily")).is_false()


func test_unknown_versions_are_rejected() -> void:
	assert_dict(SaveMigrations.migrate({"version": 99})).is_empty()
	assert_dict(SaveMigrations.migrate({"version": 0})).is_empty()
	assert_dict(SaveMigrations.migrate({"score": 5})).is_empty()
	assert_bool(SaveMigrations.can_migrate({"version": 99})).is_false()


func test_wrong_value_types_do_not_crash() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 1, "score": "many"})
	assert_int(SaveProfile.best_score(data)).is_equal(0)


func test_profile_record_run() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_bool(SaveProfile.record_run(data, 5, 5)).is_true()
	assert_bool(SaveProfile.record_run(data, 3, 3)).is_false()
	assert_bool(SaveProfile.record_run(data, 5, -2)).is_false()
	assert_int(SaveProfile.best_score(data)).is_equal(5)
	assert_int(SaveProfile.runs(data)).is_equal(3)
	assert_int(SaveProfile.pickups(data)).is_equal(8)


func test_profile_reads_from_broken_data() -> void:
	assert_int(SaveProfile.best_score({})).is_equal(0)
	assert_int(SaveProfile.best_score({"profile": "nope"})).is_equal(0)
	assert_int(SaveProfile.runs({"profile": {"runs": "x"}})).is_equal(0)
	var data: Dictionary = {}
	SaveProfile.record_run(data, 2, 2)
	assert_int(SaveProfile.best_score(data)).is_equal(2)


func test_v3_gets_an_empty_mine_and_keeps_the_rest() -> void:
	var source: Dictionary = {
		"version": 3, "profile": {"best_score": 9, "runs": 3, "pickups": 21}, "unlocked": ["hat"]
	}
	var data: Dictionary = SaveMigrations.migrate(source)
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_int(SaveProfile.best_score(data)).is_equal(9)
	assert_dict(data["mine"]).is_empty()
	assert_dict(data["run"]).is_empty()
	assert_array(data["unlocked"]).is_equal(["hat"])
	assert_bool(source.has("mine")).is_false()


func test_v4_mine_profile_survives_migration() -> void:
	var profile: Profile = Profile.new()
	profile.money = 120
	profile.buy(UpgradeTable.CABLE)
	var data: Dictionary = SaveMigrations.defaults()
	data["mine"] = profile.to_dict()
	var text: String = JSON.stringify(data)
	var parsed: Dictionary = JSON.parse_string(text)
	var mine: Dictionary = SaveMigrations.migrate(parsed)["mine"]
	var loaded: Profile = Profile.from_dict(mine)
	assert_int(loaded.money).is_equal(profile.money)
	assert_int(loaded.level(UpgradeTable.CABLE)).is_equal(1)


func test_v12_gets_its_money_back_for_what_nobody_sells_any_more() -> void:
	var levels: Dictionary = {"cable": 3, "grease": 2, "beacon": 1, "jacket": 9, "survey": 0}
	var source: Dictionary = {"version": 12, "mine": {"money": 100, "levels": levels}, "run": {}}
	var mine: Dictionary = SaveMigrations.migrate(source)["mine"]
	assert_int(mine["money"]).is_equal(100 + 60 + 400 + 500 + 900 + 6700)
	assert_dict(mine["levels"]).is_equal({"cable": 3, "rig": 0})
	# Only once, and nobody gets anything for nothing.
	var again: Dictionary = SaveMigrations.migrate({"version": 14, "mine": mine, "run": {}})["mine"]
	assert_int(again["money"]).is_equal(mine["money"])
	assert_dict(SaveMigrations.migrate({"version": 12, "mine": {}, "run": {}})["mine"]).is_empty()


func test_v8_has_never_drawn_other_charts() -> void:
	var source: Dictionary = {"version": 8, "mine": {"hearts": 1, "chart_seed": 5}, "run": {}}
	var mine: Dictionary = SaveMigrations.migrate(source)["mine"]
	var profile: Profile = Profile.from_dict(mine)
	assert_int(profile.redraws).is_equal(0)
	assert_int(profile.chart_seed).is_equal(5)
	var empty: Dictionary = SaveMigrations.migrate({"version": 8, "mine": {}, "run": {}})
	assert_dict(empty["mine"]).is_empty()


func test_v7_gets_the_charts_and_keeps_its_hearts() -> void:
	var source: Dictionary = {"version": 7, "mine": {"hearts": 2, "money": 40}, "run": {}}
	var mine: Dictionary = SaveMigrations.migrate(source)["mine"]
	var profile: Profile = Profile.from_dict(mine)
	assert_int(profile.orders_done).is_equal(0)
	assert_int(profile.last_nature).is_equal(NatureTable.PLAIN)
	assert_int(RelicShelf.open(profile).size()).is_equal(RelicShelf.HEART_OPENS)
	assert_int(profile.money).is_equal(40)


func test_v4_gets_one_cable_and_the_layer_it_had_reached() -> void:
	var cases: Array[Vector3i] = [Vector3i(12, 0, 1), Vector3i(40, 0, 2), Vector3i(62, 1, 3)]
	for case: Vector3i in cases:
		var source: Dictionary = {
			"version": 4, "mine": {"best_depth": case.x, "wins": case.y, "money": 7}, "run": {}
		}
		var data: Dictionary = SaveMigrations.migrate(source)
		assert_dict(data["trial"]).is_empty()
		var mine: Dictionary = data["mine"]
		var profile: Profile = Profile.from_dict(mine)
		assert_int(profile.deepest_layer).is_equal(case.z)
		assert_int(profile.money).is_equal(7)
		assert_array(Array(profile.cables_owned)).is_equal([CableTable.LINE])
		assert_array(profile.contracts_done).is_empty()
	var empty: Dictionary = SaveMigrations.migrate({"version": 4, "mine": {}, "run": {}})
	assert_dict(empty["mine"]).is_empty()
