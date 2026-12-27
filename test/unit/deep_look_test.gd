extends GdUnitTestSuite
## The colors of the deep layers and of the seven chambers: rock, hollow and edge must be told apart
## by hue and, for eyes that see no hue, by light.


func _apart(one: Color, other: Color) -> float:
	var gap: float = absf(one.h - other.h)
	return minf(gap, 1.0 - gap)


## How far two colors lie apart once both are equally light.
func _differ(one: Color, other: Color) -> float:
	var first: Vector3 = Vector3(one.r, one.g, one.b).normalized()
	return first.distance_to(Vector3(other.r, other.g, other.b).normalized())


func test_the_hollow_is_darker_than_the_rock_and_of_another_hue() -> void:
	for nature: int in NatureTable.COUNT:
		for layer: int in DeepLook.LAYERS:
			var rock: Color = DeepLook.rock_of(nature)[layer]
			var wall: Color = DeepLook.wall_of(nature)[layer]
			var rim: Color = DeepLook.RIM[layer]
			assert_float(DeepLook.light_of(rock) - DeepLook.light_of(wall)).is_greater(0.3)
			assert_float(DeepLook.light_of(rim)).is_greater(DeepLook.light_of(rock))
			assert_float(_differ(rock, wall)).is_greater(0.15)


func test_every_nature_tints_the_deep_in_its_own_way() -> void:
	# In one of the layers two of them may meet, in all three together never.
	for nature: int in NatureTable.COUNT:
		for other: int in nature:
			var most: float = 0.0
			for layer: int in DeepLook.LAYERS:
				var one: Color = DeepLook.wall_of(nature)[layer]
				most = maxf(most, _differ(one, DeepLook.wall_of(other)[layer]))
			assert_float(most).is_greater(0.05)


func test_every_deep_layer_has_a_hue_of_its_own() -> void:
	for layer: int in 3:
		for other: int in layer:
			assert_float(_apart(DeepLook.WALL[layer], DeepLook.WALL[other])).is_greater(0.06)


func test_the_colors_are_the_columns_the_shader_weighs() -> void:
	var made: Basis = DeepLook.columns([Color(1, 0, 0), Color(0, 1, 0), Color(0, 0, 0.5)])
	assert_vector(made * Vector3(0, 0, 1)).is_equal(Vector3(0, 0, 0.5))
	assert_vector(made * Vector3(1, 0, 0)).is_equal(Vector3(1, 0, 0))


func test_every_chamber_is_made_of_something_else() -> void:
	assert_int(ChamberLook.SKINS.size()).is_equal(HeartTable.COUNT)
	assert_int(ChamberLook.PULSES.size()).is_equal(HeartTable.COUNT)
	for heart: int in HeartTable.COUNT:
		var walls: PackedColorArray = ChamberLook.ramp(ChamberLook.WALLS[heart])
		assert_int(walls.size()).is_equal(5)
		assert_int(ChamberLook.VESSELS[heart].size()).is_equal(5)
		assert_float(_apart(ChamberLook.SKINS[heart], walls[3])).is_greater(0.04)
		for step: int in range(1, 5):
			assert_float(DeepLook.light_of(walls[step])).is_greater(
				DeepLook.light_of(walls[step - 1])
			)
		for other: int in heart:
			assert_float(_apart(ChamberLook.SKINS[heart], ChamberLook.SKINS[other])).is_greater(
				0.02
			)


func test_the_vessels_of_a_chamber_are_some_of_those_there_are() -> void:
	for nature: int in NatureTable.COUNT:
		var tied: Array[PackedVector2Array] = HeartRoomArt.vessels_of(nature)
		assert_int(tied.size()).is_greater_equal(4)
		assert_int(tied.size()).is_equal(ChamberLook.TIED[nature].size())


func test_every_chamber_has_a_picture_of_its_own() -> void:
	var seen: Dictionary[int, bool] = {}
	for nature: int in NatureTable.COUNT:
		var bare: PixelCanvas = PixelCanvas.new(HeartRoomArt.SIZE.x, HeartRoomArt.SIZE.y)
		HeartLandmarkArt.paint(bare, nature)
		seen[hash(bare.image.get_data())] = true
	assert_int(seen.size()).is_equal(NatureTable.COUNT)
