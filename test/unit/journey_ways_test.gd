extends GdUnitTestSuite
## Every mine can be finished: a few of each kind here, thousands with tools\balance.cmd ways.

const MANY: int = 6


func _none_is_shut(what: String, make: Callable, ask: Callable = WayCheck.shut) -> void:
	for at: int in MANY:
		var sim: MineSim = make.call(at)
		var wrong: PackedStringArray = ask.call(sim)
		(
			assert_array(Array(wrong))
			. override_failure_message("%s number %d: %s" % [what, at, ", ".join(wrong)])
			. is_empty()
		)


func test_every_mine_of_a_career_can_be_finished(timeout: int = 120000) -> void:
	assert_int(timeout).is_greater(0)
	for nature: int in NatureTable.COUNT:
		_none_is_shut(
			NatureTable.IDS[nature],
			func(at: int) -> MineSim:
				var hearts: int = at if nature == NatureTable.PLAIN else 1 + at
				return WayCheck.career(900 + at, nature, hearts, (at * 3) % 8)
		)


func test_the_rounds_and_the_weekly_and_daily_dig_can_be_finished(timeout: int = 60000) -> void:
	assert_int(timeout).is_greater(0)
	_none_is_shut("endless", func(at: int) -> MineSim: return WayCheck.endless(900 + at, at))
	_none_is_shut(
		"weekly",
		func(at: int) -> MineSim: return WeeklyRules.start(2900 + at),
		WayCheck.shut.bind(true)
	)
	_none_is_shut(
		"daily",
		func(at: int) -> MineSim:
			return WeeklyRules.start_daily({"year": 2027, "month": 1 + at, "day": 3 * at + 1}),
		WayCheck.shut_daily
	)


## The gap of a plate lay under the wall of a room: nobody came past it (0.31 and before).
func test_the_gap_of_a_plate_is_never_walled_up() -> void:
	assert_array(Array(WayCheck.shut(WeeklyRules.start(9095), true))).is_empty()
	for world_seed: int in [20066, 160162]:
		assert_array(Array(WayCheck.shut(WayCheck.endless(world_seed, 2)))).is_empty()
	assert_array(Array(WayCheck.shut(WayCheck.career(80003, NatureTable.PLAIN, 3, 1)))).is_empty()


## A room that is shut on all other sides leads nowhere, see PlateGap.
func test_a_gap_into_a_closed_room_does_not_count() -> void:
	var world: MineWorld = MineWorld.generate(5)
	world.rooms.clear()
	world.tiles.fill(Tiles.SHALE)
	assert_bool(PlateGap.leads_on(world, 5, 4, 80)).is_true()
	world.rooms.append(Vector4i(RoomTable.FURNACE, 4, 81, 0))
	var size: Vector2i = RoomTable.size(RoomTable.FURNACE)
	for x: int in size.x:
		for y: int in size.y:
			if x == 0 or x == size.x - 1 or y == size.y - 1:
				world.set_tile(4 + x, 81 + y, Tiles.BEDROCK)
	world.set_tile(4, 80, Tiles.BEDROCK)
	assert_bool(PlateGap.leads_on(world, 5, mini(4, size.x - 2), 80)).is_false()


## Wound round a pillar, and the cable still brings home whoever pulls: it takes the way back.
func test_who_pulls_comes_home_from_behind_a_pillar() -> void:
	var sim: MineSim = WayCheck.career(900, NatureTable.IRON, 1)
	var middle: Vector2i = sim.anchor + Vector2i(0, 8)
	for x: int in range(-4, 5):
		for y: int in range(-7, 5):
			var pillar: bool = absi(x) <= 1 and absi(y) <= 1
			var kind: int = Tiles.BEDROCK if pillar else Tiles.EMPTY
			sim.world.set_tile(middle.x + x, middle.y + y, kind)
	var turns: Array[Vector2i] = [
		Vector2i(0, -3), Vector2i(3, -3), Vector2i(3, 3), Vector2i(-3, 3), Vector2i(-3, -3)
	]
	turns.append_array(turns.slice(1))
	for turn: Vector2i in turns:
		for tick: int in 900:
			var off: Vector2i = middle + turn - sim.cell
			if off == Vector2i.ZERO and sim.move_left == 0:
				break
			var step: Vector2i = (
				Vector2i(signi(off.x), 0) if off.x != 0 else Vector2i(0, signi(off.y))
			)
			sim.step(step, false, false, false)
		assert_that(sim.cell).is_equal(middle + turn)
	assert_float(sim.cable_used()).is_greater(25.0)
	for tick: int in 60 * 30:
		if sim.at_base():
			break
		sim.step(Vector2i.ZERO, true, false, false)
	assert_bool(sim.at_base()).is_true()


func test_a_wall_across_the_mine_is_found() -> void:
	var sim: MineSim = WayCheck.career(900, NatureTable.HOLLOW, 1)
	for x: int in MineWorld.WIDTH:
		sim.world.set_tile(x, MineWorld.DEEP_STATION.y + 5, Tiles.BEDROCK)
	assert_str(", ".join(WayCheck.shut(sim))).contains("is shut")


func test_a_cable_that_ends_too_early_is_found() -> void:
	var sim: MineSim = WeeklyRules.start(2900)
	sim.gear.cable_length = 30.0
	assert_str(", ".join(WayCheck.shut(sim, true))).contains("of cable away")


func test_a_week_has_as_much_cable_as_its_way_needs() -> void:
	# The last two had the way of a longer cable than theirs.
	for week: int in [0, 1, 2, 3, 4, 5, 3705, 3789]:
		var sim: MineSim = WeeklyRules.start(week)
		assert_float(MineCable.limit(sim)).is_greater(65.0)
		assert_float(MineCable.limit(sim)).is_greater_equal(CableWay.longest(sim) * 1.15)
		assert_array(Array(WayCheck.shut(sim, true))).is_empty()
