extends GdUnitTestSuite
## The first five trips: every one brings its thing, shows it, and is counted only then.

const X: int = MineWorld.SHAFT_X
const TEST_SEEDS: int = 40


func _mine(world_seed: int, trip: int, levels: Dictionary = {"cable": 1}) -> MineSim:
	var sim: MineSim = MineSim.new(world_seed, levels, null, CableTable.LINE)
	FirstDives.begin(sim, trip)
	return sim


func _cell_of(sim: MineSim, item: RoomTable.Item) -> Vector2i:
	var key: Variant = sim.items.find_key(item)
	return Vector2i(-1, -1) if key == null else MineWorld.cell_of(Loose.whole(key))


## The miner stands beside the thing, with his cable strung the way he came.
func _beside(trip: int, item: RoomTable.Item) -> MineSim:
	var sim: MineSim = _mine(4, trip)
	var goal: Vector2i = _cell_of(sim, item)
	var side: int = signi(goal.x - X)
	for y: int in goal.y + 1:
		sim.world.set_tile(X, y, Tiles.EMPTY)
	for x: int in range(X, goal.x, side):
		sim.world.set_tile(x, goal.y, Tiles.EMPTY)
	for tick: int in 2000:
		var there: bool = sim.cell == goal - Vector2i(side, 0)
		if there and sim.move_left == 0:
			break
		var way: Vector2i = Vector2i.DOWN if sim.cell.y < goal.y else Vector2i(side, 0)
		sim.step(Vector2i.ZERO if there else way, false, false, false)
	assert_object(sim.cell).is_equal(goal - Vector2i(side, 0))
	sim.air = float(sim.gear.air_ticks)
	return sim


func _take(sim: MineSim, item: RoomTable.Item) -> void:
	var way: Vector2i = Vector2i(signi(_cell_of(sim, item).x - sim.cell.x), 0)
	for tick: int in 40:
		if _cell_of(sim, item).x < 0:
			return
		sim.step(way, false, false, false)


func test_every_first_trip_has_its_room_in_reach_of_the_starting_cable() -> void:
	var things: Array[RoomTable.Item] = [
		RoomTable.Item.MAP, RoomTable.Item.CHEST, RoomTable.Item.MAN, RoomTable.Item.VEIN
	]
	for world_seed: int in TEST_SEEDS:
		var at: int = 0
		for trip: int in [0, 1, 3, 4]:
			var sim: MineSim = _mine(world_seed, trip)
			var cell: Vector2i = _cell_of(sim, things[at])
			at += 1
			assert_int(cell.y).is_greater_equal(FirstDives.ROWS.x)
			var way: int = cell.y + absi(cell.x - X)
			assert_float(float(way)).is_less_equal(MineCable.limit(sim))


func test_nobody_else_gets_any_of_it() -> void:
	var plain: MineSim = MineSim.new(9, {})
	var old: MineSim = _mine(9, FirstDives.COUNT, {})
	assert_int(old.first.opening).is_equal(FirstDives.OVER)
	assert_array(old.world.tiles).is_equal(plain.world.tiles)
	assert_dict(old.items).is_equal(plain.items)
	assert_int(FirstDives.made(old)).is_equal(0)


func test_a_trip_counts_only_when_its_thing_was_met() -> void:
	var profile: Profile = Profile.new()
	var sim: MineSim = _mine(4, 0)
	FirstDives.note(profile, sim)
	assert_int(profile.first_dives).is_equal(0)
	assert_bool(FirstDives.waits(sim, FirstDives.Beat.MAP)).is_true()
	sim = _beside(0, RoomTable.Item.MAP)
	_take(sim, RoomTable.Item.MAP)
	assert_bool(FirstDives.waits(sim, FirstDives.Beat.MAP)).is_false()
	FirstDives.note(profile, sim)
	assert_int(profile.first_dives).is_equal(1)


func test_the_map_shows_ore_nobody_has_seen() -> void:
	var sim: MineSim = _beside(0, RoomTable.Item.MAP)
	var before: int = sim.light.version
	_take(sim, RoomTable.Item.MAP)
	assert_int(sim.light.version).is_greater(before)


func test_the_chest_slows_the_winch_and_pays_at_the_top() -> void:
	var sim: MineSim = _beside(1, RoomTable.Item.CHEST)
	_take(sim, RoomTable.Item.CHEST)
	assert_int(sim.first.haul).is_equal(RoomTable.Item.CHEST)
	assert_float(FirstDives.slow(sim)).is_equal(FirstDives.CHEST_SLOW)
	assert_bool(FirstDives.hook(sim, RoomTable.Item.CHEST)).is_false()
	var before: int = sim.banked
	for tick: int in 4000:
		if sim.first.haul == 0:
			break
		sim.step(Vector2i.ZERO, true, false, false)
	assert_int(sim.first.haul).is_equal(0)
	assert_int(sim.banked - before).is_greater_equal(FirstDives.CHEST_PAY)


func test_a_cut_cable_leaves_the_chest_where_he_stands() -> void:
	var sim: MineSim = _beside(1, RoomTable.Item.CHEST)
	_take(sim, RoomTable.Item.CHEST)
	FirstDives.drop(sim)
	assert_int(sim.first.haul).is_equal(0)
	assert_int(_cell_of(sim, RoomTable.Item.CHEST).y).is_greater_equal(0)


func test_the_tremor_warns_then_opens_the_rock() -> void:
	var sim: MineSim = _mine(4, 2)
	for y: int in FirstDives.TREMOR_ROW + 1:
		sim.world.set_tile(X, y, Tiles.EMPTY)
	var warned: int = -1
	var opened: int = -1
	var rifts: int = 0
	for tick: int in 900:
		var way: Vector2i = Vector2i.DOWN if sim.cell.y < FirstDives.TREMOR_ROW else Vector2i.ZERO
		sim.step(way, false, false, false)
		for event: Vector4i in sim.events:
			if event.x == MineSim.Ev.QUAKE_WARN and warned < 0:
				warned = tick
			elif event.x == MineSim.Ev.QUAKE and opened < 0:
				opened = tick
			elif event.x == MineSim.Ev.RIFT:
				rifts += 1
	assert_int(warned).is_greater_equal(0)
	assert_int(opened - warned).is_equal(FirstDives.TREMOR_TICKS)
	assert_int(rifts).is_between(3, FirstDives.RIFT_CELLS)
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)


func test_the_man_knocks_and_comes_up_as_the_porter() -> void:
	var sim: MineSim = _beside(3, RoomTable.Item.MAN)
	var knocks: int = 0
	for tick: int in FirstDives.KNOCK_TICKS:
		sim.step(Vector2i.ZERO, false, false, false)
		for event: Vector4i in sim.events:
			knocks += int(event.x == MineSim.Ev.KNOCK)
	assert_int(knocks).is_equal(1)
	_take(sim, RoomTable.Item.MAN)
	assert_int(sim.first.haul).is_equal(RoomTable.Item.MAN)
	FirstDives.deliver(sim)
	var profile: Profile = Profile.new()
	FirstDives.note(profile, sim)
	assert_bool(profile.rescued).is_true()
	assert_bool(YardPlan.of(profile).has_porter()).is_true()


func test_the_cut_vein_pays_and_the_rock_closes_in() -> void:
	var sim: MineSim = _beside(4, RoomTable.Item.VEIN)
	_take(sim, RoomTable.Item.VEIN)
	assert_int(sim.cargo[Tiles.ore_index(Tiles.ICHOR)]).is_equal(1)
	assert_int(sim.first.roused).is_greater(0)
	var open: int = sim.world.count_of(Tiles.EMPTY)
	for tick: int in FirstDives.ROUSED_TICKS:
		sim.step(Vector2i.ZERO, false, false, false)
	assert_int(sim.first.roused).is_equal(0)
	assert_int(sim.world.count_of(Tiles.EMPTY)).is_less_equal(open)
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)


func test_a_descent_keeps_its_first_trip() -> void:
	var sim: MineSim = _beside(1, RoomTable.Item.CHEST)
	_take(sim, RoomTable.Item.CHEST)
	sim.first.roused = 200
	var text: String = JSON.stringify(MineSnapshot.save(sim))
	var again: MineSim = MineSnapshot.restore(Loose.dict(JSON.parse_string(text)))
	assert_int(again.first.haul).is_equal(RoomTable.Item.CHEST)
	assert_int(again.first.opening).is_equal(2)
	assert_int(again.first.roused).is_equal(200)
	var broken: FirstDives = FirstDives.new()
	broken.restore({"opening": 99, "haul": 1, "roused": -4})
	assert_int(broken.opening).is_equal(FirstDives.OVER)
	assert_int(broken.haul).is_equal(0)
	assert_int(broken.roused).is_equal(0)


func test_every_trip_has_words_of_the_keeper() -> void:
	assert_int(KeeperSays.KEYS.size()).is_equal(FirstDives.COUNT)
	assert_int(FirstDives.MET.size()).is_equal(FirstDives.COUNT)
	assert_int(FirstDives.ROOMS.size()).is_equal(FirstDives.COUNT)
	for key: String in KeeperSays.KEYS:
		assert_str(tr(key)).is_not_equal(key)
