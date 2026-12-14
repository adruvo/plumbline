extends GdUnitTestSuite
## The harder shifts (ShiftTable, MineShift) and the mines everybody gets (WeeklyRules).

const X: int = MineWorld.SHAFT_X
const DAY: int = 86400


func _world() -> MineWorld:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.DIRT)
	return world


func test_every_shift_pays_better_and_has_texts() -> void:
	assert_int(ShiftTable.COUNT).is_equal(9)
	for shift: int in ShiftTable.COUNT:
		assert_float(ShiftTable.pay(shift)).is_equal_approx(1.0 + 0.1 * float(shift), 0.001)
		for key: String in [ShiftTable.name_key(shift), ShiftTable.text_key(shift)]:
			assert_str(tr(key)).is_not_equal(key)
	var plain: Loadout = Loadout.from_levels({}, PackedInt32Array())
	var hard: Loadout = Loadout.from_levels({}, PackedInt32Array(), CableTable.LINE, 3)
	assert_float(hard.value_multiplier).is_greater(plain.value_multiplier)
	assert_str(ShiftTable.start_key(1)).is_equal("GAME_LAYER_3")


func test_shift_1_loose_rock_falls_sooner() -> void:
	var calm: MineSim = MineSim.new(1, {}, _world())
	var loose: MineSim = MineSim.new(1, {}, _world(), CableTable.LINE, 1)
	assert_int(MineShift.wobble_ticks(calm)).is_equal(MineSim.WOBBLE_TICKS)
	assert_int(MineShift.wobble_ticks(loose)).is_equal(MineSim.WOBBLE_TICKS / 2)


func test_shift_2_a_cut_costs_cable_for_good() -> void:
	for shift: int in [1, 2]:
		var world: MineWorld = _world()
		for y: int in 12:
			world.set_tile(X, y, Tiles.EMPTY)
		var sim: MineSim = MineSim.new(1, {"cable": 2}, world, CableTable.LINE, shift)
		var whole: float = MineCable.limit(sim)
		for tick: int in 200:
			sim.step(Vector2i.DOWN, false, false, false)
		sim.cut_cable(Vector2i(X, 3))
		for tick: int in 900:
			sim.step(Vector2i.UP, false, false, false)
			if sim.at_surface() and sim.splice_loss == 0.0:
				break
		assert_bool(sim.cable_cut).is_false()
		var loss: float = ShiftTable.CUT_LOSS if shift == 2 else 0.0
		assert_float(MineCable.limit(sim)).is_equal_approx(whole - loss, 0.01)


func test_shift_2_stops_taking_cable_at_some_point() -> void:
	var sim: MineSim = MineSim.new(1, {"cable": 5}, _world(), CableTable.LINE, 2)
	var whole: float = MineCable.limit(sim)
	for cut: int in 12:
		sim.cable_cut = false
		sim.cut_cable(sim.cell)
	assert_float(sim.cut_loss).is_equal(ShiftTable.CUT_LOSS_MOST)
	assert_float(whole - sim.cut_loss).is_greater(60.0)


func test_shift_3_a_heavy_bag_costs_air() -> void:
	var sim: MineSim = MineSim.new(1, {}, _world(), CableTable.LINE, 3)
	assert_float(MineShift.drain(sim)).is_equal(1.0)
	sim.cargo[0] = sim.gear.bag_size
	assert_float(MineShift.drain(sim)).is_equal(ShiftTable.HEAVY_DRAIN)
	var day: MineSim = MineSim.new(1, {}, _world(), CableTable.LINE, 2)
	day.cargo[0] = day.gear.bag_size
	assert_float(MineShift.drain(day)).is_equal(1.0)


func test_shift_4_a_quake_breaks_thin_ceilings() -> void:
	for shift: int in [3, 4]:
		var world: MineWorld = _world()
		for y: int in 8:
			world.set_tile(X, y, Tiles.EMPTY)
		world.set_tile(X + 3, 3, Tiles.BOULDER)
		world.set_tile(X + 3, 5, Tiles.EMPTY)
		var sim: MineSim = MineSim.new(1, {}, world, CableTable.LINE, shift)
		for tick: int in 200:
			sim.step(Vector2i.DOWN, false, false, false)
		sim.ticks = ShiftTable.QUAKE_TICKS - ShiftTable.QUAKE_WARN - 2
		var seen: Array[int] = []
		for tick: int in ShiftTable.QUAKE_WARN + 10:
			sim.step(Vector2i.ZERO, false, false, false)
			for event: Vector4i in sim.events:
				seen.append(event.x)
		assert_int(seen.count(MineSim.Ev.QUAKE_WARN)).is_equal(1 if shift == 4 else 0)
		assert_int(seen.count(MineSim.Ev.QUAKE)).is_equal(1 if shift == 4 else 0)
		assert_bool(world.is_solid(X + 3, 4)).is_equal(shift == 3)


## The ceiling over a tunnel with cable in it comes down, a plumb cable has nothing to fear.
func test_shift_4_a_quake_drops_the_ceiling_on_the_cable() -> void:
	var world: MineWorld = _world()
	for y: int in 6:
		world.set_tile(X, y, Tiles.EMPTY)
	for x: int in range(X, X + 7):
		world.set_tile(x, 5, Tiles.EMPTY)
	var sim: MineSim = MineSim.new(1, {}, world, CableTable.LINE, ShiftTable.QUAKES)
	for tick: int in 400:
		sim.step(Vector2i.DOWN if sim.cell.y < 5 else Vector2i.RIGHT, false, false, false)
		if sim.cell.x == X + 6 and sim.move_left == 0:
			break
	assert_int(sim.cell.x).is_equal(X + 6)
	sim.ticks = ShiftTable.QUAKE_TICKS - ShiftTable.QUAKE_WARN - 1
	sim.step(Vector2i.ZERO, false, false, false)
	var loose: int = sim.wobbles.size()
	assert_int(loose).is_between(1, MineShift.QUAKE_FALLS)
	for tick: int in ShiftTable.QUAKE_WARN + 120:
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.ZERO, false, false, false)
	assert_bool(sim.cable_cut).is_true()


func test_shift_5_bends_slow_the_winch_twice_as_much() -> void:
	var plain: Loadout = Loadout.from_levels({}, PackedInt32Array(), CableTable.LINE, 4)
	var rusty: Loadout = Loadout.from_levels({}, PackedInt32Array(), CableTable.LINE, 5)
	assert_int(rusty.reel_ticks(0)).is_equal(plain.reel_ticks(0))
	assert_int(rusty.reel_ticks(6)).is_greater(plain.reel_ticks(6))


func test_shift_6_every_dive_wears_the_drum() -> void:
	var world: MineWorld = _world()
	for y: int in 8:
		world.set_tile(X, y, Tiles.EMPTY)
	var sim: MineSim = MineSim.new(1, {}, world, CableTable.LINE, ShiftTable.WORN_DRUM)
	var whole: float = MineCable.limit(sim)
	for dive: int in 2:
		for tick: int in 120:
			sim.step(Vector2i.DOWN, false, false, false)
		for tick: int in 300:
			sim.step(Vector2i.ZERO, true, false, false)
	assert_float(MineCable.limit(sim)).is_equal_approx(whole - 2.0 * ShiftTable.DRUM_LOSS, 0.01)


func test_a_win_opens_the_next_shift() -> void:
	var profile: Profile = Profile.new()
	assert_bool(profile.finish_shift(0)).is_true()
	assert_int(profile.shifts_open).is_equal(1)
	assert_bool(profile.finish_shift(0)).is_false()
	for shift: int in range(1, ShiftTable.LAST):
		assert_bool(profile.finish_shift(shift)).is_true()
	assert_bool(profile.finish_shift(ShiftTable.LAST)).is_false()
	assert_int(profile.shifts_open).is_equal(ShiftTable.LAST)
	profile.shift = 3
	assert_int(Profile.from_dict(profile.to_dict()).shift).is_equal(3)
	assert_int(Profile.from_dict({"shift": 4, "shifts_open": 1}).shift).is_equal(1)


func test_a_deeper_start_must_be_known_and_paid() -> void:
	var profile: Profile = Profile.new()
	profile.money = 5000
	assert_bool(profile.pay_start(0)).is_true()
	assert_bool(profile.pay_start(1)).is_false()
	profile.deepest_layer = 4
	assert_bool(profile.pay_start(2)).is_true()
	assert_int(profile.money).is_equal(5000 - ShiftTable.START_PRICE[2])
	assert_bool(profile.can_start_at(2)).is_false()


func test_the_week_runs_from_monday_to_sunday() -> void:
	# 2026-12-14 is a Monday.
	var monday: int = int(Time.get_unix_time_from_datetime_string("2026-12-14T00:00:00"))
	var week: int = WeeklyRules.week_of(monday)
	assert_int(WeeklyRules.week_of(monday - 1)).is_equal(week - 1)
	assert_int(WeeklyRules.week_of(monday + 7 * DAY - 1)).is_equal(week)
	assert_int(WeeklyRules.week_of(monday + 7 * DAY)).is_equal(week + 1)
	assert_int(WeeklyRules.days_left(monday)).is_equal(7)
	assert_int(WeeklyRules.days_left(monday + 6 * DAY)).is_equal(1)
	assert_str(WeeklyRules.board(week)).is_not_equal(WeeklyRules.board(week + 1))


func test_the_weekly_mine_is_the_same_for_everybody() -> void:
	var a: MineSim = WeeklyRules.start(2971)
	var b: MineSim = WeeklyRules.start(2971)
	var next: MineSim = WeeklyRules.start(2972)
	assert_bool(a.world.tiles == b.world.tiles).is_true()
	assert_bool(a.world.tiles == next.world.tiles).is_false()
	assert_int(a.cable).is_equal(b.cable)
	assert_int(a.cable).is_not_equal(next.cable)
	assert_int(a.shift).is_not_equal(next.shift)
	assert_bool(a.at_base()).is_true()
	assert_int(a.deepest_layer).is_equal(3)
	# The kit has to be good enough for the lock.
	assert_int(Tiles.hit_damage(Tiles.LOCK, a.gear.drill_power)).is_greater(0)


func test_the_daily_mine_ends_at_the_seal() -> void:
	var sim: MineSim = WeeklyRules.start_daily({"year": 2026, "month": 12, "day": 13})
	assert_int(sim.goal_layer).is_equal(3)
	assert_int(sim.shift).is_equal(0)
	assert_str(WeeklyRules.daily_board("2026-12-13")).is_equal("daily_seed_2026-12-13")


func test_deep_modes_belong_to_the_full_game() -> void:
	assert_bool(DemoRules.deep_modes_allowed(false)).is_false()
	assert_bool(DemoRules.deep_modes_allowed(true)).is_true()
	assert_int(DemoRules.goal_layer(false, false)).is_equal(3)
	assert_int(DemoRules.goal_layer(true, false)).is_equal(DemoRules.LAST_LAYER)
