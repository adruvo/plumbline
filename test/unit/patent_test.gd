extends GdUnitTestSuite
## The two machines of every hall: PatentTable, PatentRules, what they do (PerkRules) and which of
## them the bot takes (PatentCraft).

const X: int = MineWorld.SHAFT_X
const HALL: Vector2i = MineWorld.STATIONS[0]
const OPEN: int = 24


## A mine with a shaft and a wide hall, the miner at the winch of the Ember Hall.
func _sim(relics: Array[int] = [], levels: Dictionary = {"cable": 5}) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.BASALT)
	for y: int in range(HALL.y - 3, HALL.y + 1):
		for x: int in range(2, MineWorld.WIDTH - 2):
			world.set_tile(x, y, Tiles.EMPTY)
	for y: int in range(HALL.y + 1, HALL.y + OPEN):
		world.set_tile(X, y, Tiles.EMPTY)
	world.set_tile(X + 3, HALL.y, Tiles.BASALT)
	var sim: MineSim = MineSim.new(1, levels, world, CableTable.LINE)
	sim.goal_layer = DemoRules.LAST_LAYER
	sim.tales.open = true
	sim.begin_at_station(1)
	sim.relics = PackedInt32Array(relics)
	sim.set_levels(levels)
	return sim


func _go(sim: MineSim, way: Vector2i, tiles: int) -> Array[int]:
	var seen: Array[int] = []
	var goal: Vector2i = sim.cell + way * tiles
	for tick: int in 60 * tiles:
		var there: bool = sim.cell == goal
		if there and sim.move_left == 0:
			break
		sim.air = maxf(sim.air, 600.0)
		sim.step(Vector2i.ZERO if there else way, false, false, false)
		for event: Vector4i in sim.events:
			seen.append(event.x)
	assert_vector(sim.cell).is_equal(goal)
	return seen


## Walks to a machine and takes the one he stands at.
func _fetch(sim: MineSim, way: Vector2i, tiles: int) -> Array[int]:
	var seen: Array[int] = _go(sim, way, tiles)
	sim.step(Vector2i.ZERO, false, false, false)
	for event: Vector4i in sim.events:
		seen.append(event.x)
	return seen


func test_who_walks_up_to_a_machine_has_it_and_may_change_his_mind() -> void:
	var sim: MineSim = _sim()
	var bare: float = sim.gear.cable_length
	# What lay in the way was swept when the winch started.
	assert_bool(sim.world.is_solid(PatentRules.place(0, 1).x, HALL.y)).is_false()
	assert_bool(PatentRules.can_take(sim, 0)).is_true()
	assert_bool(PatentRules.can_take(sim, 1)).is_false()
	var seen: Array[int] = _fetch(sim, Vector2i.LEFT, PatentRules.SIDE)
	assert_array(seen).contains([MineSim.Ev.OFFER, MineSim.Ev.PATENT])
	assert_int(PatentRules.taken(sim, 0)).is_equal(PatentTable.LONGDRUM)
	assert_float(sim.gear.cable_length).is_equal(bare + 25.0)
	assert_int(sim.gear.bag_size).is_less_equal(PatentTable.DRUM_BAG)
	_fetch(sim, Vector2i.RIGHT, PatentRules.SIDE * 2)
	assert_array(Array(sim.relics)).is_equal([PatentTable.TWINHOOK])
	assert_float(sim.gear.cable_length).is_equal(bare)
	# Three trips later it is bolted on.
	assert_int(PatentRules.trials_left(sim, 0)).is_equal(PatentRules.TRIALS)
	_go(sim, Vector2i.LEFT, PatentRules.SIDE)
	for trip: int in PatentRules.TRIALS:
		_go(sim, Vector2i.DOWN, 4)
		_go(sim, Vector2i.UP, 4)
	assert_int(PatentRules.trials_left(sim, 0)).is_equal(0)
	_fetch(sim, Vector2i.LEFT, PatentRules.SIDE)
	assert_array(Array(sim.relics)).is_equal([PatentTable.TWINHOOK])


func test_a_lent_kit_and_the_short_mine_have_no_patents() -> void:
	var sim: MineSim = _sim()
	sim.tales.open = false
	assert_bool(PatentRules.has_any(sim)).is_false()
	_go(sim, Vector2i.LEFT, PatentRules.SIDE)
	assert_array(Array(sim.relics)).is_empty()
	sim.tales.open = true
	sim.goal_layer = DemoRules.WALL_LAYER
	assert_bool(PatentRules.can_take(sim, 0)).is_false()
	assert_int(PatentRules.hall_at(HALL + Vector2i(0, OPEN))).is_equal(-1)


func test_the_lift_lays_out_the_patents_of_the_halls_it_passed() -> void:
	var sim: MineSim = _sim()
	sim.begin_at_station(3)
	for hall: int in 2:
		assert_bool(PatentRules.lay_out_skipped(sim)).is_true()
		assert_int(sim.offer[0]).is_equal(PatentTable.of(hall, 0))
		assert_bool(PatentRules.lay_out_skipped(sim)).is_false()
		sim.offer.clear()
		PatentRules.take(sim, PatentTable.of(hall, 1))
	assert_bool(PatentRules.lay_out_skipped(sim)).is_false()
	assert_int(PatentTable.other(PatentTable.of(1, 1))).is_equal(PatentTable.of(1, 0))


func test_the_plumb_drill_wants_a_straight_line() -> void:
	var sim: MineSim = _sim([PatentTable.PLUMBDRILL])
	assert_int(PerkRules.hit(sim, 6)).is_equal(12)
	for bend: int in PatentTable.CROOKED + 1:
		sim.rope.points.insert(
			1, Vector2i(X * CableRope.UNIT, (HALL.y + 1 + bend) * CableRope.UNIT)
		)
		sim.rope.kinds.insert(1, CableRope.CORNER)
	assert_int(PerkRules.hit(sim, 6)).is_equal(3)
	assert_int(PerkRules.hit(sim, 1)).is_equal(1)
	assert_int(PerkRules.hit(sim, 0)).is_equal(0)
	sim.cable_cut = true
	assert_int(PerkRules.hit(sim, 6)).is_equal(6)


func test_the_breather_line_feeds_him_until_it_is_cut() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.DOWN, 10)
	var plain: float = MineAir.drain(sim)
	sim.relics = PackedInt32Array([PatentTable.BREATHER])
	sim.set_levels({"cable": 5})
	assert_float(MineAir.drain(sim)).is_equal_approx(plain * PatentTable.BREATH, 0.001)
	sim.sheath_left = 0
	sim.cut_cable(sim.cell + Vector2i.UP * 3)
	sim.step(Vector2i.ZERO, false, false, false)
	assert_int(sim.state).is_equal(MineSim.State.LOST)


func test_the_fuse_line_goes_off_at_every_piton_and_brings_the_ore() -> void:
	var sim: MineSim = _sim([PatentTable.FUSELINE])
	assert_int(sim.dynamite_left).is_equal(2)
	sim.pitons_left = 2
	for stop: int in 2:
		_go(sim, Vector2i.DOWN, 6)
		sim.step(Vector2i.ZERO, false, true, false)
		sim.world.set_tile(X + 1, sim.cell.y, Tiles.COPPER)
	_go(sim, Vector2i.DOWN, 6)
	assert_int(PerkRules.charges(sim).size()).is_equal(2)
	sim.step(Vector2i.ZERO, false, false, true)
	assert_int(sim.dynamite_left).is_equal(1)
	for tick: int in 300:
		sim.step(Vector2i.ZERO, false, false, false)
	assert_int(sim.cargo_count()).is_equal(2)
	assert_bool(sim.cable_cut).is_false()


func test_the_patents_survive_the_save() -> void:
	var sim: MineSim = _sim()
	PatentRules.take(sim, PatentTable.TWINHOOK)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(MineSnapshot.save(sim)))
	var again: MineSim = MineSnapshot.restore(parsed)
	assert_int(PatentRules.taken(again, 0)).is_equal(PatentTable.TWINHOOK)
	assert_int(PatentRules.trials_left(again, 0)).is_equal(PatentRules.TRIALS)
	assert_int(again.gear.bag_size).is_equal(sim.gear.bag_size)


func test_every_patent_has_a_record_a_picture_and_words() -> void:
	assert_int(PatentTable.LIST.size()).is_equal(PatentTable.COUNT)
	for at: int in PatentTable.COUNT:
		var patent: int = PatentTable.FIRST + at
		assert_bool(RelicTable.is_valid(patent)).is_true()
		assert_object(Emblem.relic(patent)).is_not_null()
		for key: String in [RelicTable.name_key(patent), RelicTable.text_key(patent)]:
			assert_str(tr(key)).is_not_equal(key)
	assert_bool(PatentTable.is_valid(PatentTable.FIRST + PatentTable.COUNT)).is_false()


func test_the_bot_goes_to_one_of_them_and_judges_by_its_kit() -> void:
	var sim: MineSim = _sim()
	var bot: MineBot = MineBot.new()
	assert_int(absi(PatentCraft.way(bot, sim).x)).is_equal(1)
	bot.patents = PackedInt32Array([1, 0, 0])
	assert_vector(PatentCraft.way(bot, sim)).is_equal(Vector2i.RIGHT)
	bot.patents[0] = 0
	assert_bool(PatentCraft.goes(bot, sim)).is_true()
	assert_vector(bot.move).is_equal(Vector2i.LEFT)
	PatentRules.take(sim, PatentTable.LONGDRUM)
	assert_vector(PatentCraft.way(bot, sim)).is_equal(Vector2i.ZERO)
	var short: float = PatentCraft.lean(_sim([], {"cable": 2}), 0)
	assert_float(short).is_less(PatentCraft.lean(_sim([], {"cable": 5, "bag": 5}), 0))


func test_who_walks_up_to_a_machine_is_asked_which_of_the_two_he_wants() -> void:
	var sim: MineSim = _sim()
	_go(sim, Vector2i.LEFT, PatentRules.SIDE - 1)
	assert_array(Array(sim.offer)).is_empty()
	_go(sim, Vector2i.LEFT, 1)
	assert_array(Array(sim.offer)).is_equal([PatentTable.LONGDRUM, PatentTable.TWINHOOK])
	assert_int(sim.offer_pick).is_equal(0)
	assert_array(Array(sim.relics)).is_empty()
	var page: RelicPopup = auto_free(RelicPopup.new())
	page.relics = sim.offer.duplicate()
	page.ask_for_patent(sim)
	assert_int(page.first).is_equal(0)
	assert_int(page.own).is_equal(-1)
	# He takes the other one: nothing else is asked, although halls further down have more.
	sim.offer_pick = 1
	sim.step(Vector2i.ZERO, false, false, false)
	assert_array(Array(sim.relics)).is_equal([PatentTable.TWINHOOK])
	assert_array(Array(sim.offer)).is_empty()
	page.ask_for_patent(sim)
	assert_int(page.own).is_equal(PatentTable.TWINHOOK)
	assert_str(page.hint).contains(str(PatentRules.TRIALS))


func test_the_page_keeps_what_he_has_when_he_steps_back() -> void:
	var sim: MineSim = _sim()
	PatentRules.take(sim, PatentTable.LONGDRUM)
	sim.offer_pick = 1
	var page: RelicPopup = auto_free(RelicPopup.new())
	page.relics = PackedInt32Array([PatentTable.LONGDRUM, PatentTable.TWINHOOK])
	page.ask_for_patent(sim)
	add_child(page)
	await get_tree().process_frame
	assert_object(get_viewport().gui_get_focus_owner()).is_same(page.card(1))
	page.close()
	assert_int(page.picked).is_equal(0)
