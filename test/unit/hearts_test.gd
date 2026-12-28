extends GdUnitTestSuite
## The seven hearts: HeartTable, HeartRule and its files, HeartCraft and the Great Winch.

const X: int = MineWorld.SHAFT_X


## The first heart hangs in the yard, the next one is taken in an open shaft under the last winch.
func _hauling(nature: int, under: int = 20, open: bool = true) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.nature = nature
	world.tiles.fill(Tiles.BASALT)
	var winch: Vector2i = MineWorld.HEART_STATION
	for y: int in range(winch.y, winch.y + under + 4):
		for x: int in range(X - 2, X + 3) if open else [X]:
			world.set_tile(x, y, Tiles.EMPTY)
	var sim: MineSim = MineSim.new(1, {"cable": 7, "pitons": 3, "dynamite": 3, "bag": 4}, world)
	sim.goal_layer = DemoRules.LAST_LAYER
	sim.gifts = PackedInt32Array([HeartTable.Gift.UNDER])
	sim.begin_at_station(3)
	sim.cell = Vector2i(X, winch.y + under)
	sim.prev_cell = sim.cell
	MineCable.restring(sim, winch)
	return sim


func _haul(sim: MineSim, seconds: float, reel: bool = true) -> void:
	for tick: int in int(seconds * 60.0):
		if not sim.carries_heart:
			return
		sim.air = sim.gear.air_ticks
		sim.step(Vector2i.ZERO, reel, false, false)


func test_every_heart_has_its_words_and_its_own_rule() -> void:
	var rules: Array[Script] = []
	for heart: int in HeartTable.COUNT:
		for key: String in [
			HeartTable.name_key(heart), HeartTable.rule_key(heart), HeartTable.gift_key(heart)
		]:
			assert_str(tr(key)).is_not_equal(key)
		var rule: HeartRule = HeartRule.of(_hauling(heart))
		var script: Script = rule.get_script()
		assert_array(rules).not_contains([script])
		rules.append(script)


func test_until_the_first_heart_hangs_every_heart_is_the_heavy_one() -> void:
	var sim: MineSim = _hauling(NatureTable.LIVING)
	sim.gifts = PackedInt32Array()
	assert_int(MineHeart.kind(sim)).is_equal(NatureTable.PLAIN)
	sim.gifts = PackedInt32Array([HeartTable.Gift.UNDER])
	assert_int(MineHeart.kind(sim)).is_equal(NatureTable.LIVING)
	sim.goal_layer = 8
	assert_int(MineHeart.kind(sim)).is_equal(NatureTable.PLAIN)


func test_the_swinging_heart_hangs_still_on_a_short_cable() -> void:
	var sim: MineSim = _hauling(NatureTable.HOLLOW)
	MineHeart.take(sim)
	assert_float(HeartSwinging.hangs_free(sim)).is_greater(HeartTable.CALM_LENGTH)
	var wild: float = sim.heart.pull(sim)
	sim.pitons_left = 2
	sim.step(Vector2i.ZERO, false, true, false)
	assert_float(HeartSwinging.hangs_free(sim)).is_less(HeartTable.CALM_LENGTH)
	assert_float(sim.heart.pull(sim)).is_less(wild * 0.3)
	assert_float(sim.heart.rest(sim)).is_equal(HeartRule.REST)


func test_the_broken_heart_leaves_two_halves_that_only_lines_lift() -> void:
	var sim: MineSim = _hauling(NatureTable.FAULTED)
	MineHeart.take(sim)
	assert_bool(sim.carries_heart).is_false()
	assert_int(sim.rigging.lodes.lumps.size()).is_equal(HeartTable.HALVES)
	for lump: RigLodes.Lump in sim.rigging.lodes.lumps:
		assert_int(lump.prize).is_equal(HeartTable.HALF)
	HeartBroken.half_home(sim)
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)
	HeartBroken.half_home(sim)
	assert_int(sim.state).is_equal(MineSim.State.WON)


func test_ore_holds_the_floating_heart_down() -> void:
	var strains: Array[float] = []
	for full: bool in [false, true]:
		var sim: MineSim = _hauling(NatureTable.DROWNED)
		if full:
			sim.cargo[0] = sim.gear.bag_size
		MineHeart.take(sim)
		_haul(sim, 4.0)
		strains.append(sim.tension)
	assert_float(strains[1]).is_less(strains[0] * 0.3)


func test_a_piton_holds_the_floating_heart_once_in_a_few_rows() -> void:
	var sim: MineSim = _hauling(NatureTable.DROWNED)
	MineHeart.take(sim)
	assert_bool(sim.heart is HeartFloating).is_true()
	sim.tension = 0.9
	sim.heart.nail(sim)
	assert_float(sim.tension).is_equal_approx(0.9 - HeartTable.NAIL, 0.001)
	sim.heart.nail(sim)
	assert_float(sim.tension).is_equal_approx(0.9 - HeartTable.NAIL, 0.001)


func test_the_clinging_heart_is_free_where_the_walls_are_dug_away() -> void:
	var tight: MineSim = _hauling(NatureTable.IRON, 20, false)
	var wide: MineSim = _hauling(NatureTable.IRON)
	for sim: MineSim in [tight, wide]:
		MineHeart.take(sim)
	assert_int(HeartClinging.walls(tight)).is_equal(2)
	assert_int(HeartClinging.walls(wide)).is_equal(0)
	assert_float(tight.heart.pull(tight)).is_greater(wide.heart.pull(wide) * 5.0)


func test_the_lava_climbs_after_the_waking_heart_and_a_stick_holds_it() -> void:
	var sim: MineSim = _hauling(NatureTable.BURNING)
	MineHeart.take(sim)
	assert_bool(sim.heart is HeartWaking).is_true()
	_haul(sim, 1.0, false)
	var before: float = sim.heart.lava_row()
	assert_float(before).is_greater(0.0)
	_haul(sim, 1.0, false)
	assert_float(sim.heart.lava_row()).is_less(before)
	sim.heart.blast(sim, sim.cell + Vector2i(0, 1))
	before = sim.heart.lava_row()
	_haul(sim, 1.0, false)
	assert_float(sim.heart.lava_row()).is_equal(before)


func test_the_listening_heart_only_hears_who_moves() -> void:
	var sim: MineSim = _hauling(NatureTable.LIVING)
	MineHeart.take(sim)
	sim.heart.beat(sim)
	assert_float(sim.tension).is_equal(0.0)
	sim.move_left = 3
	sim.heart.beat(sim)
	assert_float(sim.tension).is_greater_equal(HeartTable.CAUGHT * 0.9 * MineHeart.weight(sim))
	assert_int(HeartListening.next_beat(sim)).is_greater(0)


func test_a_save_keeps_the_rule_of_the_heart() -> void:
	for nature: int in [NatureTable.BURNING, NatureTable.DROWNED]:
		var sim: MineSim = _hauling(nature)
		MineHeart.take(sim)
		_haul(sim, 1.0)
		var again: MineSim = MineSnapshot.restore(MineSnapshot.save(sim))
		assert_array(Array(again.gifts)).is_equal(Array(sim.gifts))
		assert_array(again.heart.save()).is_equal(sim.heart.save())


func test_the_bot_waits_for_the_ballast() -> void:
	var sim: MineSim = _hauling(NatureTable.DROWNED)
	var bot: MineBot = MineBot.new()
	assert_bool(HeartCraft.is_ready(bot, sim)).is_false()
	sim.cargo[0] = sim.gear.bag_size
	assert_bool(HeartCraft.is_ready(bot, sim)).is_true()
	bot.knows_hearts = false
	sim.cargo[0] = 0
	assert_bool(HeartCraft.is_ready(bot, sim)).is_true()


func _owner(hearts: Array[int]) -> Profile:
	var profile: Profile = Profile.new()
	profile.hearts = hearts.size()
	for heart: int in hearts:
		profile.record_heart(CableTable.LINE, 0, heart)
	return profile


func test_an_old_save_finds_its_hearts_in_the_great_winch() -> void:
	var old: Profile = _owner([NatureTable.PLAIN, NatureTable.IRON])
	var profile: Profile = Profile.from_dict(old.to_dict())
	assert_array(Array(GreatWinch.gifts(profile))).is_equal([NatureTable.PLAIN, NatureTable.IRON])
	assert_int(GreatWinch.missing(profile).size()).is_equal(5)
	# A heart of a mine with a nature came up before there was a Great Winch.
	assert_bool(GreatWinch.has(_owner([NatureTable.IRON]), NatureTable.PLAIN)).is_true()


func test_one_chart_leads_to_a_heart_that_is_missing() -> void:
	var profile: Profile = _owner([0, 1, 2, 3, 4, 6])
	profile.deepest_layer = 6
	for number: int in 12:
		profile.chart_seed = number * 31
		var natures: Array[int] = []
		for chart: Chart in profile.charts():
			natures.append(chart.nature)
		assert_array(natures).contains([NatureTable.BURNING])


func test_the_whole_map_leads_where_he_wants() -> void:
	var profile: Profile = _owner([0])
	assert_bool(GreatWinch.set_wish(profile, NatureTable.IRON)).is_false()
	profile = _owner([0, HeartTable.Gift.MAP])
	assert_bool(GreatWinch.set_wish(profile, NatureTable.IRON)).is_true()
	assert_int(Profile.from_dict(profile.to_dict()).wish).is_equal(NatureTable.IRON)
	assert_int(GreatWinch.wish(profile)).is_equal(NatureTable.IRON)
	GreatWinch.set_wish(profile, NatureTable.IRON)
	assert_int(profile.wish).is_equal(-1)


func test_both_patents_of_the_ember_hall() -> void:
	var sim: MineSim = _hauling(NatureTable.PLAIN)
	sim.tales.open = true
	var hall: int = PatentRules.BOTH_HALL
	PatentRules.take(sim, PatentTable.of(hall, 0))
	PatentRules.take(sim, PatentTable.of(hall, 1))
	assert_bool(PatentRules.has_both(sim, hall)).is_false()
	sim.gifts.append(HeartTable.Gift.PATENTS)
	PatentRules.take(sim, PatentTable.of(hall, 0))
	assert_bool(PatentRules.has_both(sim, hall)).is_true()
	assert_bool(PatentRules.can_take(sim, hall)).is_false()


func test_another_cable_at_a_winch_below() -> void:
	var profile: Profile = _owner([0])
	profile.cables_owned.append(CableTable.CHAIN)
	var sim: MineSim = _hauling(NatureTable.PLAIN)
	sim.cell = sim.anchor
	MineCable.restring(sim, sim.anchor)
	assert_int(GreatWinch.next_cable(profile, sim)).is_equal(-1)
	sim.gifts.append(HeartTable.Gift.CABLES)
	var before: int = sim.cable
	assert_bool(GreatWinch.change_cable(profile, sim)).is_true()
	assert_int(sim.cable).is_not_equal(before)
	assert_int(sim.gear.cable).is_equal(sim.cable)


func test_the_keeper_gives_one_relic_for_nothing() -> void:
	var sim: MineSim = _hauling(NatureTable.PLAIN)
	sim.gifts.append(HeartTable.Gift.KEEPER)
	sim.cell = sim.anchor
	MineCable.restring(sim, sim.anchor)
	assert_bool(PaidHelp.is_a_gift(sim)).is_true()
	assert_bool(PaidHelp.buy_relic(sim, Profile.new())).is_true()
	sim.offer.clear()
	assert_bool(PaidHelp.is_a_gift(sim)).is_false()
	assert_bool(PaidHelp.buy_relic(sim, Profile.new())).is_false()


func test_an_heirloom_comes_along() -> void:
	var profile: Profile = _owner([0, HeartTable.Gift.HEIRLOOM])
	var last: MineSim = _hauling(NatureTable.PLAIN)
	last.relics = PackedInt32Array([1, 2, 3])
	GreatWinch.close(profile, last)
	var kept: Profile = Profile.from_dict(profile.to_dict())
	assert_array(Array(kept.heirlooms)).is_equal([3, 2])
	var next: MineSim = _hauling(NatureTable.PLAIN)
	GreatWinch.open(kept, next)
	assert_array(Array(next.offer)).is_equal([3, 2])


## The Clinging heart holds on: one cut in every mine does not part the cable.
func test_the_clinging_heart_holds_the_cable_once() -> void:
	var sim: MineSim = _hauling(NatureTable.PLAIN)
	sim.sheath_left = 0
	sim.carries_heart = true
	sim.gifts.append(HeartTable.Gift.GRIP)
	assert_bool(MineCable.cut(sim, sim.cell)).is_false()
	assert_bool(sim.cable_cut).is_false()
	assert_bool(sim.carries_heart).is_true()
	assert_bool(MineCable.cut(sim, sim.cell)).is_true()
	assert_bool(sim.cable_cut).is_true()


## What sat on the cable before the heart hung there lets go as soon as what comes after it.
func test_a_beast_that_held_before_the_hook_holds_no_longer_than_others() -> void:
	var sim: MineSim = _hauling(NatureTable.PLAIN)
	var beast: MineHunter = sim.tales.hunter
	beast.mood = MineHunter.Mood.HOLD
	beast.steps = 9000
	HunterPack.hook(sim)
	assert_int(beast.steps).is_equal(HunterTable.RIDE_HOLD)
	assert_bool(HunterPack.holds(sim)).is_true()


func test_a_lump_right_under_the_winch_is_rolled_home() -> void:
	var sim: MineSim = _hauling(NatureTable.PLAIN, 3)
	var ores: PackedInt32Array = PackedInt32Array()
	ores.resize(Tiles.ORE_COUNT)
	ores[0] = 5
	sim.rigging.lodes.put(sim.cell, ores, 0, 0)
	RigLodes.touch(sim)
	assert_int(sim.rigging.lodes.lumps.size()).is_equal(0)
	assert_int(sim.tally.get("rig_lumps_home", 0)).is_equal(1)
	assert_int(sim.banked).is_greater(0)
