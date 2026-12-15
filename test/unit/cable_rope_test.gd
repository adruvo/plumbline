extends GdUnitTestSuite
## The taut rope: wrapping around corners, unwrapping, pitons, cuts and digging.


## A world of solid stone with the listed cells opened.
func _world(open: Array[Vector2i]) -> MineWorld:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.STONE)
	for cell: Vector2i in open:
		world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	return world


func _walk(rope: CableRope, cells: Array[Vector2i]) -> void:
	for cell: Vector2i in cells:
		rope.move_end(cell)


func _path(from: Vector2i, steps: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var at: Vector2i = from
	for letter: String in steps:
		match letter:
			"D":
				at += Vector2i.DOWN
			"U":
				at += Vector2i.UP
			"L":
				at += Vector2i.LEFT
			"R":
				at += Vector2i.RIGHT
		cells.append(at)
	return cells


## Opens every cell of the path and walks it.
func _dig_walk(world: MineWorld, rope: CableRope, from: Vector2i, steps: String) -> Vector2i:
	var cells: Array[Vector2i] = _path(from, steps)
	for cell: Vector2i in cells:
		world.set_tile(cell.x, cell.y, Tiles.EMPTY)
		rope.relax()
		rope.move_end(cell)
	return cells[cells.size() - 1]


## True when no rope segment passes through the inside of a solid tile.
func _rope_is_free(world: MineWorld, rope: CableRope) -> bool:
	for y: int in 24:
		for x: int in 24:
			if world.is_solid(x, y) and rope.crosses_cell(Vector2i(x, y)):
				return false
	return true


func test_straight_shaft_has_no_corners() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	_dig_walk(world, rope, Vector2i(5, -1), "DDDDDD")
	assert_int(rope.total_corners()).is_equal(0)
	assert_float(rope.length()).is_equal_approx(6.0, 0.001)


func test_one_turn_wraps_one_corner() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	_dig_walk(world, rope, Vector2i(5, -1), "DDDDRRR")
	assert_int(rope.total_corners()).is_equal(1)
	assert_int(rope.corner_count()).is_equal(1)
	assert_bool(_rope_is_free(world, rope)).is_true()
	# Shorter than the walked path (7) because the rope cuts the corner.
	assert_float(rope.length()).is_less(7.0)
	assert_float(rope.length()).is_greater(6.0)


func test_walking_back_unwraps_everything() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	_dig_walk(world, rope, Vector2i(5, -1), "DDDRRRDDDLLLL")
	assert_int(rope.total_corners()).is_greater(2)
	_walk(rope, _path(Vector2i(4, 5), "RRRRUUULLLUUU"))
	assert_int(rope.total_corners()).is_equal(0)
	assert_float(rope.length()).is_equal_approx(0.0, 0.001)


func test_zig_zag_costs_more_corners_than_straight() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(10, -1))
	_dig_walk(world, rope, Vector2i(10, -1), "DDRRDDLLDDRRDD")
	assert_int(rope.total_corners()).is_greater_equal(4)
	assert_bool(_rope_is_free(world, rope)).is_true()


func test_loop_around_a_pillar_stays_wrapped() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	# Down, then a full circle around the tile (6, 4), back to the start of the circle.
	_dig_walk(world, rope, Vector2i(5, -1), "DDDD" + "DRRUULLD")
	assert_int(rope.total_corners()).is_equal(4)
	assert_float(rope.length()).is_greater(7.0)
	assert_bool(_rope_is_free(world, rope)).is_true()
	# Walking the circle backwards unwinds it.
	_walk(rope, _path(Vector2i(5, 3), "URRDDLLU"))
	assert_int(rope.total_corners()).is_equal(0)


func test_open_cave_lets_the_rope_run_diagonally() -> void:
	var open: Array[Vector2i] = []
	for y: int in 6:
		for x: int in range(3, 10):
			open.append(Vector2i(x, y))
	var world: MineWorld = _world(open)
	var rope: CableRope = CableRope.new(world, Vector2i(3, -1))
	_walk(rope, _path(Vector2i(3, -1), "DDDDDRRRRR"))
	assert_int(rope.total_corners()).is_equal(0)
	assert_float(rope.length()).is_equal_approx(sqrt(50.0), 0.001)


func test_digging_out_the_corner_releases_the_pivot() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	_dig_walk(world, rope, Vector2i(5, -1), "DDDDRR")
	assert_int(rope.total_corners()).is_equal(1)
	# The rope bends around tile (6, 2); removing it and its neighbor frees the line.
	world.set_tile(6, 2, Tiles.EMPTY)
	world.set_tile(6, 1, Tiles.EMPTY)
	world.set_tile(6, 0, Tiles.EMPTY)
	world.set_tile(7, 2, Tiles.EMPTY)
	world.set_tile(7, 1, Tiles.EMPTY)
	rope.relax()
	assert_bool(_rope_is_free(world, rope)).is_true()
	assert_float(rope.length()).is_less(6.0)


func test_relax_keeps_the_rope_out_of_other_tiles() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	_dig_walk(world, rope, Vector2i(5, -1), "DDDDDDRRRUUU")
	var corners: int = rope.total_corners()
	assert_int(corners).is_equal(2)
	world.set_tile(6, 5, Tiles.EMPTY)
	rope.relax()
	assert_bool(_rope_is_free(world, rope)).is_true()
	assert_int(rope.total_corners()).is_greater_equal(1)


func test_piton_resets_the_corner_count() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	var at: Vector2i = _dig_walk(world, rope, Vector2i(5, -1), "DDRRDDLL")
	assert_int(rope.corner_count()).is_greater_equal(3)
	assert_bool(rope.place_piton()).is_true()
	assert_bool(rope.place_piton()).is_false()
	assert_int(rope.corner_count()).is_equal(0)
	assert_int(rope.piton_count()).is_equal(1)
	var total: int = rope.total_corners()
	at = _dig_walk(world, rope, at, "DDRR")
	assert_int(rope.corner_count()).is_equal(1)
	assert_int(rope.total_corners()).is_equal(total + 1)
	assert_bool(rope.take_piton_at_end()).is_false()
	_walk(rope, _path(at, "LLUU"))
	assert_bool(rope.take_piton_at_end()).is_true()
	assert_int(rope.piton_count()).is_equal(0)
	assert_int(rope.corner_count()).is_equal(total)


func test_crosses_cell_ignores_touching_edges() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	_dig_walk(world, rope, Vector2i(5, -1), "DDDDRRR")
	assert_bool(rope.crosses_cell(Vector2i(5, 1))).is_true()
	assert_bool(rope.crosses_cell(Vector2i(7, 3))).is_true()
	assert_bool(rope.crosses_cell(Vector2i(6, 2))).is_false()
	assert_bool(rope.crosses_cell(Vector2i(4, 1))).is_false()
	assert_bool(rope.crosses_cell(Vector2i(9, 9))).is_false()


## A taut rope hugs the rock. It has to count for the open side, left wall or right wall.
func test_a_rope_along_either_wall_runs_through_the_shaft() -> void:
	for side: String in ["L", "R"]:
		var world: MineWorld = _world([])
		var rope: CableRope = CableRope.new(world, Vector2i(8, -1))
		var back: String = "R" if side == "L" else "L"
		_dig_walk(world, rope, Vector2i(8, -1), "DDD" + side + "DDDDDD" + back + back)
		var column: int = 7 if side == "L" else 9
		var cells: Array[Vector2i] = rope.cells()
		for y: int in range(3, 8):
			assert_array(cells).override_failure_message("%s wall, row %d" % [side, y]).contains(
				[Vector2i(column, y)]
			)


func test_length_if_moved_does_not_change_the_rope() -> void:
	var world: MineWorld = _world([Vector2i(5, 0), Vector2i(5, 1), Vector2i(6, 1)])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	_walk(rope, _path(Vector2i(5, -1), "DD"))
	var longer: float = rope.length_if_moved(Vector2i(6, 1))
	assert_float(rope.length()).is_equal_approx(2.0, 0.001)
	assert_float(longer).is_greater(2.0)
	assert_object(rope.end).is_equal(CableRope.center(Vector2i(5, 1)))


func test_array_round_trip() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	var at: Vector2i = _dig_walk(world, rope, Vector2i(5, -1), "DDRRDD")
	rope.place_piton()
	_dig_walk(world, rope, at, "LLD")
	var json: String = JSON.stringify(rope.to_array())
	var parsed: Array = JSON.parse_string(json)
	var copy: CableRope = CableRope.new(world, Vector2i(0, 0))
	assert_bool(copy.from_array(parsed)).is_true()
	assert_float(copy.length()).is_equal_approx(rope.length(), 0.0001)
	assert_int(copy.total_corners()).is_equal(rope.total_corners())
	assert_int(copy.piton_count()).is_equal(1)
	assert_array(Array(copy.polyline())).is_equal(Array(rope.polyline()))
	assert_bool(copy.from_array([])).is_false()
	assert_bool(copy.from_array(["x", "y"])).is_false()
	assert_bool(copy.from_array([[1, 2], [3, 4]])).is_false()


func test_random_walks_never_put_the_rope_inside_rock() -> void:
	for seed_value: int in 16:
		var rng: SimRng = SimRng.new(seed_value)
		var world: MineWorld = _world([])
		# Scatter open pockets so the walk meets caves, pillars and tunnels.
		for pocket: int in 90:
			world.set_tile(rng.range_int(1, 20), rng.range_int(0, 20), Tiles.EMPTY)
		var at: Vector2i = Vector2i(10, -1)
		var rope: CableRope = CableRope.new(world, at)
		var walked: int = 0
		for step: int in 160:
			var dir: Vector2i = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP][
				rng.weighted_index(PackedFloat32Array([3.0, 2.0, 2.0, 1.0]))
			]
			var next: Vector2i = at + dir
			if next.x < 1 or next.x > 20 or next.y < 0 or next.y > 20:
				continue
			if world.is_solid(next.x, next.y):
				world.set_tile(next.x, next.y, Tiles.EMPTY)
				rope.relax()
			rope.move_end(next)
			at = next
			walked += 1
			(
				assert_bool(_rope_is_free(world, rope))
				. override_failure_message("rope inside rock: seed %d step %d" % [seed_value, step])
				. is_true()
			)
			assert_float(rope.length()).is_less_equal(float(walked) + 0.001)
		# The straight distance is the least any rope can be.
		var direct: float = Vector2(at - Vector2i(10, -1)).length()
		assert_float(rope.length()).is_greater_equal(direct - 0.001)


## cells() keeps its last answer. It must never outlive the rope or the rock it was made for.
func test_the_cells_of_the_rope_are_always_the_current_ones() -> void:
	var world: MineWorld = _world([])
	var rope: CableRope = CableRope.new(world, Vector2i(5, -1))
	var at: Vector2i = Vector2i(5, -1)
	for steps: String in ["DDD", "RRR", "DD", "LLLL", "DD", "R"]:
		at = _dig_walk(world, rope, at, steps)
		assert_array(rope.cells()).is_equal(rope.duplicate_rope().cells())
		world.set_tile(at.x - 1, at.y - 1, Tiles.EMPTY)
		rope.relax()
		assert_array(rope.cells()).is_equal(rope.duplicate_rope().cells())
