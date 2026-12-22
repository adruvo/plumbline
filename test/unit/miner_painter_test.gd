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


func test_on_the_way_down_and_in_a_faint_the_cable_carries_him() -> void:
	var sim: MineSim = _sim()
	sim.step(Vector2i.DOWN, false, false, false)
	assert_int(MinerPainter.pick(sim, false, false)).is_equal(MinerPainter.Pose.LOWER)
	_drop(sim, 3)
	sim.state = MineSim.State.LOST
	assert_int(MinerPainter.pick(sim, false, false)).is_equal(MinerPainter.Pose.LIMP)


## Every state in every step: a picture that is there, and stays inside its frame.
func test_every_frame_can_be_painted() -> void:
	MinerRig.prepare()
	var seen: Dictionary[int, bool] = {}
	for pose: int in MinerPainter.Pose.values():
		for step: int in 6:
			var frame: MinerFrames = MinerFrames.new()
			frame.pose = pose as MinerPainter.Pose
			frame.step = step
			frame.face = (step % MinerRig.Face.size()) as MinerRig.Face
			frame.crouch = step
			frame.reach = step
			frame.sway = step - 3
			frame.settle()
			seen[frame.key()] = true
			var used: Rect2i = frame.paint().get_used_rect()
			assert_int(used.size.y).is_greater(10)
			assert_bool(Rect2i(1, 1, 62, 62).encloses(used)).is_true()
	assert_int(seen.size()).is_greater(70)


## The arm that holds the cable goes behind his head or past it: his eyes stay free.
func test_no_arm_hides_his_eyes_while_he_hangs() -> void:
	MinerRig.prepare()
	for pose: MinerPainter.Pose in [MinerPainter.Pose.HANG, MinerPainter.Pose.LOWER]:
		for reach: int in 8:
			var frame: MinerFrames = MinerFrames.new()
			frame.pose = pose
			frame.reach = reach
			frame.settle()
			var picture: Image = frame.paint()
			var whites: int = 0
			for y: int in range(20, 40):
				for x: int in range(20, 46):
					var tone: Color = picture.get_pixel(x, y)
					if tone.a > 0.9 and tone.r > 0.95 and tone.g > 0.93 and tone.b > 0.85:
						whites += 1
			assert_int(whites).is_greater_equal(6)


func test_a_frame_is_painted_once() -> void:
	var painter: MinerPainter = MinerPainter.new()
	painter.pose = MinerPainter.Pose.JOY
	painter.age = 0.0
	painter.hook()
	var count: int = MinerPainter.count()
	painter.hook()
	assert_int(MinerPainter.count()).is_equal(count)


func test_he_sees_what_comes_down() -> void:
	var sim: MineSim = _sim()
	assert_vector(MinerSenses.danger(sim)).is_equal(Vector2i.ZERO)
	assert_bool(MinerSenses.comes_down(sim)).is_false()
	sim.wobbles.append(Vector3i(sim.cell.x, sim.cell.y - 2, 20))
	assert_vector(MinerSenses.danger(sim)).is_equal(Vector2i(0, -2))
	assert_bool(MinerSenses.comes_down(sim)).is_true()
	sim.wobbles.clear()
	sim.bombs.append(Vector3i(sim.cell.x + 1, sim.cell.y, 20))
	assert_vector(MinerSenses.danger(sim)).is_equal(Vector2i.RIGHT)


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
