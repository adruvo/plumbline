extends GdUnitTestSuite
## The instruments of the HUD, the staged moments and the moving pictures of the shop.


func before_test() -> void:
	Juice.reduced_motion = false
	Juice.fewer_flashes = false


func after_test() -> void:
	Juice.reduced_motion = false
	Juice.fewer_flashes = false


func test_a_dial_in_alarm_grows_even_without_motion() -> void:
	for calm: bool in [false, true]:
		Juice.reduced_motion = calm
		var dial: HudDial = auto_free(HudDial.create(HudDial.Face.AIR, Color.WHITE, "GAUGE_AIR"))
		add_child(dial)
		dial.value = 2.0
		assert_float(dial.value).is_equal(1.0)
		dial._process(0.016)
		assert_float(dial.scale.x).is_equal_approx(1.0, 0.001)
		dial.alarm = true
		for tick: int in 60:
			dial._process(0.016)
		assert_float(dial.shouting()).is_equal(1.0)
		assert_float(dial.scale.x).is_greater_equal(1.0 + HudDial.SHOUT - 0.001)
		# It never rattles.
		assert_float(dial.rotation).is_equal(0.0)


func test_the_drums_of_the_depth_roll_and_carry() -> void:
	assert_float(DepthCounter.place_of(7.5, 0)).is_equal_approx(7.5, 0.001)
	assert_float(DepthCounter.place_of(18.5, 1)).is_equal_approx(1.0, 0.001)
	assert_float(DepthCounter.place_of(19.5, 1)).is_equal_approx(1.5, 0.001)
	assert_float(DepthCounter.place_of(120.0, 2)).is_equal_approx(1.0, 0.001)
	var counter: DepthCounter = auto_free(DepthCounter.new())
	add_child(counter)
	counter.depth = 12
	assert_str(counter.text).is_equal("12 m")
	counter._process(0.05)
	assert_float(counter.shown()).is_between(0.1, 11.0)
	for tick: int in 200:
		counter._process(0.05)
	assert_float(counter.shown()).is_equal(12.0)


func test_the_instruments_leave_the_miner_alone() -> void:
	var hud: GameHud = auto_free(GameHud.new())
	hud.sim = MineSim.new(5)
	hud.profile = Profile.new()
	hud.size = Vector2(1920.0, 1080.0)
	add_child(hud)
	hud.show_gauge_help()
	hud.refresh(0.016)
	await await_idle_frame()
	hud.refresh(0.016)
	# Whatever stands at the top stays above the band the miner moves in.
	assert_float(MineView.margins_of(hud.blockers(), Vector2(1920.0, 1080.0)).x).is_equal(0.0)


## The goal comes with the first ore while the keeper may still talk: his words leave it room.
func test_the_place_of_the_goal_is_known_before_it_is_there() -> void:
	var hud: GameHud = auto_free(GameHud.new())
	hud.sim = MineSim.new(5)
	hud.profile = Profile.new()
	hud.size = Vector2(1920.0, 1080.0)
	add_child(hud)
	hud.refresh(0.016)
	await await_idle_frame()
	assert_array(hud.blockers()).has_size(2)
	var foot: float = hud.goal_foot()
	hud.profile.total_sold = 10
	hud.refresh(0.016)
	await await_idle_frame()
	await await_idle_frame()
	assert_array(hud.blockers()).has_size(3)
	assert_float(hud.blockers()[2].end.y).is_equal_approx(foot, 2.0)


## Larger on a phone, and still above the band the miner moves in.
func test_a_phone_has_larger_instruments() -> void:
	var screen: Vector2 = Vector2(2400.0, 1080.0)
	var widths: Array[float] = []
	for phone: bool in [false, true]:
		Mobile.pretend_phone(phone)
		var hud: GameHud = auto_free(GameHud.new())
		hud.sim = MineSim.new(5)
		hud.profile = Profile.new()
		hud.size = screen
		add_child(hud)
		hud.show_gauge_help()
		hud.refresh(0.016)
		await await_idle_frame()
		hud.refresh(0.016)
		await await_idle_frame()
		widths.append(hud.blockers()[0].size.x)
		assert_float(MineView.margins_of(hud.blockers(), screen).x).is_equal(0.0)
		remove_child(hud)
	Mobile.pretend_phone(false)
	assert_float(widths[1]).is_greater(widths[0] * 1.4)


func test_the_cut_end_hangs_until_it_is_tied_again() -> void:
	var sim: MineSim = MineSim.new(5, {})
	sim.gear.can_splice = true
	for y: int in range(0, 6):
		sim.world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
	for tick: int in 400:
		if sim.cell.y < 5:
			sim.step(Vector2i.DOWN, false, false, false)
	var view: MineView = _view(sim)
	sim.cut_cable(sim.cell + Vector2i(0, -2))
	view.moments.cut(Vector2(sim.cell + Vector2i(0, -2)) * MineView.CELL)
	assert_object(sim.stump).is_not_null()
	for tick: int in 120:
		view.moments.advance(0.016)
	assert_int(view.moments.stump_line().size()).is_greater(2)
	assert_float(view.moments.stump_end().y).is_equal(sim.stump.polyline()[-1].y * MineView.CELL)
	sim.stump = null
	view.moments.advance(0.016)


func _view(sim: MineSim) -> MineView:
	var view: MineView = auto_free(MineView.new())
	add_child(view)
	view.bind(sim)
	view.update_view(0.016, Vector2(1920.0, 1080.0))
	return view


func test_no_moment_of_play_changes_the_zoom() -> void:
	var view: MineView = _view(MineSim.new(5))
	var zoom: float = view.zoom
	view.moments.dread = 1.0
	view.moments.cut(Vector2(200.0, 40.0))
	view.moments.arrive(Color.WHITE)
	view.moments.chest(Vector2(80.0, 80.0), PackedInt32Array([0]))
	view.moments.tear_heart(Vector2(80.0, 80.0))
	for tick: int in 400:
		view.moments.advance(0.016)
		assert_float(view.zoom).is_equal(zoom)
	assert_bool(view.moments.is_quiet()).is_true()


func test_reduced_motion_keeps_the_camera_still_and_the_card_early() -> void:
	Juice.reduced_motion = true
	var view: MineView = _view(MineSim.new(5))
	var zoom: float = view.zoom
	view.moments.arrive(Color.WHITE)
	view.moments.chest(Vector2(80.0, 80.0), PackedInt32Array([0]))
	view.moments.dread = 1.0
	view.moments.lost = true
	for tick: int in 30:
		view.moments.advance(0.016)
	assert_float(view.zoom).is_equal(zoom)
	assert_float(MineMoments.chest_wait()).is_equal(0.0)


func test_every_part_of_the_shop_has_a_moving_picture() -> void:
	var demo: PartDemo = auto_free(PartDemo.new())
	demo.size = Vector2(344.0, 176.0)
	add_child(demo)
	for id: StringName in UpgradeTable.IDS:
		assert_bool(demo.has_method("_show_%s" % id)).is_true()
		demo.play(id, UpgradeTable.max_level(id))
		assert_str(demo.part).is_equal(id)
		await await_idle_frame()
