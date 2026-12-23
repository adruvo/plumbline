extends GdUnitTestSuite
## What lives in the rock and hears the drill: MineHunter.

const X: int = MineWorld.SHAFT_X
const ROW: int = 12


## A miner on a cable in the shaft, and one of them asleep a few tiles away.
func _mine(kind: int, gap: Vector2i = Vector2i(5, 0)) -> MineSim:
	var sim: MineSim = MineSim.new(4, {"cable": 3}, null, CableTable.LINE)
	for y: int in ROW + 1:
		sim.world.set_tile(X, y, Tiles.EMPTY)
	for x: int in range(X + 1, X + 9):
		for y: int in range(ROW - 6, ROW + 4):
			sim.world.set_tile(x, y, Tiles.DIRT)
	for tick: int in 2000:
		if sim.cell.y == ROW and sim.move_left == 0:
			break
		sim.step(Vector2i.DOWN if sim.cell.y < ROW else Vector2i.ZERO, false, false, false)
	sim.tales.open = true
	var hunter: MineHunter = sim.tales.hunter
	hunter.kind = kind
	hunter.mood = MineHunter.Mood.SLEEP
	hunter.at = sim.cell + gap
	hunter.from = hunter.at
	hunter.quiet = 1
	return sim


func _step(sim: MineSim, loud: bool) -> PackedInt32Array:
	if loud:
		sim.dig_cooldown = MineSim.HIT_TICKS
	sim.step(Vector2i.ZERO, false, false, false)
	var signs: PackedInt32Array = PackedInt32Array()
	for event: Vector4i in sim.events:
		if event.x == MineSim.Ev.HUNTER:
			signs.append(event.w)
	return signs


## Runs until this sign comes. False when it never does.
func _until(sim: MineSim, sign: int, loud: bool = true) -> bool:
	for tick: int in 1500:
		sim.air = float(sim.gear.air_ticks)
		if _step(sim, loud).has(sign):
			return true
	return false


func test_it_sleeps_until_it_hears_the_drill_and_forgets_who_stands_still() -> void:
	var sim: MineSim = _mine(1, Vector2i(7, -5))
	for tick: int in 60:
		assert_array(Array(_step(sim, false))).is_empty()
	assert_bool(_until(sim, MineHunter.Sign.WAKE)).is_true()
	assert_int(sim.tales.hunter.mood).is_equal(MineHunter.Mood.SEEK)
	assert_bool(_until(sim, MineHunter.Sign.CALM, false)).is_true()
	assert_int(sim.tales.hunter.mood).is_equal(MineHunter.Mood.SLEEP)


func test_each_of_them_takes_something_else() -> void:
	for kind: int in range(1, MineHunter.LAYERS + 1):
		var sim: MineSim = _mine(kind)
		sim.cargo[0] = 5
		assert_bool(_until(sim, MineHunter.Sign.LUNGE)).is_true()
		sim.air = float(sim.gear.air_ticks)
		assert_bool(_until(sim, MineHunter.Sign.BITE)).is_true()
		match sim.tales.hunter.bite():
			MineHunter.Bite.ORE:
				assert_int(sim.cargo[0]).is_equal(5 - MineHunter.ORE_TAKEN)
			MineHunter.Bite.CABLE:
				assert_float(sim.splice_loss).is_equal(MineHunter.CABLE_TAKEN)
			MineHunter.Bite.HEAT:
				assert_float(sim.heat).is_greater(0.2)
			MineHunter.Bite.CLAMP:
				assert_float(TaleRules.slow(sim)).is_greater(1.0)
			MineHunter.Bite.AIR:
				assert_float(sim.air_fraction()).is_less(0.9)
		assert_int(sim.state).is_equal(MineSim.State.PLAYING)


func test_a_drill_in_its_face_drives_it_away() -> void:
	var sim: MineSim = _mine(1)
	assert_bool(_until(sim, MineHunter.Sign.LUNGE)).is_true()
	var hunter: MineHunter = sim.tales.hunter
	sim.dig_cooldown = 0
	assert_bool(hunter.fend(sim, sim.cell + Vector2i(0, 7))).is_false()
	assert_bool(hunter.fend(sim, hunter.at)).is_true()
	assert_int(hunter.mood).is_equal(MineHunter.Mood.FLEE)
	assert_int(sim.cargo_count()).is_equal(1)
	assert_int(sim.tally["fended"]).is_equal(1)


func test_a_blast_finishes_it_and_leaves_what_it_hoarded() -> void:
	var sim: MineSim = _mine(2, Vector2i(3, 0))
	var at: Vector2i = sim.tales.hunter.at
	sim.bombs.append(Vector3i(at.x, at.y, 1))
	var signs: PackedInt32Array = PackedInt32Array()
	for tick: int in 4:
		signs.append_array(_step(sim, false))
	assert_bool(signs.has(MineHunter.Sign.SLAIN)).is_true()
	assert_int(sim.tales.hunter.mood).is_equal(MineHunter.Mood.NONE)


func test_it_shuns_wood_water_and_the_edge_of_the_mine() -> void:
	var sim: MineSim = _mine(1)
	assert_bool(MineHunter.passes(sim, Vector2i(X + 2, ROW))).is_true()
	sim.world.set_tile(X + 2, ROW, Tiles.TIMBER)
	assert_bool(MineHunter.passes(sim, Vector2i(X + 2, ROW))).is_false()
	assert_bool(MineHunter.passes(sim, Vector2i(0, ROW))).is_false()
	sim.water[MineWorld.index(X + 3, ROW)] = 1
	assert_bool(MineHunter.passes(sim, Vector2i(X + 3, ROW))).is_false()


func test_it_is_saved_asleep_and_glides_between_two_tiles() -> void:
	var sim: MineSim = _mine(3)
	_until(sim, MineHunter.Sign.WAKE)
	var again: MineHunter = MineHunter.new()
	again.restore(sim.tales.hunter.save())
	assert_int(again.kind).is_equal(3)
	assert_int(again.mood).is_equal(MineHunter.Mood.SLEEP)
	again.from = again.at + Vector2i.LEFT
	again.total = 10
	again.left = 5
	assert_float(again.place(0.0).x).is_equal_approx(float(again.at.x), 0.001)
	again.restore({"kind": 9, "mood": 3, "x": -4})
	assert_int(again.mood).is_equal(MineHunter.Mood.NONE)
