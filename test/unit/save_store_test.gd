extends GdUnitTestSuite

const FIXTURES: String = "res://test/fixtures/saves/"

var _dir: String
var _path: String


func before_test() -> void:
	_dir = create_temp_dir("save_store")
	_path = _dir.path_join("save.json")
	SaveStore.new(_path).delete_all()


func _store_with(fixture: String) -> SaveStore:
	DirAccess.copy_absolute(FIXTURES + fixture, _path)
	return SaveStore.new(_path)


func _read_json(file_path: String) -> Dictionary:
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file_path))
	return parsed


func test_missing_file_gives_defaults() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.NEW)
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)


func test_fixture_v1_loads_and_migrates() -> void:
	var store: SaveStore = _store_with("v1.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	assert_int(SaveProfile.best_score(data)).is_equal(42)
	assert_int(SaveProfile.runs(data)).is_equal(1)


func test_fixture_v2_loads_and_migrates() -> void:
	var store: SaveStore = _store_with("v2.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	assert_int(SaveProfile.best_score(data)).is_equal(17)
	assert_int(SaveProfile.runs(data)).is_equal(5)


func test_fixture_v7_is_migrated() -> void:
	var store: SaveStore = _store_with("v7.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	var mine: Dictionary = data["mine"]
	var profile: Profile = Profile.from_dict(mine)
	assert_int(profile.hearts).is_equal(2)
	assert_int(profile.best_endless).is_equal(431)
	assert_int(profile.shift).is_equal(ShiftTable.RUSTY_WINCH)
	assert_bool(profile.can_start_at(ShiftTable.START_ENDLESS)).is_true()


func test_fixture_v14_loads_unchanged_and_v12_keeps_its_open_relics() -> void:
	var store: SaveStore = _store_with("v14.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.OK)
	var profile: Profile = Profile.from_dict(Loose.dict(data["mine"]))
	# Two of the three tales hang on the board as jobs since 0.20.0.
	assert_array(Array(profile.tales_told)).is_equal([TaleTable.Tale.MOLE])
	assert_array(Array(profile.tales_known)).is_empty()
	assert_int(RigTable.level_of(profile.levels)).is_equal(RigTable.HOIST)
	assert_int(profile.level(UpgradeTable.CABLE)).is_equal(2)
	# Everything of the version before is kept, and he has none of the rigging yet.
	store = _store_with("v12.json")
	data = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	assert_int(RigTable.level_of(Profile.from_dict(Loose.dict(data["mine"])).levels)).is_equal(0)
	profile = Profile.from_dict(Loose.dict(data["mine"]))
	assert_int(profile.tales_told.size()).is_equal(1)
	assert_array(Array(profile.tales_known)).is_empty()
	assert_array(Array(profile.stops)).is_equal([TripLog.Stop.BAG])
	assert_int(profile.first_dives).is_equal(5)
	store = _store_with("v12.json")
	data = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	profile = Profile.from_dict(Loose.dict(data["mine"]))
	assert_int(RelicShelf.open(profile).size()).is_equal(5)
	assert_int(profile.money).is_equal(85)
	assert_int(profile.level(UpgradeTable.CABLE)).is_equal(2)


## Everything is kept, and nobody has been told a tale yet.
func test_fixture_v11_has_every_tale_before_it() -> void:
	var store: SaveStore = _store_with("v11.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	var profile: Profile = Profile.from_dict(Loose.dict(data["mine"]))
	assert_array(Array(profile.tales_told)).is_empty()
	assert_int(profile.first_dives).is_equal(3)
	assert_bool(profile.rescued).is_false()
	assert_int(profile.redraws).is_equal(2)


## Who has dug before is past the first trips, and the porter of their yard stays.
func test_fixture_v10_is_past_the_first_trips() -> void:
	var store: SaveStore = _store_with("v10.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	var profile: Profile = Profile.from_dict(Loose.dict(data["mine"]))
	assert_int(profile.first_dives).is_equal(TaleTable.OPENINGS)
	assert_bool(profile.rescued).is_true()
	assert_int(profile.redraws).is_equal(2)
	assert_array(profile.feats).contains_exactly(
		[AchievementTable.FIRST_SALE, AchievementTable.LAYER_2]
	)
	assert_int(profile.cable_shift[CableTable.HEMP]).is_equal(5)
	assert_int(profile.cable_shift[CableTable.GLASS]).is_equal(-1)
	assert_int(profile.natures_won.size()).is_equal(2)
	assert_int(profile.seeded).is_equal(1)


## The ledger starts from what an old save shows: one common heart, the digs on its lists.
func test_fixture_v9_gets_the_ledger() -> void:
	var store: SaveStore = _store_with("v9.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	var profile: Profile = Profile.from_dict(Loose.dict(data["mine"]))
	assert_int(profile.redraws).is_equal(2)
	assert_int(profile.redraw_price()).is_equal(4 * PaidHelp.REDRAW_PRICE)
	assert_array(Array(profile.natures_won)).contains_exactly([NatureTable.PLAIN])
	# One day and one week on the lists.
	assert_int(profile.seeded).is_equal(2)
	assert_array(profile.feats).is_empty()
	# What it had done is earned at the first look.
	var earned: PackedStringArray = AchievementRules.earned(profile)
	assert_bool(earned.has(AchievementTable.HEART)).is_true()
	assert_bool(earned.has(AchievementTable.LIVING_HALL)).is_true()


## A running descent that cannot be read is dropped; the profile stays.
func test_a_broken_descent_in_a_good_file_is_dropped() -> void:
	assert_object(MineSnapshot.restore({"format": MineSnapshot.FORMAT, "tiles": "AAAA"})).is_null()
	assert_object(MineSnapshot.restore({"format": 99})).is_null()
	assert_object(MineSnapshot.restore({})).is_null()


func test_fixture_v8_is_migrated() -> void:
	var store: SaveStore = _store_with("v8.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	var mine: Dictionary = data["mine"]
	var profile: Profile = Profile.from_dict(mine)
	assert_int(profile.orders_done).is_equal(3)
	assert_int(profile.chart_seed).is_equal(5512)
	assert_int(profile.last_nature).is_equal(NatureTable.FAULTED)
	assert_bool(profile.owns_cable(CableTable.GLASS)).is_true()


## A descent of v0.3.0 in the Vault: its goal was the lock, now the Living Rock lies under it.
func test_fixture_v6_with_a_descent_gets_the_living_rock() -> void:
	var store: SaveStore = _store_with("v6_run.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	var run: Dictionary = data["run"]
	var sim: MineSim = MineSnapshot.restore(run)
	assert_object(sim).is_not_null()
	assert_object(sim.cell).is_equal(Vector2i(15, 131))
	assert_int(sim.shift).is_equal(ShiftTable.LOOSE_ROCK)
	assert_int(sim.cargo.size()).is_equal(Tiles.ORE_COUNT)
	assert_int(sim.cargo[7]).is_equal(3)
	assert_int(sim.goal_layer).is_equal(DemoRules.LAST_LAYER)
	assert_int(sim.world.tiles.size()).is_equal(MineWorld.WIDTH * MineWorld.HEIGHT)
	assert_int(sim.world.tile(4, MineWorld.LOCK_ROW)).is_equal(Tiles.LOCK)
	assert_int(sim.world.count_of(Tiles.PEARL)).is_greater(5)
	assert_int(sim.items.values().count(RoomTable.Item.HEART)).is_equal(1)
	for tick: int in 900:
		sim.step(Vector2i.ZERO, true, false, false)
	assert_bool(sim.at_base()).is_true()


func test_fixture_v6_migrates() -> void:
	var store: SaveStore = _store_with("v6.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	var mine: Dictionary = data["mine"]
	var profile: Profile = Profile.from_dict(mine)
	assert_int(profile.hearts).is_equal(0)
	assert_bool(profile.can_start_at(ShiftTable.START_ENDLESS)).is_false()
	assert_int(profile.cable).is_equal(CableTable.HEMP)
	assert_int(profile.deepest_layer).is_equal(5)
	assert_int(profile.shifts_open).is_equal(2)
	assert_int(profile.shift).is_equal(1)
	var weekly: Dictionary = data["weekly"]
	assert_int(int(str(weekly["2971"]))).is_equal(5400)


func test_fixture_v5_migrates() -> void:
	var store: SaveStore = _store_with("v5.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	var mine: Dictionary = data["mine"]
	var profile: Profile = Profile.from_dict(mine)
	assert_int(profile.money).is_equal(85)
	assert_int(profile.cable).is_equal(CableTable.SPRING)
	assert_bool(profile.owns_cable(CableTable.CHAIN)).is_false()
	assert_int(profile.contracts_done.size()).is_equal(2)
	assert_int(profile.deepest_layer).is_equal(3)
	assert_int(profile.shifts_open).is_equal(0)
	assert_dict(data["trial"]).is_empty()
	assert_dict(data["weekly"]).is_empty()


## A descent of v0.2.0 in the Kiln: the mine above stays, the Magnet Vault lies under it.
func test_fixture_v5_with_a_descent_goes_on_above_the_vault() -> void:
	var store: SaveStore = _store_with("v5_run.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	var mine: Dictionary = data["mine"]
	# He had broken the gate, which was the end of the game then.
	assert_int(Profile.from_dict(mine).shifts_open).is_equal(1)
	var run: Dictionary = data["run"]
	var sim: MineSim = MineSnapshot.restore(run)
	assert_object(sim).is_not_null()
	assert_object(sim.cell).is_equal(Vector2i(18, 84))
	assert_object(sim.anchor).is_equal(MineWorld.STATION)
	assert_int(sim.stations).is_equal(1)
	assert_int(sim.cargo[5]).is_equal(7)
	assert_int(sim.shift).is_equal(0)
	assert_int(sim.world.tiles.size()).is_equal(MineWorld.WIDTH * MineWorld.HEIGHT)
	assert_int(sim.world.tile(4, MineWorld.GATE_ROW)).is_equal(Tiles.GATE)
	assert_int(sim.world.tile(4, MineWorld.LOCK_ROW)).is_equal(Tiles.LOCK)
	assert_int(sim.world.count_of(Tiles.MAGNET)).is_greater(40)
	var money: int = sim.banked
	# The cable was hot already, and heat slows the winch since v0.4.0.
	sim.heat = 0.0
	for tick: int in 2400:
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.ZERO, true, false, false)
		if sim.at_base() and sim.move_left == 0:
			break
	assert_bool(sim.at_base()).is_true()
	assert_int(sim.banked).is_greater(money)


func test_fixture_v4_with_a_descent_goes_on_in_the_deeper_mine() -> void:
	var store: SaveStore = _store_with("v4_run.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	var mine: Dictionary = data["mine"]
	var profile: Profile = Profile.from_dict(mine)
	assert_int(profile.money).is_equal(210)
	assert_int(profile.cable).is_equal(CableTable.LINE)
	assert_int(profile.deepest_layer).is_equal(2)
	var run: Dictionary = data["run"]
	var sim: MineSim = MineSnapshot.restore(run)
	assert_object(sim).is_not_null()
	assert_object(sim.cell).is_equal(Vector2i(14, 11))
	assert_float(sim.cable_used()).is_equal_approx(12.04, 0.01)
	assert_bool(sim.relics.has(RelicTable.LUNG)).is_true()
	assert_int(sim.world.tiles.size()).is_equal(MineWorld.WIDTH * MineWorld.HEIGHT)
	# The old seal is where it was, the Kiln lies under the hall.
	assert_int(sim.world.tile(4, MineWorld.SEAL_ROW)).is_equal(Tiles.SEAL)
	assert_int(sim.world.tile(4, MineWorld.LAYER3_ROW)).is_equal(Tiles.EMPTY)
	assert_int(sim.world.count_of(Tiles.OPAL)).is_greater(10)
	for room: Vector4i in sim.rooms:
		assert_int(room.z).is_greater(MineWorld.LAYER3_ROW)
	for tick: int in 300:
		sim.step(Vector2i.ZERO, true, false, false)
	assert_bool(sim.at_surface()).is_true()


func test_fixture_v4_migrates() -> void:
	var store: SaveStore = _store_with("v4.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	assert_int(SaveProfile.best_score(data)).is_equal(311)
	var mine: Dictionary = data["mine"]
	var profile: Profile = Profile.from_dict(mine)
	assert_int(profile.money).is_equal(85)
	assert_int(profile.level(UpgradeTable.CABLE)).is_equal(2)
	assert_int(profile.best_depth).is_equal(31)
	assert_array(profile.hints_seen).contains(["TIP_ORE"])
	assert_array(Array(profile.relics_seen)).is_equal([2])


func test_fixture_v3_migrates() -> void:
	var store: SaveStore = _store_with("v3.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.MIGRATED)
	assert_dict(data["mine"]).is_empty()
	assert_int(SaveProfile.best_score(data)).is_equal(9)
	assert_int(SaveProfile.pickups(data)).is_equal(21)
	var unlocked: Array = data["unlocked"]
	assert_array(unlocked).contains_exactly(["hat"])


func test_every_version_has_a_fixture() -> void:
	for version: int in range(1, SaveMigrations.CURRENT_VERSION + 1):
		assert_bool(FileAccess.file_exists(FIXTURES + "v%d.json" % version)).is_true()


func test_round_trip() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = SaveMigrations.defaults()
	SaveProfile.record_run(data, 12, 12)
	assert_int(store.save_data(data)).is_equal(OK)
	var loaded: Dictionary = SaveStore.new(_path).load_data()
	assert_int(SaveProfile.best_score(loaded)).is_equal(12)
	assert_bool(FileAccess.file_exists(store.temp_path())).is_false()


func test_save_writes_current_version_even_if_data_says_otherwise() -> void:
	var store: SaveStore = SaveStore.new(_path)
	store.save_data({"version": 1, "profile": {"best_score": 3}})
	assert_int(SaveMigrations.version_of(_read_json(_path))).is_equal(
		SaveMigrations.CURRENT_VERSION
	)


func test_second_save_keeps_previous_as_backup() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = SaveMigrations.defaults()
	SaveProfile.record_run(data, 1, 1)
	store.save_data(data)
	assert_bool(FileAccess.file_exists(store.backup_path())).is_false()
	SaveProfile.record_run(data, 2, 2)
	store.save_data(data)
	assert_int(SaveProfile.best_score(_read_json(store.backup_path()))).is_equal(1)
	assert_int(SaveProfile.best_score(store.load_data())).is_equal(2)


func test_corrupt_main_recovers_from_backup() -> void:
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = SaveMigrations.defaults()
	SaveProfile.record_run(data, 7, 7)
	store.save_data(data)
	SaveProfile.record_run(data, 8, 8)
	store.save_data(data)
	DirAccess.copy_absolute(FIXTURES + "corrupt.json", _path)
	var loaded: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RECOVERED_FROM_BACKUP)
	assert_int(SaveProfile.best_score(loaded)).is_equal(7)
	assert_bool(FileAccess.file_exists(store.corrupt_path())).is_true()
	assert_bool(FileAccess.file_exists(_path)).is_false()


func test_corrupt_main_without_backup_resets() -> void:
	var store: SaveStore = _store_with("corrupt.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_CORRUPT)
	assert_int(SaveProfile.best_score(data)).is_equal(0)
	assert_bool(FileAccess.file_exists(store.corrupt_path())).is_true()


func test_non_object_json_counts_as_corrupt() -> void:
	var store: SaveStore = _store_with("not_object.json")
	store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_CORRUPT)


func test_empty_file_counts_as_corrupt() -> void:
	FileAccess.open(_path, FileAccess.WRITE).close()
	var store: SaveStore = SaveStore.new(_path)
	store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_CORRUPT)


func test_missing_main_uses_backup() -> void:
	DirAccess.copy_absolute(FIXTURES + "v3.json", _path + ".bak")
	var store: SaveStore = SaveStore.new(_path)
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RECOVERED_FROM_BACKUP)
	assert_int(SaveProfile.best_score(data)).is_equal(9)


func test_newer_version_is_set_aside_not_destroyed() -> void:
	var store: SaveStore = _store_with("newer.json")
	var data: Dictionary = store.load_data()
	assert_int(store.last_status).is_equal(SaveStore.Status.RESET_NEWER_VERSION)
	assert_int(SaveProfile.best_score(data)).is_equal(0)
	assert_int(SaveMigrations.version_of(_read_json(store.newer_path()))).is_equal(99)


func test_save_creates_missing_directory() -> void:
	var nested: SaveStore = SaveStore.new(_dir.path_join("deep/er/save.json"))
	assert_int(nested.save_data(SaveMigrations.defaults())).is_equal(OK)
	assert_bool(FileAccess.file_exists(nested.path)).is_true()
	nested.delete_all()


func test_delete_all_removes_every_file() -> void:
	var store: SaveStore = SaveStore.new(_path)
	store.save_data(SaveMigrations.defaults())
	store.save_data(SaveMigrations.defaults())
	store.delete_all()
	assert_bool(FileAccess.file_exists(_path)).is_false()
	assert_bool(FileAccess.file_exists(store.backup_path())).is_false()
