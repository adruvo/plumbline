extends GdUnitTestSuite
## The jobs of the board at the winch: JobTable, JobBoard, JobSlip, JobPlaces, JobRules, how
## TripDealer deals them and what JobCraft does with them. Every kind has its one rule tried here.

const X: int = MineWorld.SHAFT_X
const SEEDS: int = 12
const LEVELS: Dictionary = {"cable": 3, "drill": 3, "tank": 3}
const WHOLE: Dictionary = {"cable": 4, "drill": 4, "tank": 4, "runner": 1, "fork": 1, "pitons": 2}


func _mine(world_seed: int = 4, station: int = 0, levels: Dictionary = LEVELS) -> MineSim:
	var sim: MineSim = MineSim.new(world_seed, levels, null, CableTable.LINE)
	sim.goal_layer = 9
	if station > 0:
		sim.begin_at_station(station)
	sim.tales.open = true
	return sim


## The only slip on the board, taken. Null when this mine has no place for it.
func _give(sim: MineSim, kind: int, layer: int = 2) -> JobSlip:
	var slip: JobSlip = JobPlaces.prepare(sim, kind, layer, SimRng.new(sim.world.seed_value + kind))
	sim.board.clear()
	if slip == null:
		return null
	sim.board.slips.append(slip)
	sim.board.choose(0)
	return slip


## The first mine that has a place for a job of this kind, with the slip taken.
func _mine_with(kind: int, levels: Dictionary = WHOLE) -> MineSim:
	for world_seed: int in range(1, 30):
		var sim: MineSim = _mine(world_seed, 0, levels)
		if _give(sim, kind) != null:
			return sim
	return null


func _open(sim: MineSim, cell: Vector2i) -> void:
	if sim.world.is_solid(cell.x, cell.y):
		sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)


## Down the shaft and then to the side, through rock that makes way.
func _go(sim: MineSim, goal: Vector2i) -> void:
	for tick: int in 9000:
		if sim.cell == goal and sim.move_left == 0:
			return
		var way: Vector2i = Vector2i(0, signi(goal.y - sim.cell.y))
		if way.y == 0:
			way = Vector2i(signi(goal.x - sim.cell.x), 0)
		_open(sim, sim.cell + way)
		sim.air = float(sim.gear.air_ticks)
		sim.step(way, false, false, false)


func _wait(sim: MineSim, ticks: int) -> void:
	for tick: int in ticks:
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.ZERO, false, false, false)


func _home(sim: MineSim) -> void:
	for tick: int in 9000:
		if sim.at_base() and sim.move_left == 0:
			return
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.ZERO, true, false, false)


func test_every_kind_has_a_whole_row_and_words_that_fit_a_slip() -> void:
	assert_int(JobTable.DATA.size()).is_equal(JobTable.COUNT)
	assert_int(JobTable.Kind.size()).is_equal(JobTable.COUNT)
	for kind: int in JobTable.COUNT:
		assert_int(JobTable.DATA[kind].size()).is_equal(JobTable.Field.size())
		assert_int(JobTable.find(JobTable.id_of(kind))).is_equal(kind)
		assert_int(JobTable.who(kind)).is_less(JobTable.Who.size())
		var words: String = tr(JobTable.goal_key(kind))
		assert_int(words.split(" ").size()).override_failure_message(words).is_less_equal(6)
	assert_int(JobTable.find("bet_fast")).is_equal(JobTable.NONE)
	for layer: int in range(1, 6):
		var many: int = 0
		for kind: int in JobTable.COUNT:
			many += 1 if JobTable.fits(kind, layer) else 0
		assert_int(many).is_greater_equal(8)


func test_deeper_and_farther_pays_more() -> void:
	for kind: int in JobTable.COUNT:
		for layer: int in range(1, 5):
			if not JobTable.fits(kind, layer) or not JobTable.fits(kind, layer + 1):
				continue
			var here: int = JobTable.pay(kind, layer, 10)
			assert_int(JobTable.pay(kind, layer + 1, 10)).is_greater(here)
			assert_int(JobTable.pay(kind, layer, 40)).is_greater(here)


func test_every_kind_finds_a_place_in_most_mines() -> void:
	for kind: int in JobTable.COUNT:
		for layer: int in [2, 3, 4, 5]:
			if not JobTable.fits(kind, layer):
				continue
			var found: int = 0
			for world_seed: int in SEEDS:
				var sim: MineSim = _mine(world_seed + 1, layer - 2, WHOLE)
				found += 0 if _give(sim, kind, layer) == null else 1
			(
				assert_int(found)
				. override_failure_message(
					"%s in layer %d: %d of %d" % [JobTable.id_of(kind), layer, found, SEEDS]
				)
				. is_greater_equal(SEEDS / 2)
			)


func test_two_slips_of_two_kinds_and_never_the_same_job_twice_in_a_row() -> void:
	var profile: Profile = Profile.new()
	profile.first_dives = TaleTable.OPENINGS
	var seen: Dictionary[int, bool] = {}
	for world_seed: int in 6:
		# Two mines from the first winch, then deeper ones: some kinds wait for their layer.
		var sim: MineSim = _mine(world_seed + 1, maxi(world_seed - 2, 0), WHOLE)
		sim.gifts = PackedInt32Array([0, 1, 2])
		TripDealer.begin(sim, profile)
		for trip: int in 10:
			var kinds: PackedInt32Array = sim.board.kinds()
			assert_int(kinds.size()).is_equal(JobTable.SLIPS)
			assert_int(kinds[0]).is_not_equal(kinds[1])
			var took: int = kinds[trip % 2]
			seen[took] = true
			sim.board.known.append(took)
			sim.board.last = took
			var before: PackedInt32Array = kinds.duplicate()
			TripDealer.next(sim)
			assert_bool(sim.board.kinds().has(took)).is_false()
			assert_bool(sim.board.kinds() == before).is_false()
		TripDealer.note(profile, sim)
	assert_int(seen.size()).is_greater_equal(9)
	assert_int(profile.jobs_known.size()).is_greater_equal(9)


func test_the_slips_are_hung_up_one_a_tick_and_a_save_between_them_loses_none() -> void:
	for world_seed: int in 4:
		var sim: MineSim = _mine(world_seed + 1, 0, WHOLE)
		TripDealer.open_trip(sim)
		assert_array(sim.board.slips).is_empty()
		assert_bool(sim.board.choose(0)).is_false()
		sim.step(Vector2i.ZERO, false, false, false)
		assert_int(sim.board.slips.size()).is_less_equal(1)
		var other: MineSim = MineSnapshot.restore(MineSnapshot.save(sim))
		for one: MineSim in [sim, other]:
			for tick: int in JobTable.COUNT + 1:
				one.step(Vector2i.ZERO, false, false, false)
			assert_int(one.board.slips.size()).is_equal(JobTable.SLIPS)
		assert_array(Array(other.board.kinds())).is_equal(Array(sim.board.kinds()))
		assert_vector(other.board.slips[1].spot).is_equal(sim.board.slips[1].spot)


func test_the_next_mine_does_not_begin_with_the_job_he_just_had() -> void:
	for kind: int in [JobTable.Kind.PLUMB, JobTable.Kind.LUMP, JobTable.Kind.BELL]:
		var sim: MineSim = _mine(4, 0, WHOLE)
		var profile: Profile = Profile.new()
		profile.first_dives = TaleTable.OPENINGS
		profile.jobs_known = PackedInt32Array(range(JobTable.COUNT))
		TripDealer.join(sim, profile)
		sim.board.learn(kind)
		TripDealer.note(profile, sim)
		assert_int(profile.jobs_known.size()).is_equal(JobTable.COUNT)
		assert_int(profile.jobs_known[-1]).is_equal(kind)
		for world_seed: int in 6:
			var next: MineSim = _mine(world_seed + 20, 0, WHOLE)
			TripDealer.begin(next, profile)
			assert_bool(next.board.kinds().has(kind)).is_false()


func test_only_the_mine_of_a_career_has_slips() -> void:
	var sim: MineSim = MineSim.new(4, WHOLE)
	TripDealer.next(sim)
	assert_array(sim.board.slips).is_empty()
	var fresh: MineSim = MineSim.new(4, WHOLE)
	TripDealer.begin(fresh, Profile.new())
	assert_array(fresh.board.slips).is_empty()


func test_the_keys_at_the_winch_take_a_slip_and_put_it_back() -> void:
	var sim: MineSim = _mine(4, 0, WHOLE)
	TripDealer.next(sim)
	var signs: PackedInt32Array = PackedInt32Array()
	for press: String in ["send", "strike", "strike"]:
		sim.send_now = press == "send"
		sim.strike_now = press == "strike"
		sim.step(Vector2i.ZERO, false, false, false)
		signs.append(sim.board.taken)
	assert_array(Array(signs)).is_equal([0, 1, -1])
	sim.send_now = true
	sim.step(Vector2i.ZERO, false, false, false)
	_go(sim, Vector2i(X, 2))
	assert_bool(sim.board.built).is_true()
	# Down there the slip stays with him.
	assert_bool(sim.board.choose(1)).is_false()
	assert_int(sim.board.taken).is_equal(0)


func test_the_plumb_line_wants_a_straight_cable() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.PLUMB)
	var slip: JobSlip = sim.board.job()
	_go(sim, slip.spot)
	assert_int(JobRules.bends(sim)).is_less_equal(JobRules.PLUMB_BENDS)
	assert_bool(slip.is_done()).is_true()
	var before: int = sim.banked
	_home(sim)
	assert_bool(sim.board.last_won).is_true()
	assert_int(sim.board.last_pay).is_equal(slip.pay)
	assert_int(sim.banked - before).is_greater_equal(slip.pay)
	# Around two corners more than that, it does not count.
	sim = _mine_with(JobTable.Kind.PLUMB)
	slip = sim.board.job()
	for step: int in JobRules.PLUMB_BENDS + 1:
		_go(sim, Vector2i(X + 3 * ((step + 1) % 2), 4 + 4 * step))
	for y: int in range(sim.cell.y, slip.spot.y + 1):
		_go(sim, Vector2i(sim.cell.x, y))
	assert_int(JobRules.bends(sim)).is_greater(JobRules.PLUMB_BENDS)
	assert_bool(slip.is_done()).is_false()


func test_the_bell_pulls_whoever_stands_still() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.BELL)
	var slip: JobSlip = sim.board.job()
	_go(sim, slip.spot)
	assert_int(sim.haul.item).is_equal(RoomTable.Item.BELL)
	assert_float(sim.haul.slow()).is_greater(1.0)
	for row: int in 3:
		_open(sim, sim.cell + Vector2i(0, row + 1))
	var from: int = sim.cell.y
	_wait(sim, MineHaul.HOLD_TICKS - 2)
	assert_int(sim.cell.y).is_equal(from)
	_wait(sim, MineHaul.SINK_TICKS * 4)
	assert_int(sim.cell.y).is_greater(from)
	_home(sim)
	assert_int(sim.haul.item).is_equal(0)
	assert_int(sim.board.last_pay).is_equal(slip.pay)


func test_a_piton_holds_the_bell() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.BELL)
	_go(sim, sim.board.job().spot)
	for row: int in 3:
		_open(sim, sim.cell + Vector2i(0, row + 1))
	_wait(sim, 4)
	sim.step(Vector2i.ZERO, false, true, false)
	var from: int = sim.cell.y
	_wait(sim, MineHaul.HOLD_TICKS * 3)
	assert_int(sim.cell.y).is_equal(from)


func test_whoever_knocks_has_air_for_so_long() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.KNOCK)
	var slip: JobSlip = sim.board.job()
	_go(sim, Vector2i(X, 3))
	assert_int(GroundRules.man_at(sim)).is_greater_equal(0)
	_wait(sim, slip.left)
	assert_bool(slip.lost).is_true()
	assert_int(GroundRules.man_at(sim)).is_equal(-1)
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)
	_home(sim)
	assert_bool(sim.board.last_won).is_false()
	sim = _mine_with(JobTable.Kind.KNOCK)
	slip = sim.board.job()
	_go(sim, slip.spot)
	assert_int(sim.haul.item).is_equal(RoomTable.Item.MAN)
	_home(sim)
	assert_int(sim.board.last_pay).is_equal(slip.pay)


func test_the_rattle_calls_the_beast_into_the_trap() -> void:
	var caught: int = 0
	var tried: int = 0
	for world_seed: int in SEEDS:
		var sim: MineSim = _mine(world_seed + 1, 0, WHOLE)
		var slip: JobSlip = _give(sim, JobTable.Kind.TRAP)
		if slip == null:
			continue
		tried += 1
		_go(sim, slip.spot)
		assert_bool(slip.runs).is_true()
		_go(sim, Vector2i(X, slip.spot.y - 6))
		_wait(sim, JobRules.RATTLE_TICKS)
		caught += 1 if slip.is_done() else 0
		# It can be wound again.
		assert_bool(slip.is_done() or sim.items.values().has(RoomTable.Item.RATTLE)).is_true()
	assert_int(tried).is_greater_equal(SEEDS / 2)
	# It finds a way round wood and boulders, see HunterRoad.
	assert_int(caught * 10).is_greater_equal(tried * 9)


func test_water_in_the_trap_does_not_keep_the_beast_out() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.TRAP)
	var slip: JobSlip = sim.board.job()
	_go(sim, slip.spot)
	for x: int in range(slip.spot.x - 3, slip.spot.x + 4):
		for y: int in range(slip.spot.y - 3, slip.spot.y + 4):
			if sim.world.tile(x, y) == Tiles.EMPTY:
				sim.water[MineWorld.index(x, y)] = 1
	sim.tales.hunter.road = HunterRoad.to(sim, slip.spot)
	assert_bool(sim.tales.hunter.road.has(sim.tales.hunter.at)).is_true()


func test_water_turns_the_wheel() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.WHEEL)
	var slip: JobSlip = sim.board.job()
	_go(sim, Vector2i(X, 2))
	assert_int(sim.water.size()).is_greater(0)
	_wait(sim, 200)
	assert_bool(slip.is_done()).is_false()
	var foot: int = slip.other.y + RoomTable.size(RoomTable.LAKE).y
	var x: int = slip.other.x + RoomTable.size(RoomTable.LAKE).x / 2
	for y: int in range(slip.other.y + 1, slip.spot.y):
		_open(sim, Vector2i(x, y))
	for at: int in range(mini(x, slip.spot.x), maxi(x, slip.spot.x) + 1):
		_open(sim, Vector2i(at, maxi(foot, slip.spot.y - 1)))
	sim.water_rest = Vector3i.ZERO
	_wait(sim, 1500)
	assert_bool(slip.is_done()).is_true()


func test_without_a_lamp_half_a_bag_pays_more() -> void:
	assert_bool(JobRules.is_due(_mine(), JobTable.Kind.DARK)).is_false()
	for enough: bool in [true, false]:
		var sim: MineSim = _mine_with(JobTable.Kind.DARK)
		var slip: JobSlip = sim.board.job()
		assert_float(JobRules.lamp(sim)).is_equal(sim.gear.lamp_radius)
		_go(sim, Vector2i(X, 8))
		assert_float(JobRules.lamp(sim)).is_equal(JobRules.DARK_LAMP)
		sim.cargo[0] = slip.need if enough else slip.need - 1
		var worth: int = sim.cargo_value()
		var own: int = slip.pay
		var before: int = sim.banked
		_home(sim)
		assert_bool(sim.board.last_won).is_equal(enough)
		var paid: int = (
			worth + roundi(float(worth) * JobRules.DARK_SHARE) + own if enough else worth
		)
		assert_int(sim.banked - before).is_equal(paid)


func test_the_star_cools_on_the_way() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.STAR)
	var slip: JobSlip = sim.board.job()
	assert_int(JobRules.star_pay(slip)).is_equal(slip.pay)
	_go(sim, Vector2i(X, 2))
	_wait(sim, slip.total)
	assert_int(slip.left).is_equal(0)
	var cold: int = JobRules.star_pay(slip)
	assert_int(cold).is_less(slip.pay)
	assert_int(cold).is_greater(0)
	_go(sim, slip.spot)
	assert_bool(slip.is_done()).is_true()
	_home(sim)
	assert_int(sim.board.last_pay).is_equal(cold)


func test_the_old_digger_works_while_somebody_is_near() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.DIGGER)
	var slip: JobSlip = sim.board.job()
	_go(sim, slip.spot)
	var side: int = signi(slip.spot.x - X)
	_go(sim, slip.spot - Vector2i(side * (JobRules.ENGINE_NEAR + 2), 0))
	var at: int = sim.board.engine.y
	_wait(sim, JobRules.ENGINE_TICKS * 4)
	assert_int(sim.board.engine.y).is_equal(at)
	_go(sim, slip.spot - Vector2i(side * 2, 0))
	for row: int in slip.need + 1:
		_wait(sim, JobRules.ENGINE_TICKS)
		_go(sim, Vector2i(sim.cell.x, mini(sim.board.engine.y, slip.spot.y + slip.need)))
	assert_bool(slip.is_done()).is_true()
	assert_int(sim.board.engine.y).is_equal(slip.spot.y + slip.need)


func test_the_bit_of_the_smith_bites_what_nobody_digs() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.BIT)
	var slip: JobSlip = sim.board.job()
	JobRules.broke(sim, JobTable.HARD[1])
	assert_int(slip.have).is_equal(0)
	_go(sim, slip.spot)
	assert_int(sim.board.edge).is_equal(JobRules.EDGE)
	assert_int(JobRules.edge(sim, JobTable.HARD[1])).is_equal(JobRules.EDGE)
	assert_int(JobRules.edge(sim, Tiles.SEAL)).is_equal(0)
	JobRules.broke(sim, Tiles.DIRT)
	assert_int(slip.have).is_equal(0)
	for stone: int in slip.need:
		JobRules.broke(sim, JobTable.HARD[slip.layer - 1])
	assert_bool(slip.is_done()).is_true()
	_home(sim)
	assert_int(sim.board.edge).is_equal(0)


func test_both_lamps_have_to_burn() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.LAMPS)
	var slip: JobSlip = sim.board.job()
	assert_int(signi(slip.spot.x - X)).is_equal(-signi(slip.other.x - X))
	_go(sim, slip.spot)
	assert_int(slip.have).is_equal(1)
	_go(sim, Vector2i(X, sim.cell.y))
	_go(sim, slip.other)
	assert_bool(slip.is_done()).is_true()
	var shown: bool = false
	for chest: Vector2i in sim.world.cells_of(Tiles.RELIC):
		shown = shown or sim.light.is_explored(chest.x, chest.y)
	assert_bool(shown).is_true()


func test_a_job_survives_saving() -> void:
	var sim: MineSim = _mine_with(JobTable.Kind.TRAP)
	_go(sim, sim.board.job().spot)
	var text: String = JSON.stringify(MineSnapshot.save(sim))
	var again: MineSim = MineSnapshot.restore(Loose.dict(JSON.parse_string(text)))
	assert_dict(again.board.save()).is_equal(sim.board.save())
	assert_dict(again.board.job().save()).is_equal(sim.board.job().save())
	assert_bool(again.board.job().runs).is_true()
	var broken: JobBoard = JobBoard.new()
	broken.restore({"slips": [{"kind": "gone"}, 4], "taken": 7, "engine": {}, "known": [3]})
	assert_array(broken.slips).is_empty()
	assert_object(broken.job()).is_null()
	assert_object(JobSlip.from({"kind": "gone"})).is_null()


func test_bots_choose_in_four_ways() -> void:
	for taste: int in JobCraft.Taste.values():
		var sim: MineSim = _mine(4, 0, WHOLE)
		TripDealer.next(sim)
		sim.board.slips[0].pay = 10
		sim.board.slips[1].pay = 9000
		var bot: MineBot = MineBot.new()
		bot.taste = taste
		JobCraft.choose(bot, sim)
		assert_bool(sim.send_now and sim.strike_now).is_false()
		if taste == JobCraft.Taste.NEVER:
			assert_bool(sim.send_now or sim.strike_now).is_false()
		elif taste != JobCraft.Taste.BLIND:
			assert_bool(sim.strike_now).is_true()
		sim.step(Vector2i.ZERO, false, false, false)
		assert_bool(sim.board.taken >= 0).is_equal(taste != JobCraft.Taste.NEVER)


## The first hour has enough that is new: three kinds wait for hearts in the yard.
func test_some_kinds_wait_for_hearts() -> void:
	var sim: MineSim = _mine(4, 0, WHOLE)
	for kind: int in JobTable.HEARTS:
		sim.gifts.clear()
		assert_bool(JobRules.is_open(sim, kind, 5)).is_false()
		sim.gifts.resize(JobTable.HEARTS[kind])
		assert_bool(JobRules.is_open(sim, kind, 5)).is_true()
		sim.gifts.clear()
		# Who knows it from an older save keeps it.
		sim.board.learn(kind)
		assert_bool(JobRules.is_open(sim, kind, 5)).is_true()
	assert_bool(JobRules.is_open(sim, JobTable.Kind.PLUMB, 1)).is_true()


func test_who_stays_long_in_a_mine_gets_the_late_ones_all_the_same() -> void:
	var sim: MineSim = _mine(4, 0, WHOLE)
	sim.gifts.clear()
	for kind: int in JobTable.TRIPS:
		sim.tales.trip = JobTable.TRIPS[kind] - 1
		assert_bool(JobRules.is_open(sim, kind, 5)).is_false()
		sim.tales.trip += 1
		assert_bool(JobRules.is_open(sim, kind, 5)).is_true()


## The first layers bring the tools: some kinds of job come deeper, but nobody loses one he knows.
func test_some_kinds_wait_for_their_layer() -> void:
	var sim: MineSim = _mine(4, 0, WHOLE)
	for kind: int in JobTable.LAYERS:
		var from: int = JobTable.LAYERS[kind]
		assert_bool(JobRules.is_open(sim, kind, from - 1)).is_false()
		assert_bool(JobRules.is_open(sim, kind, from)).is_true()
		sim.board.learn(kind)
		assert_bool(JobRules.is_open(sim, kind, 1)).is_true()
