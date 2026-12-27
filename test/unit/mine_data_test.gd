extends GdUnitTestSuite
## Data tables: Tiles, UpgradeTable, RelicTable, and the Loadout built from them.


func test_tiles_tables_cover_every_kind() -> void:
	assert_int(Tiles.HP.size()).is_equal(Tiles.COUNT)
	assert_int(Tiles.ARMOR.size()).is_equal(Tiles.COUNT)
	assert_int(Tiles.ORE_VALUE.size()).is_equal(Tiles.ORE_COUNT)
	assert_int(Tiles.ORE_NAME_KEYS.size()).is_equal(Tiles.ORE_COUNT)
	assert_bool(Tiles.is_solid(Tiles.EMPTY)).is_false()
	assert_bool(Tiles.is_solid(Tiles.DIRT)).is_true()


func test_tiles_ore_and_falling_rules() -> void:
	assert_int(Tiles.ore_index(Tiles.COPPER)).is_equal(0)
	assert_int(Tiles.ore_index(Tiles.STARGLASS)).is_equal(4)
	assert_int(Tiles.ore_index(Tiles.DIRT)).is_equal(-1)
	assert_bool(Tiles.falls(Tiles.BOULDER)).is_true()
	assert_bool(Tiles.falls(Tiles.GRAVEL)).is_true()
	assert_bool(Tiles.falls(Tiles.STONE)).is_false()
	for ore: int in range(1, Tiles.ORE_COUNT):
		assert_int(Tiles.ORE_VALUE[ore]).is_greater(Tiles.ORE_VALUE[ore - 1])


func test_tiles_armor_gates_the_drill() -> void:
	assert_int(Tiles.hit_damage(Tiles.DIRT, 1)).is_equal(1)
	assert_int(Tiles.hit_damage(Tiles.HARDROCK, 1)).is_equal(0)
	assert_int(Tiles.hit_damage(Tiles.HARDROCK, 2)).is_equal(1)
	assert_int(Tiles.hit_damage(Tiles.SEAL, 2)).is_equal(0)
	assert_int(Tiles.hit_damage(Tiles.SEAL, 3)).is_equal(1)
	assert_int(Tiles.hit_damage(Tiles.BEDROCK, 99)).is_equal(0)
	assert_int(Tiles.hp(-1)).is_equal(0)
	assert_int(Tiles.armor(999)).is_equal(99)


func test_upgrade_table_is_consistent() -> void:
	assert_int(UpgradeTable.IDS.size()).is_equal(10)
	for id: StringName in UpgradeTable.IDS:
		assert_bool(UpgradeTable.VALUES.has(id)).is_true()
		assert_bool(UpgradeTable.COSTS.has(id)).is_true()
		assert_bool(UpgradeTable.DAILY_LEVELS.has(id)).is_true()
		var top: int = UpgradeTable.max_level(id)
		assert_int(top).is_greater_equal(2)
		assert_int(UpgradeTable.cost(id, top)).is_equal(-1)
		assert_int(UpgradeTable.DAILY_LEVELS[id]).is_less_equal(top)
		for level: int in top:
			assert_int(UpgradeTable.cost(id, level)).is_greater(0)
			if level > 0:
				assert_int(UpgradeTable.cost(id, level)).is_greater(
					UpgradeTable.cost(id, level - 1)
				)
	assert_int(UpgradeTable.cost(&"nope", 0)).is_equal(-1)
	assert_float(UpgradeTable.value(&"nope", 0)).is_equal(0.0)
	assert_int(UpgradeTable.max_level(&"nope")).is_equal(0)
	assert_float(UpgradeTable.value(UpgradeTable.CABLE, 99)).is_equal(90.0)
	assert_str(UpgradeTable.name_key(UpgradeTable.CABLE)).is_equal("UPGRADE_CABLE")
	assert_str(UpgradeTable.text_key(UpgradeTable.CABLE)).is_equal("UPGRADE_CABLE_TEXT")


func test_longest_cable_reaches_layer_three() -> void:
	var longest: float = UpgradeTable.value(UpgradeTable.CABLE, 99)
	assert_float(longest).is_greater(float(MineWorld.LAYER3_ROW + 2))


func test_relic_table_keys() -> void:
	assert_int(RelicTable.LIST.size()).is_equal(RelicTable.COUNT)
	assert_str(RelicTable.name_key(RelicTable.LUNG)).is_equal("RELIC_LUNG")
	assert_str(RelicTable.text_key(RelicTable.CANARY)).is_equal("RELIC_CANARY_TEXT")


func test_loadout_defaults_and_levels() -> void:
	var base: Loadout = Loadout.from_levels({}, PackedInt32Array())
	assert_float(base.cable_length).is_equal(20.0)
	assert_int(base.drill_power).is_equal(1)
	assert_int(base.air_ticks).is_equal(3000)
	assert_int(base.pitons).is_equal(0)
	var better: Loadout = Loadout.from_levels(
		{"cable": 2, "drill": 1.0, "pitons": 99, "bag": "x"}, PackedInt32Array()
	)
	assert_float(better.cable_length).is_equal(42.0)
	assert_int(better.drill_power).is_equal(2)
	assert_int(better.pitons).is_equal(3)
	assert_int(better.bag_size).is_equal(6)


func test_loadout_relics_change_the_rules() -> void:
	var all: PackedInt32Array = PackedInt32Array([0, 1, 2, 3, 4])
	var base: Loadout = Loadout.from_levels({}, PackedInt32Array())
	var gear: Loadout = Loadout.from_levels({}, all)
	assert_float(gear.value_multiplier).is_equal_approx(1.2, 0.001)
	assert_float(gear.corner_friction).is_less(base.corner_friction)
	assert_int(gear.air_ticks).is_greater(base.air_ticks)
	assert_int(gear.drill_power).is_equal(base.drill_power + 2)
	assert_float(gear.air_drain).is_greater(1.0)
	assert_bool(gear.gas_proof).is_true()
	assert_bool(base.gas_proof).is_false()


func test_loadout_corners_slow_the_reel() -> void:
	var gear: Loadout = Loadout.from_levels({}, PackedInt32Array())
	assert_int(gear.reel_ticks(0)).is_less(gear.reel_ticks(4))
	assert_int(gear.reel_ticks(4)).is_less(gear.reel_ticks(12))
	# A better winch is not only faster, a bend costs it less.
	var better: Loadout = Loadout.from_levels({"winch": 4}, PackedInt32Array())
	assert_float(better.corner_friction).is_less(gear.corner_friction)
	# With no corners the winch is faster than walking.
	assert_int(gear.reel_ticks(0)).is_less(gear.walk_ticks)


func test_nothing_is_written_to_the_shared_steam_test_app() -> void:
	assert_bool(GameConfig.may_write_to_platform("steam", GameConfig.STEAM_TEST_APP_ID)).is_false()
	assert_bool(GameConfig.may_write_to_platform("steam", 1234560)).is_true()
	assert_bool(GameConfig.may_write_to_platform("null", GameConfig.STEAM_TEST_APP_ID)).is_true()
	assert_bool(GameConfig.may_write_to_platform("steam")).is_equal(
		GameConfig.STEAM_APP_ID != GameConfig.STEAM_TEST_APP_ID
	)
