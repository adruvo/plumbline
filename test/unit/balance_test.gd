extends GdUnitTestSuite
## Headless balance test: MineBot plays whole careers (Career) on fixed seeds. The bounds
## catch tuning regressions: a first reward within the first minute, layer 2 within a
## few minutes, a win in a sane time, and an economy that grows.

const CAREERS: int = 6
const MAX_TICKS: int = 60 * 60 * 45


func test_bot_shop_saves_for_the_cable_first() -> void:
	var profile: Profile = Profile.new()
	assert_array(MineBot.shop(profile)).is_empty()
	profile.money = 60
	var bought: Array[StringName] = MineBot.shop(profile)
	assert_array(bought).contains([UpgradeTable.CABLE])
	profile.money = 1000000
	MineBot.shop(profile)
	for id: StringName in UpgradeTable.IDS:
		assert_bool(profile.is_maxed(id)).is_true()


func test_bot_returns_before_the_air_runs_out() -> void:
	var sim: MineSim = MineSim.new(11, {})
	var bot: MineBot = MineBot.new()
	for tick: int in 60 * 60 * 3:
		bot.decide(sim)
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)
	assert_int(sim.dives).is_greater(5)
	assert_int(sim.banked).is_greater(100)


func test_bot_climbs_out_after_a_cut_cable() -> void:
	var sim: MineSim = MineSim.new(12, {})
	var bot: MineBot = MineBot.new()
	for tick: int in 500:
		bot.decide(sim)
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
	if sim.at_surface():
		for tick: int in 60:
			bot.decide(sim)
			sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
	sim.cut_cable(sim.cell)
	assert_bool(sim.cable_cut).is_true()
	for tick: int in 900:
		bot.decide(sim)
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
		if not sim.cable_cut:
			break
	assert_bool(sim.cable_cut).is_false()
	assert_bool(bot.is_returning()).is_false()


func test_a_lost_descent_is_counted() -> void:
	var career: Career = Career.new()
	var sim: MineSim = MineSim.new(5, {})
	for tick: int in 30:
		sim.step(Vector2i.DOWN, false, false, false)
	sim.air = 3.0
	career.play_descent(sim, MineBot.new(), 200)
	assert_int(career.losses).is_equal(1)
	assert_int(career.descents).is_equal(1)
	assert_bool(career.won).is_false()
	assert_int(career.profile.descents).is_equal(1)
	assert_float(career.minutes()).is_greater(0.0)


func test_a_picked_clean_mine_is_given_up() -> void:
	var career: Career = Career.new()
	var sim: MineSim = MineSim.new(5, {})
	sim.empty_dives = Career.GIVE_UP_DIVES
	career.play_descent(sim, MineBot.new(), 200)
	assert_int(career.abandoned).is_equal(1)
	assert_int(career.total_ticks).is_equal(0)


func test_careers_stay_inside_the_balance_bounds() -> void:
	var total_minutes: float = 0.0
	for career_seed: int in CAREERS:
		var career: Career = Career.new()
		var won: bool = career.run(career_seed + 1, MAX_TICKS)
		var label: String = "career %d" % (career_seed + 1)
		assert_bool(won).override_failure_message(label + " did not win").is_true()
		# The bot sees the whole map and never hesitates; people take about twice as long.
		assert_float(career.minutes()).override_failure_message(label + " length").is_between(
			4.0, 30.0
		)
		(
			assert_int(career.first_sale_tick)
			. override_failure_message(label + " first sale")
			. is_between(1, 60 * 45)
		)
		(
			assert_float(float(career.first_layer2_tick) / 3600.0)
			. override_failure_message(label + " layer 2")
			. is_between(0.5, 8.0)
		)
		assert_int(career.descents).is_less_equal(6)
		assert_int(career.profile.total_sold).is_between(3000, 30000)
		assert_int(career.profile.best_depth).is_greater_equal(MineWorld.LAYER3_ROW)
		assert_int(career.income.size()).is_equal(career.descents)
		assert_int(career.depths.size()).is_equal(career.descents)
		assert_int(career.dives).is_between(15, 120)
		total_minutes += career.minutes()
	assert_float(total_minutes / float(CAREERS)).is_between(6.0, 20.0)


func test_a_career_is_deterministic() -> void:
	var a: Career = Career.new()
	var b: Career = Career.new()
	a.run(3, 60 * 60 * 4)
	b.run(3, 60 * 60 * 4)
	assert_int(a.total_ticks).is_equal(b.total_ticks)
	assert_int(a.profile.money).is_equal(b.profile.money)
	assert_array(Array(a.income)).is_equal(Array(b.income))
