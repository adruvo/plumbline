extends GdUnitTestSuite
## The skin of the water meets the cells beside it without a step.


func test_two_surfaces_meet_at_the_same_height() -> void:
	assert_float(MineWater.meet(MineWater.LEVEL, MineWater.LEVEL)).is_equal(MineWater.LEVEL)


func test_the_skin_stands_level_against_rock_and_runs_down_to_open_air() -> void:
	assert_float(MineWater.meet(MineWater.LEVEL, -1.0)).is_equal(MineWater.LEVEL)
	assert_float(MineWater.meet(MineWater.LEVEL, INF)).is_equal(MineWater.LOW)


func test_the_skin_rises_to_water_that_is_full_to_its_roof() -> void:
	assert_float(MineWater.meet(MineWater.LEVEL, 0.0)).is_equal(0.0)
	assert_float(MineWater.meet(0.0, INF)).is_equal(0.0)
