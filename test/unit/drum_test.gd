extends GdUnitTestSuite
## The Old Drum and what is different in the rounds of the endless mine: DrumRules, DrumGenerator,
## TwistTable and TwistRules.

const X: int = MineWorld.SHAFT_X


func _owner(hearts: int) -> Profile:
	var profile: Profile = Profile.new()
	profile.hearts = mini(hearts, 1)
	profile.deepest_layer = 6
	profile.first_dives = TaleTable.OPENINGS
	for heart: int in hearts:
		profile.record_heart(CableTable.LINE, 0, heart)
	return profile


## An endless mine whose rock is plain, at the winch of the Ember Hall, with this twist.
func _round(twist: int, kit: Dictionary = {"cable": 5, "bag": 2, "dynamite": 2}) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.BASALT)
	var winch: Vector2i = MineWorld.STATION
	for y: int in range(winch.y, winch.y + 30):
		world.set_tile(X, y, Tiles.EMPTY)
	var sim: MineSim = MineSim.new(1, kit, world)
	sim.goal_layer = DemoRules.ENDLESS
	sim.begin_at_station(1)
	if twist > 0:
		TwistRules.take(sim, twist)
	return sim


func _down(sim: MineSim, rows: int) -> void:
	for tick: int in rows * 40:
		if sim.cell.y >= sim.anchor.y + rows and sim.move_left == 0:
			return
		sim.step(Vector2i.DOWN, false, false, false)


func test_the_drum_waits_for_all_seven_hearts() -> void:
	var profile: Profile = _owner(HeartTable.COUNT - 1)
	assert_bool(profile.can_start_at(ShiftTable.START_DRUM)).is_false()
	profile = _owner(HeartTable.COUNT)
	assert_bool(profile.can_start_at(ShiftTable.START_DRUM)).is_true()
	assert_int(NextGoal.after(profile, NextGoal.After.MINE).kind).is_equal(NextGoal.Kind.DRUM)
	profile.drums = 1
	assert_int(NextGoal.after(profile, NextGoal.After.MINE).kind).is_not_equal(NextGoal.Kind.DRUM)
	assert_int(Profile.from_dict(profile.to_dict()).drums).is_equal(1)
	assert_bool(GreatWinch.hooks(profile).has(HeartTable.COUNT)).is_true()


func test_its_walls_are_cable_with_a_band_of_every_layer() -> void:
	var sim: MineSim = DrumRules.start(_owner(HeartTable.COUNT), 7)
	assert_bool(DrumRules.is_here(sim)).is_true()
	assert_object(sim.anchor).is_equal(MineWorld.HEART_STATION)
	var world: MineWorld = sim.world
	assert_int(world.count_of(Tiles.WOUND)).is_greater(300)
	for band: PackedInt32Array in DrumGenerator.bands:
		var found: int = 0
		for y: int in range(MineWorld.LIVING_ROW, MineWorld.HEART_ROW):
			for x: int in MineWorld.WIDTH:
				found += 1 if world.tile(x, y) == band[0] else 0
		assert_int(found).is_greater(5)
	# The same seed is the same mine, also out of a save.
	var again: MineWorld = MineWorld.generate_drum(7)
	assert_int(again.count_of(Tiles.WOUND)).is_equal(
		MineWorld.generate_drum(7).count_of(Tiles.WOUND)
	)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(MineSnapshot.save(sim)))
	var copy: MineSim = MineSnapshot.restore(saved)
	assert_bool(DrumRules.is_here(copy)).is_true()


func test_a_cut_turn_unwinds_and_is_cable() -> void:
	var sim: MineSim = _round(-1)
	for x: int in range(X - 4, X + 5):
		sim.world.set_tile(x, MineWorld.STATION.y + 5, Tiles.WOUND)
	var before: float = MineCable.limit(sim)
	sim.break_tile(Vector2i(X, MineWorld.STATION.y + 5), true)
	assert_float(MineCable.limit(sim)).is_equal_approx(before + DrumRules.CABLE, 0.001)
	assert_int(sim.world.count_of(Tiles.WOUND)).is_equal(8 - DrumRules.TURN * 2)
	# What a rock or a stick breaks is nobody's.
	sim.break_tile(Vector2i(X + 4, MineWorld.STATION.y + 5), false)
	assert_float(MineCable.limit(sim)).is_equal_approx(before + DrumRules.CABLE, 0.001)


func test_its_heart_is_one_after_the_other_on_the_way_up() -> void:
	var sim: MineSim = DrumRules.start(_owner(HeartTable.COUNT), 7)
	sim.cell = sim.heart_home
	MineHeart.take(sim)
	var seen: PackedInt32Array = PackedInt32Array()
	for up: int in DrumRules.HEARTS.size():
		sim.cell = sim.heart_home - Vector2i(0, up * DrumRules.ROWS)
		DrumRules.turn(sim)
		DrumRules.turn(sim)
		seen.append(MineHeart.kind(sim))
	assert_array(Array(seen)).is_equal(Array(DrumRules.HEARTS))
	assert_int(sim.tally["drum_turns"]).is_equal(seen.size())
	assert_bool(sim.heart is HeartFloating).is_true()


func test_a_round_lays_out_two_and_never_the_last_one() -> void:
	var sim: MineSim = EndlessRules.start(5, {}, CableTable.LINE)
	assert_int(sim.offer.size()).is_equal(2)
	for number: int in 6:
		var twist: int = sim.offer[0]
		assert_bool(TwistTable.is_valid(twist)).is_true()
		sim.step(Vector2i.ZERO, false, false, false)
		assert_int(TwistRules.taken(sim)).is_equal(twist)
		sim = EndlessRules.next(sim)
		assert_int(TwistRules.taken(sim)).is_equal(-1)
		assert_bool(sim.offer.has(twist)).is_false()
		assert_float(sim.cut_loss).is_equal(0.0)
	sim.tally[DrumRules.UP] = 1
	assert_int(EndlessRules.next(sim).offer.size()).is_equal(3)


func test_every_twist_has_its_words_and_a_picture() -> void:
	for twist: int in range(TwistTable.FIRST, TwistTable.FIRST + TwistTable.COUNT):
		assert_bool(RelicTable.is_valid(twist)).is_true()
		assert_bool(RelicTable.is_found(twist)).is_false()
		for key: String in [RelicTable.name_key(twist), RelicTable.text_key(twist)]:
			assert_str(TranslationServer.translate(key)).is_not_equal(key)
	assert_int(Emblem.TWISTS.size()).is_equal(TwistTable.COUNT)


func test_air_from_below_is_for_who_goes_down() -> void:
	var sim: MineSim = _round(TwistTable.DEEPAIR)
	assert_float(sim.air_fraction()).is_less_equal(TwistTable.HALF_TANK)
	var plain: MineSim = _round(-1)
	plain.air = sim.air
	for one: MineSim in [sim, plain]:
		one.step(Vector2i.ZERO, false, false, false)
		_down(one, 12)
	assert_float(sim.air).is_greater(plain.air - float(plain.gear.air_ticks) * 0.4)
	var before: float = sim.air
	for tick: int in 120:
		sim.step(Vector2i.UP, false, false, false)
	assert_float(sim.air).is_less(before)


func test_the_counterweight_pulls_only_with_ore() -> void:
	var sim: MineSim = _round(TwistTable.COUNTERWEIGHT)
	_down(sim, 8)
	var low: int = sim.cell.y
	for tick: int in 60:
		sim.step(Vector2i.ZERO, true, false, false)
	assert_int(sim.cell.y).is_equal(low)
	sim.cargo[0] = sim.gear.bag_size
	for tick: int in 60:
		sim.step(Vector2i.ZERO, true, false, false)
	assert_int(sim.cell.y).is_less(low)


func test_pitons_are_lamps_when_his_is_out() -> void:
	var sim: MineSim = _round(TwistTable.NIGHT, {"cable": 5, "lamp": 3})
	assert_float(sim.gear.lamp_radius).is_less(3.0)
	_down(sim, 6)
	sim.step(Vector2i.ZERO, false, true, false)
	assert_int(sim.rope.piton_count()).is_equal(1)
	var pinned: Vector2i = sim.cell
	_down(sim, 14)
	assert_int(sim.light.light_at(pinned.x, pinned.y)).is_greater(100)
	assert_int(sim.light.light_at(X, pinned.y - 5)).is_equal(0)


func test_the_other_twists_change_what_he_does() -> void:
	var plain: MineSim = _round(-1)
	var thin: MineSim = _round(TwistTable.THREAD)
	assert_float(thin.gear.cable_length).is_greater(plain.gear.cable_length * 1.3)
	assert_int(thin.gear.brittle).is_equal(4)
	var powder: MineSim = _round(TwistTable.POWDER, {"drill": 4, "dynamite": 1, "cable": 5})
	assert_int(powder.gear.drill_power).is_less(plain.gear.drill_power + 5)
	_down(powder, 3)
	powder.dynamite_left = 0
	for tick: int in TwistTable.STICK + 1:
		powder.step(Vector2i.ZERO, false, false, false)
	assert_int(powder.dynamite_left).is_equal(1)
	assert_bool(TwistRules.comes_in_pairs(_round(TwistTable.PAIR))).is_true()
	var pair: MineSim = _round(TwistTable.PAIR)
	TwistRules.trophy(pair)
	assert_int(pair.tales.purse).is_equal(TwistTable.TROPHY)


func test_the_roof_spares_a_plumb_cable() -> void:
	var fallen: Array[int] = []
	for aside: int in [0, 6]:
		var sim: MineSim = _round(TwistTable.ROOF)
		_down(sim, 10)
		for x: int in range(X, X + aside + 1):
			sim.world.set_tile(x, sim.cell.y, Tiles.EMPTY)
		for tick: int in aside * 40:
			sim.step(Vector2i.RIGHT, false, false, false)
		for tick: int in TwistTable.FALLS:
			sim.air = sim.gear.air_ticks
			sim.step(Vector2i.ZERO, false, false, false)
		fallen.append(sim.world.changes)
	assert_int(fallen[1]).is_greater(fallen[0])
