extends GdUnitTestSuite
## A cut cable falls, stays out of the rock and comes to rest.

const CELL: float = LooseCable.CELL
const X: int = MineWorld.SHAFT_X


func _world() -> MineWorld:
	var world: MineWorld = MineSim.new(5, {}).world
	for y: int in range(0, 9):
		for x: int in range(X - 3, X + 4):
			world.set_tile(x, y, Tiles.EMPTY)
	for x: int in range(X - 3, X + 4):
		world.set_tile(x, 9, Tiles.STONE)
	return world


## A line that runs level under the roof, from a wall to the right.
func _level(world: MineWorld) -> LooseCable:
	var from: Vector2 = Vector2(float(X - 2) + 0.5, 1.5) * CELL
	return LooseCable.new(PackedVector2Array([from, from + Vector2(5.0 * CELL, 0.0)]), world)


func _settle(cable: LooseCable, root: Vector2) -> int:
	for tick: int in 1200:
		cable.advance(LooseCable.STEP, root)
		if cable.is_calm():
			return tick
	return -1


func test_it_falls_hangs_from_its_end_and_rests() -> void:
	var cable: LooseCable = _level(_world())
	var root: Vector2 = cable.links[0]
	var long: float = 5.0 * CELL
	cable.lash(300.0)
	assert_int(_settle(cable, root)).is_greater(20)
	var tip: Vector2 = cable.links[cable.links.size() - 1]
	assert_float(tip.y).is_greater(root.y + long * 0.7)
	assert_float(absf(tip.x - root.x)).is_less(CELL)
	assert_vector(cable.links[0]).is_equal(root)


func test_it_never_ends_up_in_the_rock() -> void:
	var world: MineWorld = _world()
	world.set_tile(X, 4, Tiles.STONE)
	var from: Vector2 = Vector2(float(X) - 1.5, 2.5) * CELL
	var line: PackedVector2Array = PackedVector2Array([from, from + Vector2(12.0 * CELL, 0.0)])
	line[1].x = float(X + 4) * CELL - 2.0
	var cable: LooseCable = LooseCable.new(line, world)
	cable.lash(330.0)
	_settle(cable, from)
	for link: Vector2 in cable.links:
		assert_bool(world.is_solid(floori(link.x / CELL), floori(link.y / CELL))).is_false()


func test_it_wakes_when_its_rock_is_dug_away_and_when_it_is_pulled() -> void:
	var world: MineWorld = _world()
	for x: int in range(X - 3, X + 4):
		world.set_tile(x, 4, Tiles.STONE)
	var cable: LooseCable = _level(world)
	var root: Vector2 = cable.links[0]
	assert_int(_settle(cable, root)).is_greater(0)
	# Rock far away from it is none of its business.
	world.set_tile(X, 9, Tiles.EMPTY)
	cable.advance(LooseCable.STEP, root)
	assert_bool(cable.is_calm()).is_true()
	for x: int in range(X - 3, X + 4):
		world.set_tile(x, 4, Tiles.EMPTY)
	cable.advance(LooseCable.STEP, root)
	assert_bool(cable.is_calm()).is_false()
	_settle(cable, root)
	var place: Vector2 = root + Vector2(2.0 * CELL, CELL)
	cable.pull_to(place)
	for tick: int in 200:
		cable.advance(LooseCable.STEP, root)
	assert_float(cable.links[cable.links.size() - 1].distance_to(place)).is_less(4.0)


func test_he_takes_it_in_link_by_link() -> void:
	var cable: LooseCable = _level(_world())
	var before: int = cable.links.size()
	cable.take_in(7)
	assert_int(cable.links.size()).is_equal(before - 1)
	for time: int in 100:
		cable.take_in(7)
	assert_int(cable.links.size()).is_equal(7)
	assert_int(cable.line().size()).is_equal(7)
