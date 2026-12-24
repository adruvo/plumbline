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


## Four cells of water in a room are a pool. With one wall gone they are a puddle, not a hill.
func test_water_that_nothing_holds_lies_flat() -> void:
	var world: MineWorld = MineWorld.new()
	for y: int in range(4, 9):
		for x: int in range(3, 13):
			world.set_tile(x, y, Tiles.STONE)
	for x: int in range(5, 11):
		world.set_tile(x, 6, Tiles.EMPTY)
		world.set_tile(x, 5, Tiles.EMPTY)
	var sim: MineSim = MineSim.new(3, {}, world)
	var water: MineWater = auto_free(MineWater.new())
	water.sim = sim
	for x: int in range(5, 11):
		sim.water[MineWorld.index(x, 6)] = 1
	assert_float(water._level(Vector2i(7, 6))).is_equal(MineWater.LEVEL)
	sim.water.erase(MineWorld.index(10, 6))
	water._loose.clear()
	for x: int in range(5, 10):
		assert_float(water._level(Vector2i(x, 6))).is_equal(MineWater.PUDDLE)


## A column of water that is let go comes to rest level: no row of it stands on a lower one that
## still has room.
func test_water_comes_to_rest_level() -> void:
	var world: MineWorld = MineWorld.new()
	for y: int in range(3, 14):
		for x: int in range(3, 17):
			var hollow: bool = x > 3 and x < 16 and y > 3 and y < 13
			world.set_tile(x, y, Tiles.EMPTY if hollow else Tiles.STONE)
	var sim: MineSim = MineSim.new(3, {}, world)
	for y: int in range(4, 13):
		for x: int in range(4, 8):
			sim.water[MineWorld.index(x, y)] = 1
	for step: int in 200:
		sim.ticks += MineFluids.STEP
		MineFluids._flow_water(sim)
	assert_int(sim.water.size()).is_equal(36)
	for row: int in 3:
		for x: int in range(4, 16):
			assert_bool(sim.water.has(MineWorld.index(x, 12 - row))).is_true()


## A shaft full of water with a low passage at its foot: the water runs out through the
## passage, though the first of it lies under a roof.
func test_water_is_pressed_through_a_low_passage() -> void:
	var world: MineWorld = MineWorld.new()
	for y: int in range(3, 14):
		for x: int in range(3, 20):
			var shaft: bool = x == 5 and y > 4 and y < 13
			var passage: bool = x > 4 and x < 19 and y == 12
			world.set_tile(x, y, Tiles.EMPTY if shaft or passage else Tiles.STONE)
	var sim: MineSim = MineSim.new(3, {}, world)
	for y: int in range(5, 13):
		sim.water[MineWorld.index(5, y)] = 1
	for step: int in 100:
		sim.ticks += MineFluids.STEP
		if not MineFluids._is_calm(sim):
			MineFluids._flow_water(sim)
	assert_int(sim.water.size()).is_equal(8)
	assert_bool(sim.water.has(MineWorld.index(5, 11))).is_false()
	assert_bool(MineFluids._is_calm(sim)).is_true()
