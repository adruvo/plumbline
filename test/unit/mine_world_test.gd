extends GdUnitTestSuite
## MineWorld generation and LightField.


func test_same_seed_gives_the_same_world() -> void:
	var a: MineWorld = MineWorld.generate(77)
	var b: MineWorld = MineWorld.generate(77)
	var c: MineWorld = MineWorld.generate(78)
	assert_bool(a.tiles == b.tiles).is_true()
	assert_bool(a.tiles == c.tiles).is_false()
	assert_int(a.seed_value).is_equal(77)


func test_outside_the_grid() -> void:
	var world: MineWorld = MineWorld.generate(1)
	assert_int(world.tile(5, -1)).is_equal(Tiles.EMPTY)
	assert_int(world.tile(-1, -1)).is_equal(Tiles.BEDROCK)
	assert_int(world.tile(-1, 5)).is_equal(Tiles.BEDROCK)
	assert_int(world.tile(5, MineWorld.HEIGHT)).is_equal(Tiles.BEDROCK)
	world.set_tile(-4, 3, Tiles.GOLD)
	assert_bool(MineWorld.in_grid(-4, 3)).is_false()
	assert_int(MineWorld.layer_of(0)).is_equal(1)
	assert_int(MineWorld.layer_of(MineWorld.LAYER2_ROW)).is_equal(2)
	assert_int(MineWorld.layer_of(MineWorld.LAYER3_ROW)).is_equal(3)


func test_every_world_has_the_start_shaft_and_first_ore() -> void:
	for world_seed: int in 25:
		var world: MineWorld = MineWorld.generate(world_seed)
		assert_bool(world.is_solid(MineWorld.SHAFT_X, 0)).is_false()
		assert_bool(world.is_solid(MineWorld.SHAFT_X, 1)).is_false()
		assert_int(world.tile(MineWorld.SHAFT_X, 5)).is_equal(Tiles.COPPER)
		var near: int = 0
		for y: int in 6:
			for x: int in range(MineWorld.SHAFT_X - 1, MineWorld.SHAFT_X + 2):
				if world.tile(x, y) == Tiles.COPPER:
					near += 1
				assert_bool(Tiles.falls(world.tile(x, y))).is_false()
		assert_int(near).is_greater_equal(4)


func test_every_world_has_borders_seal_and_hall() -> void:
	for world_seed: int in 25:
		var world: MineWorld = MineWorld.generate(world_seed)
		for y: int in MineWorld.HEIGHT:
			assert_int(world.tile(0, y)).is_equal(Tiles.BEDROCK)
			assert_int(world.tile(MineWorld.WIDTH - 1, y)).is_equal(Tiles.BEDROCK)
		for x: int in range(1, MineWorld.WIDTH - 1):
			assert_int(world.tile(x, MineWorld.SEAL_ROW)).is_equal(Tiles.SEAL)
			assert_int(world.tile(x, MineWorld.LAYER3_ROW)).is_equal(Tiles.EMPTY)
			assert_int(world.tile(x, MineWorld.HEIGHT - 1)).is_equal(Tiles.BEDROCK)


func test_ore_and_hazards_sit_in_their_layers() -> void:
	for world_seed: int in 25:
		var world: MineWorld = MineWorld.generate(world_seed)
		assert_int(world.count_of(Tiles.COPPER)).is_between(60, 260)
		assert_int(world.count_of(Tiles.GOLD)).is_between(30, 160)
		assert_int(world.count_of(Tiles.STARGLASS)).is_between(3, 20)
		assert_int(world.count_of(Tiles.RELIC)).is_between(3, 5)
		assert_int(world.count_of(Tiles.BOULDER)).is_between(10, 30)
		assert_int(world.count_of(Tiles.GAS)).is_between(4, 10)
		for y: int in MineWorld.LAYER2_ROW:
			for x: int in MineWorld.WIDTH:
				var kind: int = world.tile(x, y)
				(
					assert_bool(kind == Tiles.GOLD or kind == Tiles.GAS or kind == Tiles.GRAVEL)
					. is_false()
				)


func test_duplicate_world_is_independent() -> void:
	var world: MineWorld = MineWorld.generate(3)
	var copy: MineWorld = world.duplicate_world()
	copy.set_tile(5, 5, Tiles.EMPTY)
	world.set_tile(5, 5, Tiles.STONE)
	assert_int(copy.tile(5, 5)).is_equal(Tiles.EMPTY)
	assert_int(copy.seed_value).is_equal(3)


func test_light_field_stops_at_walls_and_remembers() -> void:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.STONE)
	for x: int in range(5, 12):
		world.set_tile(x, 5, Tiles.EMPTY)
	var light: LightField = LightField.new()
	light.update(world, Vector2i(5, 5), 4.0)
	assert_int(light.light_at(5, 5)).is_equal(255)
	assert_int(light.light_at(7, 5)).is_greater(0)
	assert_int(light.light_at(7, 5)).is_less(light.light_at(6, 5))
	# The tunnel wall is lit, the rock behind it is not.
	assert_int(light.light_at(6, 4)).is_greater(0)
	assert_int(light.light_at(6, 3)).is_equal(0)
	assert_int(light.light_at(11, 5)).is_equal(0)
	assert_int(light.light_at(-3, 5)).is_equal(0)
	assert_bool(light.is_explored(6, 5)).is_true()
	assert_bool(light.is_explored(11, 5)).is_false()
	var seen: int = light.explored_count()
	light.update(world, Vector2i(10, 5), 4.0)
	assert_int(light.light_at(5, 5)).is_equal(0)
	assert_bool(light.is_explored(5, 5)).is_true()
	assert_int(light.explored_count()).is_greater(seen)


func test_bigger_lamp_sees_more() -> void:
	var world: MineWorld = MineWorld.generate(4)
	var small: LightField = LightField.new()
	var big: LightField = LightField.new()
	for y: int in range(0, 9):
		world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
	small.update(world, Vector2i(MineWorld.SHAFT_X, 4), 4.0)
	big.update(world, Vector2i(MineWorld.SHAFT_X, 4), 8.0)
	assert_int(big.explored_count()).is_greater(small.explored_count())
