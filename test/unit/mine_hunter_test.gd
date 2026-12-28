extends GdUnitTestSuite
## The beasts that read the cable: MineHunter, HunterHabit with HuntMole, HuntEel, HuntSalamander,
## HuntCrab and HuntWarden, HunterTable, HunterPack and the CableHold they take hold with.

const X: int = MineWorld.SHAFT_X
const ROW: int = 24


## A miner on a cable in a shaft through plain rock, and one of them asleep a few tiles away.
func _mine(kind: int, gap: Vector2i = Vector2i(5, -4), row: int = ROW) -> MineSim:
	var sim: MineSim = MineSim.new(4, {"cable": 5}, null, CableTable.LINE)
	sim.water.clear()
	sim.items.clear()
	sim.rooms.clear()
	for y: int in row + 12:
		for x: int in range(X - 9, X + 10):
			sim.world.set_tile(x, y, Tiles.DIRT if x != X or y > row else Tiles.EMPTY)
	_down(sim, row)
	sim.tales.open = true
	var hunter: MineHunter = sim.tales.hunter
	hunter.sleep_at(sim.cell + gap, kind, maxi(kind, 1))
	hunter.quiet = 1
	return sim


func _down(sim: MineSim, row: int) -> void:
	for tick: int in 4000:
		if sim.cell.y == row and sim.move_left == 0:
			break
		sim.air = 3000.0
		sim.step(Vector2i.DOWN if sim.cell.y < row else Vector2i.ZERO, false, false, false)


func _step(sim: MineSim, loud: bool, reel: bool = false) -> PackedInt32Array:
	if loud:
		sim.dig_cooldown = MineSim.HIT_TICKS
	sim.air = 3000.0
	sim.step(Vector2i.ZERO, reel, false, false)
	var signs: PackedInt32Array = PackedInt32Array()
	for event: Vector4i in sim.events:
		if event.x == MineSim.Ev.HUNTER:
			signs.append(MineHunter.sign_of(event.w))
	return signs


## Runs until this sign comes. False when it never does.
func _until(sim: MineSim, sign: int, loud: bool = true, ticks: int = 2500) -> bool:
	for tick: int in ticks:
		if _step(sim, loud).has(sign):
			return true
	return false


func test_it_sleeps_until_it_hears_the_drill_and_forgets_who_stands_still() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.MOLE, Vector2i(7, -5))
	for tick: int in 60:
		assert_array(Array(_step(sim, false))).is_empty()
	assert_bool(_until(sim, MineHunter.Sign.WAKE)).is_true()
	assert_int(sim.tales.hunter.mood).is_equal(MineHunter.Mood.SEEK)
	assert_bool(_until(sim, MineHunter.Sign.CALM, false)).is_true()
	assert_int(sim.tales.hunter.mood).is_equal(MineHunter.Mood.SLEEP)
	assert_bool(sim.tally.has("still_mole")).is_true()


func test_the_mole_digs_a_tunnel_and_hauls_the_cable_into_it() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.MOLE)
	var before: float = sim.rope.length()
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	assert_int(sim.tally["mole_dug"]).is_greater(1)
	assert_int(CableHold.held(sim.rope)).is_greater(0)
	for tick: int in 200:
		_step(sim, true)
	assert_float(sim.rope.length()).is_greater(before + 3.0)
	assert_int(sim.rope.corner_count()).is_greater(0)
	# The winch brings him to the place it holds: it lets go, and he comes home.
	for tick: int in 6000:
		if sim.at_base():
			break
		_step(sim, false, true)
	assert_bool(sim.at_base()).is_true()
	assert_bool(sim.tally.has("beat_mole_reached")).is_true()
	assert_int(sim.rope.kinds.count(CableRope.HELD)).is_equal(0)


func test_a_piton_leaves_the_mole_nothing_to_haul() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.MOLE)
	sim.pitons_left = 1
	sim.step(Vector2i.ZERO, false, true, false)
	assert_int(sim.rope.piton_count()).is_equal(1)
	assert_array(CableHold.free_cells(sim)).is_empty()
	assert_bool(_until(sim, MineHunter.Sign.BITE, true, 900)).is_false()


func test_what_is_let_go_hangs_as_if_nothing_had_been() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.MOLE)
	var before: PackedVector2Array = sim.rope.polyline()
	for x: int in range(X, X + 6):
		sim.world.set_tile(x, 18, Tiles.EMPTY)
	assert_bool(CableHold.hook(sim, Vector2i(X, 18))).is_true()
	assert_bool(CableHold.hook(sim, Vector2i(X, 16))).is_false()
	for x: int in range(X + 1, X + 5):
		assert_bool(CableHold.haul(sim, Vector2i(x, 18))).is_true()
	assert_bool(CableHold.haul(sim, Vector2i(X + 5, 17))).is_false()
	assert_int(sim.rope.corner_count()).is_greater(2)
	CableHold.release(sim)
	assert_array(Array(sim.rope.polyline())).is_equal(Array(before))


func _flood(sim: MineSim) -> void:
	for y: int in range(ROW - 8, ROW - 4):
		for x: int in range(X - 3, X + 4):
			if x != X:
				sim.world.set_tile(x, y, Tiles.EMPTY)
			sim.water[MineWorld.index(x, y)] = 1
	sim.world.set_tile(X, ROW - 4, Tiles.DIRT)


## A pool the cable hangs through: its floor is shut round the cable.
func _pool() -> MineSim:
	var sim: MineSim = _mine(HunterTable.Kind.EEL, Vector2i(-2, -6))
	_flood(sim)
	return sim


func test_the_eel_winds_up_slack_and_three_tiles_of_winch_tear_it_off() -> void:
	var sim: MineSim = _pool()
	var before: float = sim.cable_left()
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	for tick: int in 120:
		_step(sim, true)
	assert_float(sim.cable_left()).is_less(before - 2.0)
	sim.world.set_tile(X, ROW - 4, Tiles.EMPTY)
	for tick: int in 600:
		if _step(sim, false, true).has(MineHunter.Sign.FENDED):
			break
	assert_bool(sim.tally.has("beat_eel_winch")).is_true()
	assert_float(HunterPack.keeps(sim)).is_equal(0.0)


func test_the_eel_feels_who_is_in_its_water() -> void:
	var sim: MineSim = _pool()
	assert_bool(_until(sim, MineHunter.Sign.BITE, false)).is_true()


func test_the_eel_dies_when_its_water_is_gone() -> void:
	var sim: MineSim = _pool()
	assert_bool(_until(sim, MineHunter.Sign.WAKE)).is_true()
	sim.water.clear()
	assert_bool(_until(sim, MineHunter.Sign.SLAIN)).is_true()
	assert_bool(sim.tally.has("beat_eel_dry")).is_true()


func test_the_salamander_runs_down_and_does_not_cross_iron() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.SALAMANDER)
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	assert_bool(_until(sim, MineHunter.Sign.GONE)).is_true()
	assert_float(sim.heat).is_greater(0.3)
	assert_bool(sim.tally.has("beat_salamander_fed")).is_true()
	sim = _mine(HunterTable.Kind.SALAMANDER)
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	sim.pitons_left = 1
	sim.step(Vector2i.ZERO, false, true, false)
	assert_bool(_until(sim, MineHunter.Sign.FENDED, false)).is_true()
	assert_bool(sim.tally.has("beat_salamander_piton")).is_true()


func test_water_puts_the_salamander_out_and_obsidian_melts() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.SALAMANDER)
	sim.world.set_tile(X - 1, ROW - 3, Tiles.OBSIDIAN)
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	sim.world.set_tile(X + 1, ROW - 1, Tiles.EMPTY)
	sim.water[MineWorld.index(X, ROW)] = 1
	sim.water[MineWorld.index(X, ROW - 1)] = 1
	sim.water[MineWorld.index(X, ROW - 2)] = 1
	assert_bool(_until(sim, MineHunter.Sign.SLAIN)).is_true()
	assert_bool(sim.tally.has("beat_salamander_water")).is_true()
	assert_bool(sim.world.is_solid(X - 1, ROW - 3)).is_false()


## Down the shaft and round a corner, so there is a bend to sit on.
func _bent(kind: int) -> MineSim:
	var sim: MineSim = _mine(kind, Vector2i(-2, -4))
	for x: int in range(X, X + 6):
		sim.world.set_tile(x, ROW, Tiles.EMPTY)
	for tick: int in 400:
		sim.air = 3000.0
		if sim.cell.x < X + 5:
			sim.step(Vector2i.RIGHT, false, false, false)
	assert_int(sim.rope.corner_count()).is_equal(1)
	return sim


func test_the_crab_needs_a_bend_and_carries_what_hangs_under_it() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.CRAB)
	assert_bool(_until(sim, MineHunter.Sign.LUNGE, true, 900)).is_false()
	sim = _bent(HunterTable.Kind.CRAB)
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	assert_int(sim.rope.kinds.count(CableRope.GRIPPED)).is_equal(1)
	assert_int(sim.rope.corner_count()).is_equal(0)
	assert_float(HunterPack.slow(sim)).is_equal(HuntCrab.SLOW)
	# The rock under the bend is gone, the bend stays.
	for y: int in range(ROW - 6, ROW):
		for x: int in range(X + 1, X + 5):
			sim.world.set_tile(x, y, Tiles.EMPTY)
	sim.rope.relax()
	assert_int(sim.rope.points.size()).is_equal(2)
	# A tone only shakes it loose.
	assert_bool(sim.tales.hunter.hear(sim, sim.tales.hunter.at, 3.0)).is_true()
	sim.rope.relax()
	assert_int(sim.rope.kinds.count(CableRope.GRIPPED)).is_equal(0)
	assert_int(sim.tales.hunter.mood).is_equal(MineHunter.Mood.SEEK)
	assert_bool(sim.tally.has("beat_crab_tone")).is_false()


func test_the_winch_tears_the_crab_off_the_bend() -> void:
	var sim: MineSim = _bent(HunterTable.Kind.CRAB)
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	for tick: int in 900:
		if sim.tally.has("beat_crab_winch"):
			break
		sim.step(Vector2i.ZERO, true, false, false)
	assert_bool(sim.tally.has("beat_crab_winch")).is_true()
	assert_int(sim.rope.kinds.count(CableRope.GRIPPED)).is_equal(0)


func test_the_warden_makes_room_for_who_comes_up_at_it() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.WARDEN)
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	for tick: int in 3000:
		if sim.tales.hunter.mood != MineHunter.Mood.HOLD:
			break
		sim.air = float(sim.gear.air_ticks)
		sim.step(Vector2i.ZERO, sim.tales.hunter.gap_to(sim.cell) < 9, false, false)
	assert_bool(sim.tally.has("beat_warden_winch")).is_true()


func test_who_follows_a_rattle_does_not_run_to_the_top_of_the_cable() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.WARDEN)
	var hunter: MineHunter = sim.tales.hunter
	hunter.be_called(sim.cell + Vector2i(4, 6))
	for tick: int in 300:
		_step(sim, true)
		assert_int(hunter.mood).is_not_equal(MineHunter.Mood.HOLD)


func test_the_bot_knows_an_answer_to_what_holds() -> void:
	var sim: MineSim = _bent(HunterTable.Kind.CRAB)
	assert_bool(FoeCraft.calls_for_a_tone(sim)).is_false()
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	# The winch has it off, the hammer would only shake it.
	assert_bool(FoeCraft.calls_for_a_tone(sim)).is_false()
	assert_bool(FoeCraft.pulls_free(MineBot.new(), sim)).is_true()
	sim = _mine(HunterTable.Kind.MOLE)
	sim.pitons_left = 3
	assert_bool(_until(sim, MineHunter.Sign.WAKE)).is_true()
	assert_bool(FoeCraft.calls_for_iron(sim)).is_true()


func test_each_has_a_voice_of_its_own() -> void:
	var sounds: Dictionary = HunterSounds.layers()
	for kind: int in range(1, HunterTable.COUNT + 1):
		assert_bool(sounds.has(StringName("wake_%s" % HunterTable.id_of(kind)))).is_true()
		assert_bool(sounds.has(StringName("work_%s" % HunterTable.id_of(kind)))).is_true()


func test_they_take_hold_where_he_can_see_them() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.MOLE, Vector2i(5, -12))
	var hunter: MineHunter = sim.tales.hunter
	var goal: Vector2i = hunter.habit.goal(sim, hunter)
	assert_int(sim.cell.y - goal.y).is_between(2, HuntMole.PART.y)
	# The salamander comes from farther up: there has to be time to do something about it.
	hunter.sleep_at(sim.cell + Vector2i(3, 0), HunterTable.Kind.SALAMANDER, 3)
	goal = hunter.habit.goal(sim, hunter)
	assert_int(sim.cell.y - goal.y).is_greater_equal(HuntSalamander.HIGH.x)


func _stitch(sim: MineSim) -> Vector2i:
	for key: int in sim.tales.stitches:
		return MineWorld.cell_of(key)
	return MineHunter.NOWHERE


func test_the_warden_sews_the_way_home_and_each_stitch_costs_time() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.WARDEN)
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	assert_bool(HunterPack.sews(sim)).is_true()
	for tick: int in 400:
		_step(sim, false)
	var sewn: int = sim.tales.stitches.size()
	assert_int(sewn).is_greater(2)
	var cell: Vector2i = _stitch(sim)
	assert_int(HuntWarden.tear(sim, cell)).is_equal(HuntWarden.TEAR_TICKS)
	assert_int(HuntWarden.tear(sim, cell)).is_equal(0)
	cell = _stitch(sim)
	HunterPack.hear(sim, cell, 0.5)
	assert_int(sim.tales.stitches.size()).is_equal(sewn - 2)


func test_whoever_drills_at_it_drives_it_off() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.MOLE, Vector2i(1, 0))
	var hunter: MineHunter = sim.tales.hunter
	hunter.mood = MineHunter.Mood.LUNGE
	hunter.left = 50
	assert_bool(HunterPack.fend(sim, sim.cell + Vector2i(0, 7))).is_false()
	sim.dig_cooldown = 0
	assert_bool(HunterPack.fend(sim, hunter.at)).is_true()
	assert_int(hunter.mood).is_equal(MineHunter.Mood.FLEE)
	assert_bool(sim.tally.has("beat_mole_drill")).is_true()


func test_a_blast_finishes_it_and_its_hoard_stays() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.CRAB)
	var at: Vector2i = sim.tales.hunter.at
	sim.events.clear()
	sim.emit(MineSim.Ev.BOOM, at + Vector2i(1, 1))
	sim.tales.hunter.update(sim)
	assert_int(sim.tales.hunter.mood).is_equal(MineHunter.Mood.NONE)
	assert_bool(sim.drops.has(MineWorld.index(at.x, at.y))).is_true()


func _hold(sim: MineSim, beast: MineHunter, kind: int, at: Vector2i) -> void:
	beast.sleep_at(at, kind, 4)
	beast.mood = MineHunter.Mood.HOLD
	beast.steps = 900
	beast.heard = sim.cell


func test_they_do_not_love_each_other() -> void:
	var sim: MineSim = _bent(HunterTable.Kind.CRAB)
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	var crab: MineHunter = sim.tales.hunter
	var rival: MineHunter = sim.tales.rival
	_hold(sim, rival, HunterTable.Kind.WARDEN, crab.at)
	_step(sim, true)
	assert_float(HunterPack.slow(sim)).is_equal(1.0)
	assert_bool(sim.tally.has("pair_warden_crab")).is_true()
	assert_int(sim.rope.corner_count()).is_equal(0)
	rival.leave(sim)
	_hold(sim, rival, HunterTable.Kind.SALAMANDER, crab.at)
	_step(sim, true)
	assert_int(crab.mood).is_equal(MineHunter.Mood.FLEE)
	assert_int(rival.mood).is_equal(MineHunter.Mood.FLEE)
	assert_int(sim.rope.kinds.count(CableRope.GRIPPED)).is_equal(0)


func test_what_holds_the_cable_strains_the_heart() -> void:
	var sim: MineSim = _bent(HunterTable.Kind.CRAB)
	var before: float = HunterPack.strain(sim)
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	assert_float(before).is_equal(0.0)
	assert_float(HunterPack.strain(sim)).is_equal(HunterTable.STRAIN)
	# The winch rests, but it pulls on: the cable recovers only a part until it lets go.
	sim.carries_heart = true
	sim.tension = 0.6
	MineHeart.update(sim)
	var held: float = 0.6 - sim.tension
	assert_float(held).is_greater(0.0)
	sim.tales.hunter.leave(sim)
	sim.tension = 0.6
	MineHeart.update(sim)
	assert_float(held).is_equal_approx((0.6 - sim.tension) * MineHeart.HELD_REST, 0.0001)


func test_something_comes_for_the_heart_and_the_deep_has_them_all() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.MOLE)
	sim.tales.hunter.leave(sim)
	MineHeart.take(sim)
	for tick: int in HunterPack.RIDE_TICKS + 1:
		_step(sim, false)
	assert_int(sim.tally.get("ride_beasts", 0)).is_greater(0)
	var kinds: Dictionary[int, bool] = {}
	for number: int in 60:
		sim = _mine(HunterTable.Kind.MOLE)
		sim.tales.hunter.leave(sim)
		sim.tales.deeper = true
		for tale: int in TaleTable.COUNT:
			sim.tales.known.append(tale)
		HunterPack.deal(sim, 5, SimRng.new(number))
		for beast: MineHunter in HunterPack.both(sim):
			if beast.is_about():
				kinds[beast.kind] = true
	assert_int(kinds.size()).is_greater(3)


func test_what_it_can_push_through() -> void:
	var sim: MineSim = _mine(1)
	assert_bool(MineHunter.passes(sim, Vector2i(X + 2, ROW))).is_true()
	sim.world.set_tile(X + 2, ROW, Tiles.TIMBER)
	assert_bool(MineHunter.passes(sim, Vector2i(X + 2, ROW))).is_false()
	assert_bool(MineHunter.passes(sim, Vector2i(0, ROW))).is_false()
	sim.water[MineWorld.index(X + 3, ROW)] = 1
	assert_bool(MineHunter.passes(sim, Vector2i(X + 3, ROW))).is_false()


func test_a_saved_one_sleeps_and_a_broken_save_has_none() -> void:
	var sim: MineSim = _mine(3)
	_until(sim, MineHunter.Sign.WAKE)
	var again: MineHunter = MineHunter.new()
	again.restore(sim.tales.hunter.save())
	assert_int(again.kind).is_equal(3)
	assert_bool(again.habit is HuntSalamander).is_true()
	assert_int(again.mood).is_equal(MineHunter.Mood.SLEEP)
	again.restore({"kind": 9, "mood": 77, "x": -4, "y": 3})
	assert_int(again.mood).is_equal(MineHunter.Mood.NONE)
	# One from before 0.21.0 knew only its layer.
	again.restore({"kind": 2, "mood": 1, "x": 9, "y": 30})
	assert_int(again.layer).is_equal(2)


func test_a_mine_that_was_left_while_one_held_the_cable_goes_on_without_it() -> void:
	var sim: MineSim = _mine(HunterTable.Kind.MOLE)
	assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
	var data: Dictionary = MineSnapshot.save(sim)
	var again: MineSim = MineSnapshot.restore(data)
	assert_object(again).is_not_null()
	assert_int(CableHold.held(again.rope)).is_equal(-1)
	assert_int(again.tales.hunter.mood).is_equal(MineHunter.Mood.SLEEP)


func test_every_habit_has_a_kind_and_a_name() -> void:
	var seen: Array[Script] = []
	for kind: int in range(1, HunterTable.COUNT + 1):
		var habit: HunterHabit = HunterHabit.of(kind)
		assert_bool(seen.has(habit.get_script())).is_false()
		seen.append(habit.get_script())
		assert_float(habit.slows()).is_greater_equal(1.0)
		assert_float(habit.keeps()).is_equal(0.0)
	assert_str(HunterTable.id_of(5)).is_equal("warden")
