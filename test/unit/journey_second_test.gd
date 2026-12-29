extends GdUnitTestSuite
## The second halves of the places: JourneySecond with SecondThieves, SecondHoles, SecondSmallPans,
## SecondOddOne, SecondDive, SecondEel, SecondTideBells, SecondFlood, SecondCannon, SecondLure,
## SecondPulse and SecondIngots, the third things SecondToad, SecondLever, SecondDrip, SecondPearls,
## SecondMark, SecondRolling, SecondVolley and SecondTowers, those of the gulfs, SecondLamps,
## SecondInStep, SecondCalm and SecondOneSide on SecondSwing, and HeartLeaning and HeartTowing with
## HeartSnags on the way up.

const MINES: PackedInt32Array = [
	NatureTable.HOLLOW, NatureTable.FAULTED, NatureTable.DROWNED, NatureTable.IRON
]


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
	sim.cell = Vector2i(Journey.SHAFT, sim.journey.places[number].y + 1)
	sim.prev_cell = sim.cell
	MineCable.restring(sim, sim.anchor)
	if nature == NatureTable.FAULTED:
		if number < 3:
			sim.cargo[1] = sim.gear.bag_size
		else:
			(sim.journey as JourneyScales).halves = Vector2i.ONE
	return sim


## The bot plays on until this is true; the air is not what is asked about here.
func _play(sim: MineSim, until: Callable, seconds: int = 180) -> bool:
	var bot: MineBot = MineBot.of(MineBot.Style.CAREFUL)
	for tick: int in 60 * seconds:
		if until.call():
			return true
		sim.air = sim.gear.air_ticks
		bot.decide(sim)
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
	return until.call()


## Every thing a place asks for, one after the other, with a save in the middle of each.
func _solve(nature: int, number: int) -> void:
	var sim: MineSim = _mine(nature, number)
	assert_bool(_play(sim, func() -> bool: return sim.journey.second != null)).is_true()
	var kind: int = sim.journey.second.kind()
	assert_int(kind).is_equal(sim.journey.after(number))
	while kind != JourneySecond.Kind.NONE:
		assert_bool(sim.journey.is_done(number)).is_false()
		assert_int(sim.journey.second.kind()).is_equal(kind)
		var then: int = sim.journey.second.next()
		_play(sim, func() -> bool: return _kind(sim) != kind, 6)
		if _kind(sim) == kind:
			_save_and_load(sim, number)
		assert_bool(_play(sim, func() -> bool: return _kind(sim) != kind)).is_true()
		assert_int(_kind(sim)).is_equal(then)
		if _kind(sim) != then:
			return
		kind = then
	assert_bool(_is_open(sim.journey, number)).is_true()
	assert_int(sim.tally.get(Journey.OWN, 0)).is_greater(60 * 12)


static func _kind(sim: MineSim) -> int:
	return sim.journey.second.kind() if sim.journey.second != null else JourneySecond.Kind.NONE


func _save_and_load(sim: MineSim, number: int) -> void:
	var text: String = JSON.stringify(sim.journey.save())
	var again: Journey = Journey.restored(Loose.dict(JSON.parse_string(text)))
	assert_object(again.second).is_not_null()
	assert_int(again.second.number).is_equal(number)
	var before: String = JSON.stringify(sim.journey.second.save())
	assert_str(JSON.stringify(again.second.save())).is_equal(before)
	sim.journey = again


static func _is_open(way: Journey, number: int) -> bool:
	var scales: JourneyScales = way as JourneyScales
	return way.is_done(number) or (scales != null and way.is_hall(number) and scales.is_balanced)


func test_the_gulfs_have_second_halves() -> void:
	for number: int in 4:
		_solve(NatureTable.HOLLOW, number)


func test_the_scales_have_second_halves() -> void:
	for number: int in 4:
		_solve(NatureTable.FAULTED, number)


func test_the_locks_have_second_halves() -> void:
	for number: int in 4:
		_solve(NatureTable.DROWNED, number)


func test_the_poles_have_second_halves() -> void:
	for number: int in 4:
		_solve(NatureTable.IRON, number)


## Who cannot do it is let through all the same, later.
func test_a_half_that_will_not_come_right_asks_for_less() -> void:
	var sim: MineSim = _mine(NatureTable.HOLLOW, 0)
	sim.journey.second = SecondLamps.new()
	assert_int(Journey.eased(sim, 9)).is_equal(9)
	sim.journey.second.spent = JourneySecond.PATIENT + JourneySecond.TIRES / 2
	assert_int(Journey.eased(sim, 9)).is_equal(5)
	var again: Journey = Journey.restored(sim.journey.save())
	assert_int(again.second.spent).is_equal(sim.journey.second.spent)
	sim.journey.second.spent = 1000000
	assert_int(Journey.eased(sim, 9)).is_equal(1)


func test_every_kind_has_a_class_and_words() -> void:
	for kind: int in range(1, JourneySecond.Kind.size()):
		var made: JourneySecond = JourneySecond.of(kind)
		assert_int(made.kind()).is_equal(kind)
		for end: String in ["", "_TEXT", "_FAILS"]:
			assert_str(tr(made.key() + end)).is_not_equal(made.key() + end)
	assert_object(JourneySecond.of(JourneySecond.Kind.NONE)).is_null()
	assert_object(JourneySecond.of(99)).is_null()


func test_a_crate_goes_in_only_at_the_height_of_its_hole() -> void:
	var sim: MineSim = _mine(NatureTable.DROWNED, 2)
	var way: JourneyLocks = sim.journey
	var second: SecondCrates = SecondCrates.new()
	second.number = 2
	second.begin(sim, way)
	for wanted: bool in [true, false]:
		var had: int = second.stowed
		for tick: int in SecondCrates.TIDE * 4:
			if second.is_right(way) == wanted:
				break
			second.update(sim, way)
		assert_bool(second.is_right(way)).is_equal(wanted)
		way.brake = JourneyLocks.HOLDS
		for tick: int in JourneyLocks.HOLDS:
			second.update(sim, way)
			if way.brake == 0:
				break
		assert_int(second.stowed).is_equal(had + (1 if wanted else 0))


func test_a_broken_save_starts_the_half_again() -> void:
	for nature: int in MINES:
		var sim: MineSim = _mine(nature, 0)
		var data: Dictionary = sim.journey.save()
		data["second"] = {
			"kind": sim.journey.after(0), "number": 99, "is": {"rats": 4, "left": "x"}
		}
		var again: Journey = Journey.restored(data)
		assert_object(again).is_not_null()
		data["second"] = "nonsense"
		assert_object(Journey.restored(data).second).is_null()


func test_the_iron_heart_lets_go_of_who_leans_away() -> void:
	var sim: MineSim = _mine(NatureTable.IRON, 3)
	sim.carries_heart = true
	var heart: HeartLeaning = HeartLeaning.new()
	heart.snags.past = HeartSnags.MANY
	for leans: bool in [true, false]:
		sim.tension = 0.0
		heart.clock = HeartLeaning.EVERY - HeartLeaning.WARNS - 1
		for tick: int in HeartLeaning.WARNS + 1:
			heart.lean(-heart.side if leans else heart.side)
			heart.tick(sim)
		assert_float(sim.tension).is_equal_approx(
			0.0 if leans else HeartLeaning.DRAG * MineHeart.weight(sim), 0.001
		)
	var again: HeartLeaning = HeartLeaning.new()
	again.restore(heart.save())
	assert_array(again.save()).is_equal(heart.save())


func test_he_is_told_how_much_cable_is_missing() -> void:
	var sim: MineSim = _mine(NatureTable.DROWNED, 3)
	sim.items[MineWorld.index(sim.heart_home.x, sim.heart_home.y)] = RoomTable.Item.HEART
	sim.cell = sim.heart_home - Vector2i(0, 5)
	MineCable.restring(sim, sim.anchor)
	assert_int(MineHeart.missing(sim)).is_equal(0)
	sim.gear.stretch = 0.0
	var reach: int = ceili(sim.cable_used() + 5.0 - MineCable.reach(sim))
	sim.gear.cable_length += reach - 3
	assert_int(MineHeart.missing(sim)).is_equal(3)
	sim.cell.y -= MineHeart.CLOSE
	assert_int(MineHeart.missing(sim)).is_equal(0)


func test_the_heart_holds_on_three_times_on_the_way_up() -> void:
	var sim: MineSim = _mine(NatureTable.IRON, 3)
	var snags: HeartSnags = HeartSnags.new()
	for stop: int in HeartSnags.MANY:
		sim.cell = sim.heart_home - Vector2i(0, HeartSnags.FIRST + HeartSnags.APART * stop - 1)
		snags.tick(sim)
		assert_bool(snags.is_held).is_false()
		sim.cell += Vector2i.UP
		snags.tick(sim)
		assert_bool(snags.is_held).is_true()
		snags.pulled(sim, false)
		for pull: int in HeartSnags.PULLS:
			assert_bool(snags.is_held).is_true()
			snags.pulled(sim, true)
		assert_bool(snags.is_held).is_false()
	sim.cell = sim.heart_home - Vector2i(0, 48)
	snags.tick(sim)
	assert_bool(snags.is_held).is_false()
	var again: HeartSnags = HeartSnags.new()
	again.restore(snags.save())
	assert_int(again.past).is_equal(HeartSnags.MANY)


func test_the_men_at_the_winch_pull_him_up_once() -> void:
	var sim: MineSim = _mine(NatureTable.DROWNED, 1)
	sim.cargo[0] = 3
	sim.air = 0.001
	sim.step(Vector2i.ZERO, false, false, false)
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)
	assert_that(sim.cell).is_equal(sim.anchor)
	assert_int(sim.cargo[0]).is_equal(0)
	# At the winch two changes of the mine are laid out, and nothing moves until he took one.
	sim.offer.clear()
	sim.cell = sim.anchor + Vector2i(0, 9)
	MineCable.restring(sim, sim.anchor)
	sim.air = 0.001
	sim.step(Vector2i.ZERO, false, false, false)
	assert_int(sim.state).is_equal(MineSim.State.LOST)
