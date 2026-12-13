extends GdUnitTestSuite
## Which pose the miner takes, and that the camera keeps him clear of the panels.

const X: int = MineWorld.SHAFT_X


func _sim() -> MineSim:
	var sim: MineSim = MineSim.new(5, {})
	for y: int in range(0, 6):
		sim.world.set_tile(X, y, Tiles.EMPTY)
	sim.world.set_tile(X, 6, Tiles.STONE)
	return sim


func _drop(sim: MineSim, rows: int) -> void:
	for tick: int in 600:
		if sim.cell.y >= rows and sim.move_left == 0:
			return
		var way: Vector2i = Vector2i.DOWN if sim.cell.y < rows else Vector2i.ZERO
		sim.step(way, false, false, false)


func test_he_stands_walks_and_digs() -> void:
	var sim: MineSim = _sim()
	assert_int(MinerPainter.pick(sim, false, false)).is_equal(MinerPainter.Pose.IDLE)
	sim.step(Vector2i.LEFT, false, false, false)
	assert_int(MinerPainter.pick(sim, false, false)).is_equal(MinerPainter.Pose.WALK)
	sim = _sim()
	sim.facing = Vector2i.LEFT
	assert_int(MinerPainter.pick(sim, true, false)).is_equal(MinerPainter.Pose.DIG_SIDE)
	sim.facing = Vector2i.DOWN
	assert_int(MinerPainter.pick(sim, true, false)).is_equal(MinerPainter.Pose.DIG_DOWN)
	sim.facing = Vector2i.UP
	assert_int(MinerPainter.pick(sim, true, false)).is_equal(MinerPainter.Pose.DIG_UP)


func test_he_hangs_climbs_and_gets_reeled_in() -> void:
	var sim: MineSim = _sim()
	_drop(sim, 3)
	assert_int(MinerPainter.pick(sim, false, false)).is_equal(MinerPainter.Pose.HANG)
	sim.step(Vector2i.UP, false, false, false)
	assert_int(MinerPainter.pick(sim, false, false)).is_equal(MinerPainter.Pose.CLIMB)
	_drop(sim, 4)
	for tick: int in 4:
		sim.step(Vector2i.ZERO, true, false, false)
	assert_int(MinerPainter.pick(sim, false, false)).is_equal(MinerPainter.Pose.REEL)


func test_pain_and_blackout_win_over_everything() -> void:
	var sim: MineSim = _sim()
	assert_int(MinerPainter.pick(sim, true, true)).is_equal(MinerPainter.Pose.HURT)
	sim.state = MineSim.State.LOST
	assert_int(MinerPainter.pick(sim, true, true)).is_equal(MinerPainter.Pose.BLACKOUT)


func test_the_cable_is_tied_over_his_middle_while_he_hangs() -> void:
	var painter: MinerPainter = MinerPainter.new()
	painter.pose = MinerPainter.Pose.HANG
	assert_float(painter.hook().y).is_less(-4.0)
	assert_bool(MinerPainter.hangs(MinerPainter.Pose.WALK)).is_false()


func test_only_panels_at_his_height_push_the_camera() -> void:
	var screen: Vector2 = Vector2(1920.0, 1080.0)
	var gauges: Rect2 = Rect2(40.0, 205.0, 314.0, 176.0)
	var money: Rect2 = Rect2(1590.0, 30.0, 180.0, 74.0)
	var reel: Rect2 = Rect2(1576.0, 828.0, 274.0, 132.0)
	var margins: Vector2 = MineView.margins_of([gauges, money], screen)
	assert_vector(margins).is_equal(Vector2(354.0, 0.0))
	margins = MineView.margins_of([gauges, money, reel], screen)
	assert_vector(margins).is_equal(Vector2(354.0, 344.0))
	margins = MineView.margins_of([money], screen, Vector4(90.0, 0.0, 70.0, 0.0))
	assert_vector(margins).is_equal(Vector2(90.0, 70.0))
