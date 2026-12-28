extends GdUnitTestSuite
## The picture stands still while the player works: it follows the miner and does nothing else.

const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
const FRAMES_PER_SECOND: int = 60
## Heavy blows: they are seen and heard, and the picture stands still all the same.
const RARE: Array[int] = [
	MineSim.Ev.ROCK_HIT,
	MineSim.Ev.CUT,
	MineSim.Ev.BOOM,
	MineSim.Ev.QUAKE,
	MineSim.Ev.HEART_TAKEN,
	MineSim.Ev.WIN
]


func before_test() -> void:
	Settings.set_reduced_motion(false)
	Audio.register_all(MineSounds.all())
	Engine.time_scale = 1.0


func after_test() -> void:
	Engine.time_scale = 1.0


func _view(sim: MineSim) -> MineView:
	var view: MineView = auto_free(MineView.new())
	add_child(view)
	view.bind(sim)
	return view


func _feedback(sim: MineSim, view: MineView) -> MineFeedback:
	var hud: GameHud = auto_free(GameHud.new())
	hud.sim = sim
	hud.profile = Profile.new()
	add_child(hud)
	var feedback: MineFeedback = MineFeedback.new()
	feedback.sim = sim
	feedback.view = view
	feedback.hud = hud
	feedback.tree = get_tree()
	feedback.voice = VoiceBench.voice(sim, view, hud)
	return feedback


func test_a_minute_of_digging_moves_the_picture_only_after_the_miner() -> void:
	var levels: Dictionary = {
		UpgradeTable.DRILL: 3, UpgradeTable.CABLE: 4, UpgradeTable.BAG: 3, UpgradeTable.LAMP: 2
	}
	var sim: MineSim = MineSim.new(8, levels)
	var view: MineView = _view(sim)
	# The same mine seen by a camera that is told nothing of what happens in it.
	var plain: MineView = _view(sim)
	var feedback: MineFeedback = _feedback(sim, view)
	var bot: MineBot = MineBot.new()
	var ticker: FixedTick = FixedTick.new(FRAMES_PER_SECOND)
	var delta: float = 1.0 / float(FRAMES_PER_SECOND)
	var seen: Dictionary[int, int] = {}
	var zoom: float = view.zoom
	var strays: int = 0
	for frame: int in 60 * FRAMES_PER_SECOND:
		for tick: int in ticker.advance(delta):
			sim.air = float(sim.gear.air_ticks)
			bot.decide(sim)
			sim.step(bot.move, bot.reel, false, false)
			for event: Vector4i in sim.events:
				seen[event.x] = seen.get(event.x, 0) + 1
				feedback.handle(event)
				view.moments.handle(event, feedback)
		view.moments.dread = 0.8
		for each: MineView in [view, plain]:
			each.alpha = ticker.alpha()
			each.update_view(delta, SCREEN)
		var followed: Vector2 = (SCREEN * 0.5 - view.camera * zoom).round()
		if view.position != followed or view.position != plain.position:
			strays += 1
		if view.zoom != zoom or HitStop.is_active() or Engine.time_scale != 1.0:
			strays += 1
	assert_int(strays).is_equal(0)
	# It was real work: rock, ore, landings and a way home.
	assert_int(seen.get(MineSim.Ev.BREAK, 0)).is_greater(40)
	assert_int(seen.get(MineSim.Ev.ORE, 0)).is_greater(5)
	assert_int(seen.get(MineSim.Ev.SOLD, 0)).is_greater(0)
	for rare: int in RARE:
		assert_int(seen.get(rare, 0)).is_equal(0)


## Whatever happens down there, the picture stays where the miner is.
func test_no_event_moves_the_picture() -> void:
	var sim: MineSim = MineSim.new(5)
	var view: MineView = _view(sim)
	view.update_view(0.016, SCREEN)
	var feedback: MineFeedback = _feedback(sim, view)
	var before: Vector2 = view.position
	for kind: int in MineSim.Ev.values():
		var event: Vector4i = Vector4i(kind, sim.cell.x, sim.cell.y + 2, 2)
		feedback.handle(event)
		view.moments.handle(event, feedback)
		for frame: int in 5:
			view.update_view(0.016, SCREEN)
		var place: Vector2 = view.position
		(
			assert_vector(place)
			. override_failure_message("event %s" % MineSim.Ev.find_key(kind))
			. is_equal(before)
		)
