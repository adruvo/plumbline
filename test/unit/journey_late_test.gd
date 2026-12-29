extends GdUnitTestSuite
## The mines of the sixth and seventh heart: JourneyForge with JourneyChannel, LavaFlow and
## HeartKiln, JourneyEar with BeatRow and HeartHearing, the places of JourneyShapesDeep and the
## sounds of JourneySoundsDeep. What follows on the first half of a place: SecondSlag, SecondLadle,
## SecondBellows, SecondEbb, SecondAnvil, SecondQuench, SecondLift, SecondPlug, SecondStill,
## SecondEcho, SecondValves, SecondNerves, SecondFalseBeat, SecondBlind, SecondMend and
## SecondSilence.

const HALL: int = 3


func _mine(nature: int, number: int, world_seed: int = 4) -> MineSim:
	var profile: Profile = Profile.new()
	profile.hearts = 1
	for id: StringName in UpgradeTable.IDS:
		profile.levels[id] = maxi(UpgradeTable.max_level(id) - 1, 1)
	var sim: MineSim = MineSim.new(
		world_seed, profile.levels, MineWorld.generate_career(world_seed, nature)
	)
	sim.blind = true
	GreatWinch.open(profile, sim)
	sim.offer.clear()
	sim.stations = number
	sim.anchor = MineWorld.LANDING if number == 0 else MineWorld.STATIONS[number - 1]
	for row: int in range(sim.anchor.y + 1, sim.journey.area(number).position.y):
		sim.world.set_tile(Journey.SHAFT, row, Tiles.EMPTY)
	_hang(sim, Vector2i(Journey.SHAFT, sim.journey.places[number].y + 1))
	return sim


func _hang(sim: MineSim, cell: Vector2i) -> void:
	sim.cell = cell
	sim.prev_cell = cell
	sim.move_left = 0
	MineCable.restring(sim, sim.anchor)


func _press(sim: MineSim, way: Vector2i, ticks: int) -> void:
	for tick: int in ticks:
		sim.air = sim.gear.air_ticks
		sim.step(way, false, false, false)


func _play(sim: MineSim, until: Callable, seconds: int = 180) -> bool:
	var bot: MineBot = MineBot.of(MineBot.Style.CAREFUL)
	for tick: int in 60 * seconds:
		if until.call():
			return true
		sim.air = sim.gear.air_ticks
		bot.decide(sim)
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
	return until.call()


static func _kind(sim: MineSim) -> int:
	return sim.journey.second.kind() if sim.journey.second != null else JourneySecond.Kind.NONE


## Every thing a place asks for, one after the other, with a save in the middle of each.
func _solve(nature: int, number: int) -> void:
	var sim: MineSim = _mine(nature, number)
	_play(sim, func() -> bool: return sim.journey.second != null, 4)
	_save_and_load(sim)
	assert_bool(_play(sim, func() -> bool: return sim.journey.second != null)).is_true()
	var kind: int = _kind(sim)
	assert_int(kind).is_equal(sim.journey.after(number))
	while kind != JourneySecond.Kind.NONE:
		assert_bool(sim.journey.is_done(number)).is_false()
		var then: int = sim.journey.second.next()
		_play(sim, func() -> bool: return _kind(sim) != kind, 6)
		if _kind(sim) == kind:
			_save_and_load(sim)
		assert_bool(_play(sim, func() -> bool: return _kind(sim) != kind)).is_true()
		assert_int(_kind(sim)).is_equal(then)
		if _kind(sim) != then:
			return
		kind = then
	assert_bool(sim.journey.is_done(number)).is_true()
	assert_int(sim.tally.get(Journey.OWN, 0)).is_greater(60 * 30)


func _save_and_load(sim: MineSim) -> void:
	var text: String = JSON.stringify(sim.journey.save())
	var again: Journey = Journey.restored(Loose.dict(JSON.parse_string(text)))
	assert_str(JSON.stringify(again.save())).is_equal(text)
	sim.journey = again


func test_the_bot_goes_through_every_place_of_the_burning_mine() -> void:
	for number: int in 4:
		_solve(NatureTable.BURNING, number)


func test_the_bot_goes_through_every_place_of_the_living_mine() -> void:
	for number: int in 4:
		_solve(NatureTable.LIVING, number)


func test_lava_runs_through_the_channel_into_the_mould() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING, 0)
	var way: JourneyForge = sim.journey
	for cell: Vector2i in JourneyChannel.cells(way, 0):
		sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	_hang(sim, way.stand(0))
	_press(sim, Vector2i.LEFT, 1)
	assert_bool(way.flow.is_idle()).is_false()
	_press(sim, Vector2i.LEFT, 400)
	assert_int(way.filled[0]).is_equal(JourneyForge.POURS[0])
	assert_int(way.filled[1]).is_equal(0)


## A hole in the wrong place is stone again after a pour, and the lava takes the right way.
func test_a_wrong_hole_fills_up_by_itself() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING, 0)
	var way: JourneyForge = sim.journey
	for cell: Vector2i in JourneyChannel.cells(way, 0):
		sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	var wrong: Vector2i = way.places[0] + Vector2i(7, 11)
	for row: int in 2:
		sim.world.set_tile(wrong.x, wrong.y - row, Tiles.EMPTY)
	_hang(sim, way.stand(0))
	_press(sim, Vector2i.LEFT, 400)
	assert_int(sim.world.tile(wrong.x, wrong.y)).is_equal(Tiles.SLAG)
	assert_int(way.filled[0]).is_greater(8)


func test_lava_that_runs_too_far_is_stone() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING, 1)
	var way: JourneyForge = sim.journey
	for cell: Vector2i in JourneyChannel.cells(way, 1):
		sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	way.flow.pour(3, 8)
	_press(sim, Vector2i.ZERO, 200)
	assert_int(way.filled[2]).is_equal(0)
	assert_bool(way.flow.is_idle()).is_true()
	assert_int(sim.world.cells_of(Tiles.SLAG).size()).is_greater(0)


func test_lava_burns_who_stands_in_its_way() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING, 0)
	var way: JourneyForge = sim.journey
	_hang(sim, way.marked(0, "s")[0] + Vector2i.DOWN)
	way.flow.pour(1, 60)
	sim.air = sim.gear.air_ticks
	sim.step(Vector2i.ZERO, false, false, false)
	for tick: int in 8:
		sim.step(Vector2i.ZERO, false, false, false)
	assert_float(sim.air).is_less(float(sim.gear.air_ticks) * (1.0 - LavaFlow.BURN * 0.9))


func test_a_pour_beside_the_mould_takes_one_away() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING, JourneyForge.CHAIN)
	var way: JourneyForge = sim.journey
	var hole: Vector2i = way.places[2] + Vector2i(6, 10)
	var link: int = JourneyForge.ROLLS * JourneyForge.LINK
	way.rolled = link
	assert_bool(JourneyForge.is_cracked(1)).is_false()
	way.takes(sim, 2, hole)
	assert_int(way.good).is_equal(1)
	way.takes(sim, 2, hole)
	assert_int(way.good).is_equal(0)
	way.rolled = link * 3 / 2
	way.takes(sim, 2, hole)
	assert_int(way.good).is_equal(0)
	way.good = 1
	way.rolled = 0
	assert_bool(JourneyForge.is_cracked(0)).is_true()
	way.takes(sim, 2, hole)
	assert_int(way.good).is_equal(0)


func test_the_bot_goes_back_into_a_place_he_left() -> void:
	for pair: Vector2i in [
		Vector2i(0, JourneySecond.Kind.STILL),
		Vector2i(0, JourneySecond.Kind.ECHO),
		Vector2i(2, JourneySecond.Kind.FALSE_BEAT)
	]:
		var sim: MineSim = _mine(NatureTable.LIVING, pair.x)
		var way: Journey = sim.journey
		way.second = JourneySecond.of(pair.y)
		way.second.number = pair.x
		way.second.begin(sim, way)
		way.second.set("left", 1)
		sim.cell = way.places[pair.x] - Vector2i(0, 6)
		assert_int(way.place_at(way.second.goal(sim, way))).is_equal(pair.x)


func test_who_pulls_a_glowing_piece_tears_it() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING, HALL)
	var way: JourneyForge = sim.journey
	way.solve(sim, HALL)
	var lift: SecondLift = way.second as SecondLift
	assert_object(lift).is_not_null()
	assert_bool(lift.leads(sim, way, true)).is_false()
	sim.cell = lift.stand(way)
	assert_bool(lift.leads(sim, way, false)).is_false()
	for tick: int in 200:
		lift.leads(sim, way, true)
	assert_int(lift.pulled).is_equal(200)
	lift.left = -1
	lift.leads(sim, way, true)
	lift.leads(sim, way, true)
	assert_int(lift.pulled).is_equal(200 - SecondLift.SLIPS)
	assert_bool(lift.reels(sim, way)).is_false()


func test_a_channel_of_the_foundry_does_not_heal() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING, HALL)
	var way: JourneyForge = sim.journey
	var cell: Vector2i = JourneyChannel.cells(way, HALL)[0]
	sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	sim.scars[MineWorld.index(cell.x, cell.y)] = 1
	_press(sim, Vector2i.ZERO, 2)
	assert_bool(sim.scars.has(MineWorld.index(cell.x, cell.y))).is_false()


func test_the_lava_comes_up_once_and_leaves_ore() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING, 0)
	var way: JourneyForge = sim.journey
	way.let_through(sim, 0)
	assert_int(way.rising).is_equal(0)
	_press(sim, Vector2i.ZERO, JourneyForge.RISES / 2)
	assert_float(way.height()).is_greater(3.0)
	_press(sim, Vector2i.ZERO, JourneyForge.RISES)
	assert_int(way.rising).is_equal(-1)


func test_a_row_wants_its_sides_and_its_time() -> void:
	var row: BeatRow = BeatRow.new()
	row.sides = [0, 1, 0]
	row.gaps = [0, BeatRow.LONG, BeatRow.SHORT]
	row.ask()
	assert_int(row.tick(1)).is_equal(BeatRow.Out.WRONG)
	for off: float in [1.0, 1.3, 0.7]:
		row.ask()
		assert_int(row.tick(0)).is_equal(BeatRow.Out.KNOCK)
		assert_int(_after(row, int(float(BeatRow.LONG) * off), 1)).is_equal(BeatRow.Out.KNOCK)
		assert_int(_after(row, int(float(BeatRow.SHORT) * off), 0)).is_equal(BeatRow.Out.RIGHT)
	for off: float in [0.5, 1.5]:
		row.ask()
		row.tick(0)
		assert_int(_after(row, int(float(BeatRow.LONG) * off), 1)).is_equal(BeatRow.Out.WRONG)


static func _after(row: BeatRow, ticks: int, side: int) -> int:
	for tick: int in ticks - 1:
		var out: BeatRow.Out = row.tick(-1)
		if out != BeatRow.Out.NOTHING:
			return out
	return row.tick(side)


func test_the_last_lid_wants_both_rows() -> void:
	var sim: MineSim = _mine(NatureTable.LIVING, HALL)
	var ear: JourneyEar = sim.journey
	ear.lids = [[0, 1], [0, 24], [1, 1, 0], [0, 48, 24]]
	ear.second = JourneySecond.of(JourneySecond.Kind.SILENCE)
	ear.second.begin(sim, ear)
	assert_array(Array(ear.row.sides)).is_equal([0, 1, 1, 1, 0])
	assert_array(Array(ear.row.gaps)).is_equal([0, 24, BeatRow.LONG, 48, 24])
	assert_bool(ear.row.listens).is_true()


func test_who_moves_while_the_eyes_are_open_loses_some() -> void:
	var sim: MineSim = _mine(NatureTable.LIVING, 0)
	var still: SecondStill = SecondStill.new()
	still.taken = 5
	still.left = -SecondStill.GRACE
	sim.move_left = 4
	still.update(sim, sim.journey)
	assert_int(still.taken).is_equal(5 - SecondStill.LOSES)


## A mine that was begun before 0.31.0 keeps its old heart.
func test_the_hearts_of_an_older_mine_are_the_old_ones() -> void:
	for nature: int in [NatureTable.BURNING, NatureTable.LIVING]:
		var sim: MineSim = _mine(nature, HALL)
		var new_one: HeartRule = HeartRule.of(sim)
		assert_bool(new_one is HeartKiln or new_one is HeartHearing).is_true()
		assert_str(tr(sim.journey.rule_key(sim))).is_not_equal(sim.journey.rule_key(sim))
		sim.journey = Journey.new()
		var old_one: HeartRule = HeartRule.of(sim)
		assert_bool(old_one is HeartWaking or old_one is HeartListening).is_true()


func test_a_broken_plate_leads_the_lava_off() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING, HALL)
	sim.carries_heart = true
	sim.cell = sim.heart_home - Vector2i(0, 12)
	var heart: HeartKiln = HeartKiln.new()
	heart.past = HeartKiln.STOPS
	for tick: int in 300:
		heart.tick(sim)
	sim.cell.y -= 1
	heart.tick(sim)
	sim.cell.y -= HeartKiln.APART
	heart.tick(sim)
	assert_int(heart.plate).is_greater(0)
	sim.cell.y = heart.plate
	var before: float = heart.lava_row()
	assert_bool(heart.push(sim, -heart.side)).is_false()
	for tick: int in HeartKiln.BREAKS:
		assert_bool(heart.push(sim, heart.side)).is_true()
	assert_float(heart.lava_row()).is_greater(before + 2.0)
	var again: HeartKiln = HeartKiln.new()
	again.restore(heart.save())
	assert_array(again.save()).is_equal(heart.save())
	heart.clock = HeartKiln.EVERY - 2
	assert_float(heart.pull(sim)).is_equal(HeartKiln.FLARE)


func test_the_waking_heart_waits_until_the_plates_are_broken() -> void:
	var sim: MineSim = _mine(NatureTable.BURNING, HALL)
	sim.carries_heart = true
	sim.cell = sim.heart_home - Vector2i(0, HeartKiln.FIRST)
	var heart: HeartKiln = HeartKiln.new()
	heart.tick(sim)
	assert_int(heart.holds).is_equal(HeartKiln.PLATES)
	assert_bool(heart.push(sim, 0)).is_true()
	heart.push(sim, -heart.side)
	assert_float(sim.tension).is_greater(0.1)
	for tick: int in HeartKiln.HARDER * HeartKiln.PLATES:
		heart.push(sim, heart.side)
	assert_int(heart.holds).is_equal(0)
	assert_int(heart.past).is_equal(1)


func test_the_listening_heart_stops_and_wants_its_row_back() -> void:
	var sim: MineSim = _mine(NatureTable.LIVING, HALL)
	sim.carries_heart = true
	var heart: HeartHearing = HeartHearing.new()
	sim.cell = sim.heart_home - Vector2i(0, HeartHearing.FIRST)
	heart.tick(sim)
	assert_bool(heart.asks).is_true()
	assert_bool(heart.knock(0)).is_true()
	for tick: int in 600:
		var side: int = heart.row.answer()
		heart.knock(0 if side < 0 else (-1 if side == 0 else 1))
		heart.tick(sim)
		if not heart.asks:
			break
	assert_bool(heart.asks).is_false()
	assert_int(heart.past).is_equal(1)
	assert_float(sim.tension).is_equal(0.0)
	heart.left = 1
	sim.move_left = 3
	heart.tick(sim)
	assert_float(sim.tension).is_greater(0.2)
	var again: HeartHearing = HeartHearing.new()
	again.restore(heart.save())
	assert_int(again.past).is_equal(1)


func test_the_late_sounds_are_part_of_the_mine() -> void:
	for id: StringName in JourneySoundsDeep.layers():
		assert_bool(JourneySounds.layers().has(id)).is_false()
	assert_int(JourneyShapesDeep.EAR.size()).is_equal(RoomTable.size(RoomTable.EAR).y)


## On a phone a tip lay over the row of beats he has to answer.
func test_no_tip_lies_over_the_row_of_beats() -> void:
	var sim: MineSim = _mine(NatureTable.LIVING, 0)
	var ear: JourneyEar = sim.journey
	_press(sim, Vector2i.ZERO, 2)
	assert_bool(ear.has_the_word).is_false()
	_hang(sim, ear.stand(0))
	_press(sim, Vector2i.ZERO, 2)
	assert_bool(ear.has_the_word).is_true()
	_hang(sim, ear.stand(0) + Vector2i(3, 0))
	_press(sim, Vector2i.ZERO, 2)
	assert_bool(ear.has_the_word).is_false()
