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
	assert_int(MineWorld.layer_of(MineWorld.LAYER4_ROW)).is_equal(4)
	assert_int(MineWorld.layer_of(MineWorld.LAYER5_ROW)).is_equal(5)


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
		assert_int(world.count_of(Tiles.COPPER)).is_between(55, 260)
		assert_int(world.count_of(Tiles.GOLD)).is_between(30, 160)
		assert_int(world.count_of(Tiles.STARGLASS)).is_between(8, 60)
		assert_int(world.count_of(Tiles.RELIC)).is_between(6, 17)
		assert_int(world.count_of(Tiles.BOULDER)).is_between(14, 90)
		assert_int(world.count_of(Tiles.GAS)).is_between(2, 10)
		assert_int(world.count_of(Tiles.OPAL)).is_between(25, 90)
		assert_int(world.count_of(Tiles.SUNSTONE)).is_between(6, 40)
		assert_int(world.count_of(Tiles.MAGMA)).is_between(4, 18)
		assert_int(world.count_of(Tiles.VENT)).is_between(4, 18)
		for y: int in MineWorld.LAYER2_ROW:
			for x: int in MineWorld.WIDTH:
				var kind: int = world.tile(x, y)
				var deep_only: PackedInt32Array = [Tiles.GAS, Tiles.GRAVEL, Tiles.OPAL, Tiles.MAGMA]
				assert_bool(deep_only.has(kind)).is_false()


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


func test_every_layer_gets_its_rooms_and_they_do_not_overlap() -> void:
	var kinds: Dictionary[int, bool] = {}
	for world_seed: int in 25:
		var world: MineWorld = MineWorld.generate(world_seed)
		assert_int(world.rooms.size()).is_between(17, 22)
		for at: int in world.rooms.size():
			var room: Vector4i = world.rooms[at]
			kinds[room.x] = true
			var layer: int = MineWorld.layer_of(room.z)
			var known: bool = RoomTable.BY_LAYER[layer - 1].has(room.x)
			# The two guests of DeepGenerator.
			known = known or (layer == 3 and room.x == RoomTable.BELLOWS)
			known = known or (layer == 4 and room.x == RoomTable.COMPASS)
			assert_bool(known).is_true()
			var area: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
			for other: int in at:
				var next: Vector4i = world.rooms[other]
				var beside: Rect2i = Rect2i(Vector2i(next.y, next.z), RoomTable.size(next.x))
				assert_bool(area.intersects(beside)).is_false()
	# The newer rooms come with the charts, see chart_test.gd.
	assert_int(kinds.size()).is_equal(RoomTable.SHAFT)


func test_rooms_are_stamped_as_drawn() -> void:
	var world: MineWorld = MineGenerator.new(5, [RoomTable.SHRINE, RoomTable.FLOODED]).build()
	var shrines: int = 0
	var flooded: int = 0
	for room: Vector4i in world.rooms:
		if room.x == RoomTable.SHRINE:
			shrines += 1
			assert_int(world.tile(room.y + 1, room.z + 1)).is_equal(Tiles.RELIC)
			assert_int(world.tile(room.y, room.z)).is_equal(Tiles.BEDROCK)
		elif room.x == RoomTable.FLOODED:
			flooded += 1
			assert_bool(world.water.has(MineWorld.index(room.y + 1, room.z + 1))).is_true()
	assert_int(shrines).is_greater_equal(1)
	assert_int(flooded).is_greater_equal(1)


func test_room_table_is_consistent() -> void:
	assert_int(RoomTable.SHAPES.size()).is_equal(RoomTable.COUNT)
	for room: int in RoomTable.ITEMS:
		assert_bool(room >= 0 and room < RoomTable.COUNT).is_true()
		assert_int(RoomTable.items(room).x).is_greater_equal(0)
	for kind: int in RoomTable.COUNT:
		var size: Vector2i = RoomTable.size(kind)
		for row: Variant in RoomTable.SHAPES[kind]:
			assert_int(str(row).length()).is_equal(size.x)
	for layer: int in RoomTable.BY_LAYER.size():
		assert_int(RoomTable.BY_LAYER[layer].size()).is_greater(RoomTable.PER_LAYER[layer])


## A cable that hangs straight must find a way through every seam with no hot rock beside it.
func test_the_hot_seams_cross_the_kiln_and_have_a_cool_way_through() -> void:
	for world_seed: int in 40:
		var world: MineWorld = MineWorld.generate(world_seed)
		for first_row: int in MineGenerator.SEAM_ROWS:
			var hot: Array[bool] = []
			for x: int in MineWorld.WIDTH:
				var found: bool = false
				for y: int in range(first_row - 1, first_row + 4):
					found = found or Tiles.is_hot(world.tile(x, y))
				hot.append(found)
			var ways: int = 0
			for x: int in range(1, MineWorld.WIDTH - 1):
				ways += 0 if hot[x - 1] or hot[x] or hot[x + 1] else 1
			assert_int(hot.count(true)).is_greater(10)
			(
				assert_int(ways)
				. override_failure_message(
					"seed %d row %d has no cool way" % [world_seed, first_row]
				)
				. is_greater_equal(1)
			)


func test_the_station_stands_on_rock_in_an_open_hall() -> void:
	for world_seed: int in 12:
		var world: MineWorld = MineWorld.generate(world_seed)
		var at: Vector2i = MineWorld.STATION
		for x: int in range(at.x - 2, at.x + 3):
			assert_bool(world.is_solid(x, at.y)).is_false()
			assert_int(world.tile(x, at.y + 1)).is_equal(Tiles.BASALT)
		for x: int in range(1, MineWorld.WIDTH - 1):
			assert_int(world.tile(x, MineWorld.GATE_ROW)).is_equal(Tiles.GATE)
			assert_int(world.tile(x, MineWorld.LAYER4_ROW)).is_equal(Tiles.EMPTY)
