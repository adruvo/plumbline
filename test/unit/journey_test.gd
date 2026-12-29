extends GdUnitTestSuite
## The mines of the second and third heart: Journey, JourneyGround, JourneySwing, JourneyScales,
## HeartWeighed, JourneyCraft and JourneyShapes.

const X: int = MineWorld.SHAFT_X
const GEAR: Dictionary = {
	"cable": 7, "drill": 5, "tank": 4, "winch": 3, "bag": 4, "lamp": 3, "pitons": 3, "dynamite": 3
}


func _many(sim: MineSim, key: String) -> int:
	var many: int = sim.tally.get(key, 0)
	return many


## A mine of a miner with the first heart in the yard.
func _mine(nature: int, world_seed: int = 4) -> MineSim:
	var profile: Profile = Profile.new()
	profile.hearts = 1
	profile.levels.assign(GEAR)
	var sim: MineSim = MineSim.new(
		world_seed, profile.levels, MineWorld.generate_career(world_seed, nature)
	)
	GreatWinch.open(profile, sim)
	sim.offer.clear()
	return sim


## He hangs in this place, at the winch over it, with the shaft open.
func _hang(sim: MineSim, number: int, cell: Vector2i) -> void:
	sim.stations = number
	sim.anchor = MineWorld.LANDING if number == 0 else MineWorld.STATIONS[number - 1]
	for row: int in range(sim.anchor.y + 1, sim.journey.area(number).position.y):
		sim.world.set_tile(X, row, Tiles.EMPTY)
	sim.cell = cell
	sim.prev_cell = cell
	sim.move_left = 0
	MineCable.restring(sim, sim.anchor)


## Leans into the swing, as a player who has understood it.
func _swing(sim: MineSim, seconds: float, until: Callable) -> void:
	var way: JourneySwing = sim.journey
	for tick: int in int(seconds * 60.0):
		if until.call():
			return
		sim.air = sim.gear.air_ticks
		sim.step(Vector2i.RIGHT if way.speed >= 0.0 else Vector2i.LEFT, false, false, false)


func test_only_a_mine_with_a_heart_of_its_own_is_a_journey() -> void:
	assert_int(_mine(NatureTable.PLAIN).journey.kind()).is_equal(NatureTable.PLAIN)
	for nature: int in [NatureTable.HOLLOW, NatureTable.FAULTED]:
		var sim: MineSim = _mine(nature)
		assert_int(sim.journey.kind()).is_equal(nature)
		assert_int(sim.journey.count()).is_equal(4)
		assert_vector(sim.cell).is_equal(MineWorld.LANDING)
		assert_bool(sim.at_base()).is_true()
		assert_int(sim.state).is_equal(MineSim.State.PLAYING)


## The demo ends at the first heart: until then no mine is a journey, also those of another kind.
func test_nothing_of_it_is_seen_before_the_first_heart() -> void:
	var profile: Profile = Profile.new()
	profile.deepest_layer = 4
	for nature: int in NatureTable.COUNT:
		var sim: MineSim = MineSim.new(4, profile.levels, MineWorld.generate_career(4, nature))
		GreatWinch.open(profile, sim)
		assert_int(sim.journey.kind()).is_equal(NatureTable.PLAIN)
		assert_str(sim.journey.rule_key(sim)).is_not_equal("HEART_WEIGHED_RULE")
		assert_bool(OutfitRules.is_offered(sim)).is_false()


func test_the_keeper_tells_the_rule_of_the_beam_only_on_a_journey() -> void:
	var sim: MineSim = _mine(NatureTable.FAULTED)
	assert_str(sim.journey.rule_key(sim)).is_equal("HEART_WEIGHED_RULE")
	var rule: String = HeartTable.journey_key(NatureTable.HOLLOW)
	assert_str(rule).is_equal(HeartTable.rule_key(NatureTable.HOLLOW))


func test_every_place_has_a_voice_of_its_own() -> void:
	var known: Dictionary[StringName, AudioStreamWAV] = MineSounds.all()
	for id: StringName in JourneySounds.layers():
		assert_object(known.get(id)).is_not_null()


func test_the_chamber_is_shut_and_the_place_of_the_heart_is_free() -> void:
	for nature: int in [NatureTable.HOLLOW, NatureTable.FAULTED]:
		var sim: MineSim = _mine(nature)
		var hall: Rect2i = sim.journey.area(3)
		assert_int(hall.end.y).is_equal(Journey.FLOOR + 1)
		for x: int in range(1, MineWorld.WIDTH - 1):
			if absi(x - X) > 1:
				var kind: int = sim.world.tile(x, MineWorld.HEART_ROW - 2)
				assert_int(Tiles.hp(kind)).is_less_equal(0)
		var home: int = MineWorld.index(sim.heart_home.x, sim.heart_home.y)
		assert_int(sim.items[home]).is_equal(RoomTable.Item.HEART)
		assert_bool(sim.world.is_solid(X, sim.heart_home.y - 1)).is_false()


func test_every_shape_has_its_marks() -> void:
	var cracks: int = JourneyGround.marked(RoomTable.GULF, Vector2i.ZERO, "c").size()
	assert_int(cracks).is_equal(JourneySwing.WALLS[0] * 3)
	assert_int(JourneyGround.marked(RoomTable.CLOCK, Vector2i.ZERO, "g").size()).is_greater(5)
	assert_int(JourneyGround.marked(RoomTable.CLOCK, Vector2i.ZERO, "d").size()).is_greater(0)
	for room: int in [RoomTable.SCALES, RoomTable.BALANCE]:
		assert_int(JourneyGround.marked(room, Vector2i.ZERO, "p").size()).is_greater(1)
	assert_int(JourneyShapes.GULF.size()).is_equal(RoomTable.size(RoomTable.GULF).y)


func test_a_gulf_opens_under_the_weight_of_who_swings() -> void:
	var sim: MineSim = _mine(NatureTable.HOLLOW)
	var way: JourneySwing = sim.journey
	for wall: int in JourneySwing.WALLS[0] / 2:
		var goal: Vector2i = Vector2i(X, 0)
		_hang(sim, 0, goal + Vector2i(0, sim.journey.area(0).position.y + 7))
		goal = way.goal(sim)
		if goal.x < 0:
			break
		_hang(sim, 0, goal)
		var before: int = _many(sim, "walls_smashed")
		_swing(sim, 60.0, func() -> bool: return _many(sim, "walls_smashed") > before + 1)
	assert_int(_many(sim, "walls_smashed")).is_greater_equal(2)
	assert_int(_many(sim, Journey.OWN)).is_greater(0)


func test_who_hangs_still_only_sways() -> void:
	var sim: MineSim = _mine(NatureTable.HOLLOW)
	var way: JourneySwing = sim.journey
	_hang(sim, 0, way.goal(sim))
	for tick: int in 1200:
		sim.air = sim.gear.air_ticks
		sim.step(Vector2i.ZERO, false, false, false)
	assert_bool(way.swings).is_true()
	assert_int(_many(sim, "walls_smashed")).is_equal(0)


func test_three_pairs_of_gongs_open_the_floor_of_the_clock() -> void:
	var sim: MineSim = _mine(NatureTable.HOLLOW)
	var way: JourneySwing = sim.journey
	assert_int(way.need(sim)).is_equal(JourneySwing.STROKES)
	way.done.fill(1)
	way.done[3] = 0
	assert_int(way.need(sim)).is_equal(JourneySwing.STROKES - 3)
	_hang(sim, 3, Vector2i(X, way.area(3).position.y + 7))
	for pair: int in JourneySwing.PAIRS:
		_hang(sim, 3, way.goal(sim))
		assert_int(way.pair).is_equal(pair)
		_swing(sim, 90.0, func() -> bool: return way.pair > pair)
	# The floor opens after what the clock asks for then.
	assert_int(way.second.kind()).is_equal(JourneySecond.Kind.ONE_SIDE)
	assert_bool(way.is_done(3)).is_false()
	assert_int(way.ball).is_greater_equal(0)
	way.let_through(sim, 3)
	assert_bool(way.is_done(3)).is_true()
	for cell: Vector2i in JourneyGround.marked(RoomTable.CLOCK, way.places[3], "d"):
		assert_bool(sim.world.is_solid(cell.x, cell.y)).is_false()


func test_the_loose_pendulum_knocks_who_is_in_its_way() -> void:
	var sim: MineSim = _mine(NatureTable.HOLLOW)
	var way: JourneySwing = sim.journey
	way.done.fill(1)
	way.ball = 0
	_hang(sim, 3, Vector2i(way.ball_at()))
	sim.step(Vector2i.ZERO, false, false, false)
	assert_int(_many(sim, "ball_hits")).is_equal(1)


func test_ore_in_the_lighter_pan_splits_the_rock() -> void:
	var sim: MineSim = _mine(NatureTable.FAULTED)
	var way: JourneyScales = sim.journey
	_hang(sim, 0, way.goal(sim))
	sim.cargo[0] = sim.gear.bag_size
	var before: int = absi(way.gap(sim, 0))
	assert_int(way.pan_at(0, sim.cell)).is_not_equal(0)
	for tick: int in 60 * 40:
		sim.air = sim.gear.air_ticks
		if absi(way.gap(sim, 0)) <= JourneyScales.LEVEL:
			break
		sim.step(Vector2i.ZERO, false, false, false)
	assert_int(absi(way.gap(sim, 0))).is_less(before)
	_hang(sim, 0, way.goal(sim))
	assert_int(sim.cell.x).is_equal(X)
	for tick: int in JourneyScales.LEVEL_TICKS + 2:
		sim.step(Vector2i.ZERO, false, false, false)
	assert_int(way.second.kind()).is_equal(JourneySecond.Kind.THIEVES)
	way.second = null
	way.let_through(sim, 0)
	assert_bool(way.is_done(0)).is_true()
	var laid: int = 0
	for pile: PackedInt32Array in sim.drops.values():
		laid += pile[0]
	assert_int(laid).is_greater_equal(before / 2)
	assert_bool(sim.world.is_solid(X, way.area(0).end.y + 2)).is_false()


func _riding() -> MineSim:
	var sim: MineSim = _mine(NatureTable.FAULTED)
	var way: JourneyScales = sim.journey
	way.is_balanced = true
	_hang(sim, 3, way.area(3).position + Vector2i(14, 11))
	for x: int in [-1, 1]:
		sim.haul.item = RoomTable.Item.HALF
		_hang(sim, 3, way.goal(sim))
		sim.step(Vector2i.ZERO, false, false, false)
		assert_int(sim.haul.item).is_equal(0)
	assert_vector(way.halves).is_equal(Vector2i.ONE)
	_hang(sim, 3, way.goal(sim))
	sim.step(Vector2i.ZERO, false, false, false)
	return sim


func test_a_heart_that_broke_leaves_two_halves_to_carry() -> void:
	var sim: MineSim = _mine(NatureTable.FAULTED)
	assert_bool(HeartRule.of(sim) is HeartWeighed).is_true()
	assert_bool(MineHeart.take(sim)).is_true()
	assert_bool(sim.carries_heart).is_false()
	var halves: int = 0
	for item: int in sim.items.values():
		halves += 1 if item == RoomTable.Item.HALF else 0
	assert_int(halves).is_equal(2)


func test_the_beam_brings_both_halves_up_when_he_keeps_it_level() -> void:
	var sim: MineSim = _riding()
	assert_bool((sim.journey as JourneyScales).rides).is_true()
	assert_bool(sim.carries_heart).is_true()
	var bot: MineBot = MineBot.of(MineBot.Style.CAREFUL)
	for tick: int in 60 * 180:
		if sim.state != MineSim.State.PLAYING:
			break
		assert_bool(JourneyCraft.steers(bot, sim)).is_true()
		sim.air = sim.gear.air_ticks
		sim.step(bot.move, false, false, false)
		if not sim.carries_heart:
			break
	assert_int(sim.state).is_equal(MineSim.State.WON)


func test_the_beam_tips_with_who_stands_at_its_end() -> void:
	var sim: MineSim = _riding()
	for tick: int in 60 * 60:
		if not sim.carries_heart:
			break
		sim.step(Vector2i.RIGHT, false, false, false)
	sim.step(Vector2i.ZERO, false, false, false)
	assert_bool(sim.carries_heart).is_false()
	assert_bool((sim.journey as JourneyScales).rides).is_false()


func test_a_journey_goes_on_after_the_save() -> void:
	var swing: MineSim = _mine(NatureTable.HOLLOW)
	var way: JourneySwing = swing.journey
	way.pair = 1
	way.strokes = 2
	way.side = -1
	way.cracks.erase(way.cracks.keys()[0])
	way.done[0] = 1
	var back: MineSim = _saved(swing)
	var again: JourneySwing = back.journey
	assert_array(again.places).is_equal(way.places)
	assert_dict(again.cracks).is_equal(way.cracks)
	assert_array([again.pair, again.strokes, again.side, again.ball]).is_equal([1, 2, -1, -1])
	assert_bool(again.is_done(0)).is_true()
	var ride: MineSim = _saved(_riding())
	assert_bool(ride.carries_heart).is_true()
	assert_bool(ride.heart is HeartWeighed).is_true()
	assert_bool((ride.journey as JourneyScales).rides).is_true()
	assert_int((ride.journey as JourneyScales).pans.size()).is_equal(3)


func _saved(sim: MineSim) -> MineSim:
	var text: String = JSON.stringify(MineSnapshot.save(sim))
	var data: Dictionary = JSON.parse_string(text)
	return MineSnapshot.restore(data)


func test_a_mine_from_before_the_journeys_goes_on_as_it_was() -> void:
	var data: Dictionary = MineSnapshot.save(_mine(NatureTable.FAULTED))
	data.erase("journey")
	var old: MineSim = MineSnapshot.restore(data)
	assert_int(old.journey.kind()).is_equal(NatureTable.PLAIN)
	assert_bool(HeartRule.of(old) is HeartBroken).is_true()
	assert_int(Journey.restored({"kind": "hollow", "places": [[1, 2]]}).kind()).is_equal(0)


func test_the_bot_does_what_a_place_asks_for() -> void:
	for nature: int in [NatureTable.HOLLOW, NatureTable.FAULTED]:
		var sim: MineSim = _mine(nature)
		for number: int in 3:
			_hang(sim, number, Vector2i(X, sim.journey.area(number).position.y - 1))
			sim.cargo.fill(0)
			sim.cargo[0] = sim.gear.bag_size
			var bot: MineBot = MineBot.of(MineBot.Style.CAREFUL)
			for tick: int in 60 * 180:
				if sim.journey.is_done(number):
					break
				sim.air = sim.gear.air_ticks
				bot.decide(sim)
				sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
			assert_bool(sim.journey.is_done(number)).is_true()


func test_a_gong_lifts_the_plates_only_as_long_as_it_sounds() -> void:
	var bells: JourneyBells = JourneyBells.new()
	assert_int(bells.goal(11)).is_equal(JourneyBells.GONGS[0])
	bells.strike(8)
	assert_bool(bells.is_shut(11)).is_false()
	assert_bool(bells.is_shut(20)).is_true()
	assert_int(bells.goal(11)).is_equal(11)
	for tick: int in JourneyBells.SOUNDS:
		bells.update()
	assert_bool(bells.is_shut(11)).is_true()


func test_the_iron_ball_takes_his_swing_and_breaks_the_wall() -> void:
	var bob: JourneyBob = JourneyBob.new()
	assert_float(bob.meet(-0.5, 11.0)).is_equal(0.0)
	assert_float(bob.speed).is_greater(8.0)
	assert_float(bob.meet(-0.5, -3.0)).is_equal(-3.0)
	var side: int = 0
	for tick: int in 120:
		side = bob.update()
		if side != 0:
			break
	assert_int(side).is_equal(1)
	assert_int(JourneyBob.new().lean(0.0, 1)).is_equal(-1)
	bob.sink()
	assert_int(bob.level).is_equal(1)


func test_a_stone_is_lifted_laid_and_taken_out_again() -> void:
	var stones: JourneyStones = JourneyStones.new()
	stones.deal(5, JourneyStones.RIGHT)
	assert_int(stones.answer().size()).is_equal(JourneyStones.RIGHT)
	var spot: int = stones.next()
	for tick: int in JourneyStones.LIFTS:
		stones.update(JourneyStones.SPOTS[spot], false, true)
	assert_int(stones.held).is_equal(spot)
	for tick: int in JourneyStones.LIFTS:
		stones.update(Vector2i(2, 6), true, true)
	assert_int(stones.has()).is_equal(stones.weights[spot])
	stones.update(Vector2i(8, 6), false, false)
	for tick: int in JourneyStones.TAKES:
		stones.update(Vector2i(2, 6), true, true)
	assert_int(stones.held).is_equal(spot)
	assert_int(stones.has()).is_equal(0)
	stones.let_go()
	assert_int(stones.lies[spot]).is_equal(1)
	var again: JourneyStones = JourneyStones.new()
	again.restore(stones.save())
	assert_array(again.answer()).is_equal(stones.answer())
