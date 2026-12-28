extends GdUnitTestSuite
## Headless balance test: MineBot plays whole careers (Career) on fixed seeds. The bounds
## catch tuning regressions: a first reward within the first minute, layer 2 within a
## few minutes, a win in a sane time, and an economy that grows.

const LOCK_SEEDS: PackedInt32Array = [3, 4, 5]
const CAREERS: int = 4
const MAX_TICKS: int = 60 * 60 * 60
## How long the Kiln and the Vault have to last on the way to the lock. Measured on ten mines with
## every cable, 120 stays: the middle one took 129 s in the Kiln and 88 s in the Vault, one was
## under 45 s (44.3), and no three mines of a cable came to less than 58 s in the mean. So the mean
## of three must be 55 s, one stay of the 36 may be under 45 s, and none under what the best drill
## needs straight down: whoever is through faster than that found a hole in the mine.
const LAYER_MEAN: int = 55 * 60
const LAYER_LEAST: int = 45 * 60
const LAYER_SHORT: int = 1


func test_bot_shop_saves_for_the_cable_first() -> void:
	var profile: Profile = Profile.new()
	assert_array(ShopAdvice.shop(profile)).is_empty()
	profile.money = 60
	var bought: Array[StringName] = ShopAdvice.shop(profile)
	assert_array(bought).contains([UpgradeTable.CABLE])
	profile.money = 1000000
	ShopAdvice.shop(profile)
	# The tools for the cable are found in the mine or sold to who went past them, not for money
	# alone.
	for id: StringName in UpgradeTable.IDS:
		assert_bool(profile.is_maxed(id)).is_equal(id not in UpgradeTable.TOOLS)
	profile.hearts = 1
	ShopAdvice.shop(profile)
	for id: StringName in UpgradeTable.TOOLS:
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


## The first hour: one cable type, as in the demo, until the Ember Hall.
func test_the_way_to_the_ember_hall_stays_inside_the_bounds() -> void:
	var total_minutes: float = 0.0
	for career_seed: int in CAREERS:
		var career: Career = Career.new()
		career.goal_layer = 3
		var won: bool = career.run(career_seed + 1, MAX_TICKS)
		var label: String = "career %d" % (career_seed + 1)
		assert_bool(won).override_failure_message(label + " did not win").is_true()
		# The bot sees the whole map and never hesitates; people take about twice as long.
		assert_float(career.minutes()).override_failure_message(label + " length").is_between(
			3.0, 24.0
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
		assert_int(career.profile.best_depth).is_greater_equal(MineWorld.LAYER3_ROW)
		assert_int(career.income.size()).is_equal(career.descents)
		assert_int(career.depths.size()).is_equal(career.descents)
		total_minutes += career.minutes()
	assert_float(total_minutes / float(CAREERS)).is_between(5.0, 16.0)


## Every cable type must get through the lock, and none may be far ahead of the others. One mine
## says little about a cable, a lucky one is through in a third of the time: the mean of three.
## tools\balance.cmd plays more seeds than fit into a test run.
func test_every_cable_type_gets_through_the_lock() -> void:
	var fastest: float = INF
	var slowest: float = 0.0
	var short: int = 0
	var means: String = ""
	var careers: Array[Career] = []
	for at: int in CableTable.COUNT * LOCK_SEEDS.size():
		var fresh: Career = Career.new()
		fresh.cable = at % CableTable.COUNT
		fresh.goal_layer = 5
		careers.append(fresh)
	BalancePool.run(
		func(at: int) -> void: careers[at].run(LOCK_SEEDS[at / CableTable.COUNT], MAX_TICKS),
		careers.size()
	)
	for cable: int in CableTable.COUNT:
		var minutes: float = 0.0
		var stay: PackedInt32Array = [0, 0]
		for turn: int in LOCK_SEEDS.size():
			var career: Career = careers[turn * CableTable.COUNT + cable]
			var label: String = CableTable.IDS[cable]
			assert_bool(career.won).override_failure_message(label + " did not win").is_true()
			assert_int(career.profile.best_depth).is_greater_equal(MineWorld.LAYER5_ROW)
			assert_int(career.first_layer4_tick).is_greater(career.first_layer2_tick)
			for layer: int in 2:
				var ticks: int = career.layer_ticks[layer + 2]
				assert_int(ticks).override_failure_message(label).is_greater(_straight_down(layer))
				short += 1 if ticks < LAYER_LEAST else 0
				stay[layer] += ticks
			minutes += career.minutes()
		for ticks: int in stay:
			assert_int(ticks / LOCK_SEEDS.size()).is_greater(LAYER_MEAN)
		means += "%s %.1f  " % [CableTable.IDS[cable], minutes / LOCK_SEEDS.size()]
		fastest = minf(fastest, minutes)
		slowest = maxf(slowest, minutes)
	assert_int(short).is_less_equal(LAYER_SHORT)
	assert_float(slowest / fastest).override_failure_message(means).is_less(1.3)


## Ticks the best drill needs from the top of the Kiln (0) or the Vault (1) to its floor, through
## the rock most of it is made of.
func _straight_down(layer: int) -> int:
	var rows: int = [
		MineWorld.LAYER4_ROW - MineWorld.LAYER3_ROW, MineWorld.LAYER5_ROW - MineWorld.LAYER4_ROW
	][layer]
	var rock: int = [Tiles.BASALT, Tiles.FERRITE][layer]
	var power: int = int(UpgradeTable.value(UpgradeTable.DRILL, 5))
	var hits: int = ceili(float(Tiles.hp(rock)) / float(Tiles.hit_damage(rock, power)))
	return rows * (hits * MineSim.HIT_TICKS + MineSim.FALL_TICKS)


## The finale: with late equipment the bot brings the heart up, resting the cable on the way.
func test_the_heart_can_be_brought_up() -> void:
	var contract: int = ContractTable.find("heart")
	var career: Career = Career.new()
	career.profile.levels = ContractTable.table(contract, "kit").duplicate()
	var sim: MineSim = MineSim.new(ContractTable.number(contract, "seed"), career.profile.levels)
	sim.goal_layer = DemoRules.LAST_LAYER
	sim.blind = true
	sim.begin_at_station(3)
	career.play_descent(sim, MineBot.new(), 60 * 60 * 12)
	assert_bool(career.won).is_true()
	assert_int(career.hooked).is_greater_equal(1)


func test_a_career_takes_the_lift_it_can_pay() -> void:
	var career: Career = Career.new()
	assert_int(career._best_start()).is_equal(0)
	career.profile.deepest_layer = 5
	career.profile.money = 5000
	assert_int(career._best_start()).is_equal(2)
	career.profile.money = 20000
	assert_int(career._best_start()).is_equal(3)


## Danger has to matter: who does not look at the gauges pays for it, but still gets on.
## A careless career blacks out about once in two (tools\balance.cmd matrix), so four of them.
func test_a_careless_player_blacks_out_and_still_gets_on() -> void:
	var losses: int = 0
	for career_seed: int in 4:
		var career: Career = Career.new()
		career.style = MineBot.Style.CARELESS
		career.goal_layer = 5
		var won: bool = career.run(career_seed + 1, MAX_TICKS)
		assert_bool(won).is_true()
		assert_int(career.first_sale_tick).is_between(1, 60 * 60)
		losses += career.losses
	assert_int(losses).is_greater_equal(1)


func test_the_styles_differ_in_what_they_risk() -> void:
	var careful: MineBot = MineBot.of(MineBot.Style.CAREFUL)
	var careless: MineBot = MineBot.of(MineBot.Style.CARELESS)
	var greedy: MineBot = MineBot.of(MineBot.Style.GREEDY)
	assert_float(greedy.heat_limit).is_greater(careful.heat_limit)
	assert_bool(greedy.sees_the_winch).is_false()
	assert_bool(careful.sees_the_winch).is_true()
	assert_float(careless.fear).is_less(careful.fear)
	assert_bool(careless.sees_the_winch).is_false()


func test_a_career_is_deterministic() -> void:
	var a: Career = Career.new()
	var b: Career = Career.new()
	a.run(3, 60 * 60 * 4)
	b.run(3, 60 * 60 * 4)
	assert_int(a.total_ticks).is_equal(b.total_ticks)
	assert_int(a.profile.money).is_equal(b.profile.money)
	assert_array(Array(a.income)).is_equal(Array(b.income))


## Money has to stay a question: nobody owns the whole shop at the heart of the first mine, and
## the second one is not paid from the pocket of the first for good.
func test_the_purse_is_small_until_the_heart_and_does_not_balloon() -> void:
	var career: Career = Career.new()
	career.goal_layer = DemoRules.LAST_LAYER
	career.lifts = true
	assert_bool(career.run(3, MAX_TICKS)).is_true()
	for layer: int in range(2, 6):
		assert_int(career.purse[layer - 2]).is_between(0, 12000)
	assert_int(career.purse[Career.LAYERS - 1]).is_less(40000)
	assert_int(career.longest_still).is_less(60 * 12)


## The same relic is worth more to one miner than to another.
func test_the_taste_for_a_relic_follows_the_kit_the_cable_and_the_mine() -> void:
	var poor: MineSim = MineSim.new(1, {})
	var rich: MineSim = MineSim.new(1, {"tank": 5, "drill": 5, "bag": 5, "winch": 4})
	for relic: int in [RelicTable.LUNG, RelicTable.BIT, RelicTable.HOOK]:
		assert_float(RelicTaste.of(relic, poor)).is_greater(RelicTaste.of(relic, rich))
	var root: MineSim = MineSim.new(1, {}, null, CableTable.ROOT)
	assert_float(RelicTaste.of(RelicTable.PLUMB, root)).is_less(
		RelicTaste.of(RelicTable.PLUMB, poor)
	)
	var iron: MineSim = MineSim.new(1, {}, MineWorld.generate_charted(1, NatureTable.IRON))
	assert_float(RelicTaste.of(RelicTable.POLE, iron)).is_greater(
		RelicTaste.of(RelicTable.POLE, poor)
	)
	assert_int(RelicTaste.WORTH.size()).is_equal(RelicTable.COUNT)
