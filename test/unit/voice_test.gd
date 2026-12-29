extends GdUnitTestSuite
## MineVoice: one message at a time, danger first, praise at the winch, see docs/voice.md.

var _sim: MineSim
var _view: MineView
var _hud: GameHud
var _voice: MineVoice
var _tips: Array[float] = []


func before_test() -> void:
	_sim = MineSim.new(5)
	_view = auto_free(MineView.new())
	add_child(_view)
	_view.bind(_sim)
	_hud = auto_free(GameHud.new())
	_hud.sim = _sim
	_hud.profile = Profile.new()
	add_child(_hud)
	_voice = VoiceBench.voice(_sim, _view, _hud)
	_tips.clear()
	_voice.spoken.connect(
		func(way: MineVoice.Way, _text: String, seconds: float) -> void:
			if way == MineVoice.Way.TIP:
				_tips.append(seconds)
	)


func _go_down(rows: int = 4) -> void:
	RigBench.go(_sim, Vector2i.DOWN, rows)
	# Something in the bag: a tip about ore has its reason.
	_sim.cargo[0] = 1
	assert_bool(_sim.at_base()).is_false()


func _word(key: String) -> void:
	_voice.word(Vector2(40.0, 40.0), key, Color.WHITE)


func test_a_tip_counts_as_told_after_three_seconds() -> void:
	_go_down()
	_voice.tip("TIP_ORE")
	VoiceBench.wait(_voice, 2.5)
	assert_str(_hud.tip_text()).is_not_empty()
	assert_bool(_hud.profile.hints_seen.has("TIP_ORE")).is_false()
	# It is taken back too early: it comes again with the next ore.
	_voice.take_back("TIP_CUT")
	assert_str(_hud.tip_text()).is_not_empty()
	_voice.take_back("TIP_ORE")
	assert_str(_hud.tip_text()).is_empty()
	_voice.tip("TIP_ORE")
	VoiceBench.wait(_voice, 1.0 + MineVoice.TOLD)
	assert_bool(_hud.profile.hints_seen.has("TIP_ORE")).is_true()
	VoiceBench.wait(_voice, MineVoice.TIP_SECONDS)
	assert_str(_hud.tip_text()).is_empty()
	_voice.tip("TIP_ORE")
	assert_array(Array(_voice.waiting())).is_empty()


func test_one_tip_never_cuts_another_short() -> void:
	_go_down()
	_voice.tip("TIP_ORE")
	VoiceBench.wait(_voice, 0.5)
	for id: String in ["TIP_CABLE", "TIP_AIR", "TIP_GAS", "TIP_HARD"]:
		_voice.tip(id)
	VoiceBench.wait(_voice, 40.0)
	assert_int(_tips.size()).is_greater_equal(2)
	for seconds: float in _tips:
		assert_float(seconds).is_greater_equal(MineVoice.TOLD)


func test_danger_goes_before_rules_and_stands_beside_a_tip() -> void:
	_go_down()
	_voice.tip("TIP_ORE")
	VoiceBench.wait(_voice, 0.2)
	_word("GAME_STRAIN")
	VoiceBench.wait(_voice, 0.2)
	assert_array(Array(_view.fx.texts())).contains([tr("GAME_STRAIN")])
	assert_str(_hud.tip_text()).is_not_empty()
	_voice.tip("TIP_HARD")
	_sim.air = float(_sim.gear.air_ticks) * 0.2
	_voice.tip("TIP_AIR")
	for frame: int in 80:
		_voice.update(VoiceBench.FRAME)
		if _hud.tip_text() != tr("TIP_ORE") and _hud.tip_text() != "":
			break
	assert_str(_hud.tip_text()).is_equal(tr("TIP_AIR"))


func test_praise_and_single_tips_wait_for_the_winch() -> void:
	_go_down()
	_word("GAME_TAUT")
	VoiceBench.wait(_voice, 0.2)
	_voice.banner("Job paid", "", Color.WHITE, MineVoice.Rank.PRAISE)
	_voice.tip("TIP_RIG_HITCH")
	VoiceBench.wait(_voice, MineVoice.QUIET * 0.8)
	assert_str(_hud.banner_text()).is_empty()
	assert_bool(_voice.lend()).is_false()
	assert_int(_voice.waiting().size()).is_equal(2)
	# Below in a quiet moment the tip comes, the praise does not.
	VoiceBench.wait(_voice, MineVoice.QUIET * 0.6)
	assert_str(_hud.tip_text()).is_not_empty()
	VoiceBench.wait(_voice, 30.0)
	assert_array(Array(_voice.waiting())).is_equal(["Job paid"])
	_voice.sim = MineSim.new(5)
	VoiceBench.wait(_voice, 0.2)
	assert_str(_hud.banner_text()).is_equal("Job paid")
	VoiceBench.wait(_voice, 10.0)
	assert_bool(_voice.lend()).is_true()
	assert_bool(_voice.lend()).is_false()


func test_with_the_heart_only_what_matters_is_said() -> void:
	_go_down()
	_sim.carries_heart = true
	_voice.banner("A room", "", Color.WHITE)
	_voice.tip("TIP_RIG_HITCH")
	_word("GAME_BAG_FULL")
	VoiceBench.wait(_voice, 30.0)
	assert_int(_voice.count()).is_equal(0)
	_voice.warn("TIP_HEART_HELD_PULL")
	_voice.warn("TIP_HEART_HELD_PULL")
	VoiceBench.wait(_voice, 0.2)
	assert_str(_hud.tip_text()).is_equal(tr("TIP_HEART_HELD_PULL"))
	assert_int(_voice.count()).is_equal(1)
	_hud.refresh(0.016)
	var goal: HudGoal = _hud._goal
	assert_str(goal._name.text).is_equal(tr(HeartTable.name_key(MineHeart.kind(_sim))))


func test_a_word_falls_silent_after_the_third_time() -> void:
	_go_down()
	for round_of: int in 6:
		_word("GAME_BAG_FULL")
		VoiceBench.wait(_voice, 3.0)
		_word("GAME_STRAIN")
		VoiceBench.wait(_voice, 25.0)
	assert_int(_hud.profile.words_said["GAME_BAG_FULL"]).is_equal(MineVoice.TIMES)
	_word("GAME_BAG_FULL")
	assert_array(Array(_voice.waiting())).is_empty()
	_word("GAME_STRAIN")
	assert_array(Array(_voice.waiting())).is_equal([tr("GAME_STRAIN")])


func test_never_more_than_eight_messages_a_minute() -> void:
	_go_down()
	var most: int = 0
	var keys: Array[String] = ["GAME_TAUT", "GAME_HEARD", "GAME_STRAIN", "GAME_GNAWING"]
	for frame: int in 3000:
		if frame % 7 == 0:
			_word(keys[(frame / 7) % keys.size()])
			_voice.banner("Room %d" % frame, "", Color.WHITE)
			_voice.rule("Rule %d" % frame)
			_voice.answer(Vector2.ZERO, "GAME_RIG_NO", Color.WHITE)
		_voice.update(VoiceBench.FRAME)
		most = maxi(most, _voice.count())
	assert_int(most).is_less_equal(8)
	assert_int(most).is_greater(4)


func test_a_lesson_comes_three_times_or_until_he_has_done_it() -> void:
	_go_down()
	for times: int in MineVoice.TIMES + 1:
		_voice.lesson("TIP_RIG_HERE")
		VoiceBench.wait(_voice, 20.0)
	assert_int(_tips.size()).is_equal(MineVoice.TIMES)
	_hud.profile.hints_seen.clear()
	_hud.profile.words_said.clear()
	_voice.learned("TIP_RIG_HERE")
	_voice.lesson("TIP_RIG_HERE")
	assert_array(Array(_voice.waiting())).is_empty()


## He is the first box of every picture: numbers and words find their place beside him.
func test_no_text_lies_on_the_miner() -> void:
	_view.update_view(1.0, Vector2(1280.0, 800.0))
	var fx: MineFx = _view.fx
	var middle: Vector2 = fx.miner.get_center()
	for step: int in 12:
		var way: Vector2 = Vector2(float(step % 4) * 5.0 - 8.0, float(step / 4) * 9.0 - 4.0)
		fx.float_text(middle + way, "+%d" % step, Color.WHITE)
		if step % 3 == 0:
			fx.float_text(middle + way, "Cable is hot %d" % step, Color.WHITE, true)
		await await_idle_frame()
		await await_idle_frame()
		var him: Rect2 = fx.get_global_transform_with_canvas() * fx.miner
		assert_int(fx.text_boxes().size()).is_greater(0)
		for box: Rect2 in fx.text_boxes():
			assert_bool(box.intersects(him)).override_failure_message(str(box)).is_false()


## The keeper and a tip are never read at the same time, and his lines are counted.
func test_the_keeper_and_the_tips_take_turns() -> void:
	assert_bool(_voice.is_free()).is_true()
	_voice.hear("The pump stopped last night.", 5.0)
	assert_int(_voice.count()).is_equal(1)
	_sim.cargo[0] = 1
	_voice.tip("TIP_ORE")
	_voice.update(0.1, true)
	assert_str(_hud.tip_text()).is_empty()
	_voice.update(0.1, false)
	assert_str(_hud.tip_text()).is_not_empty()
	assert_bool(_voice.is_free()).is_false()


## A stranger has to know the first key before he hears a story.
func test_the_start_tip_comes_before_the_keeper() -> void:
	_voice.tip("TIP_START", &"move_down")
	assert_bool(_voice.is_free()).is_false()
	_voice.update(0.1)
	assert_str(_hud.tip_text()).is_not_empty()


## Loud moments are held under the ceiling before they reach the speakers.
func test_the_sound_has_a_limiter() -> void:
	var bus: int = AudioServer.get_bus_index(&"Master")
	assert_int(AudioServer.get_bus_effect_count(bus)).is_equal(1)
	var limiter: AudioEffectHardLimiter = AudioServer.get_bus_effect(bus, 0)
	assert_float(limiter.ceiling_db).is_less_equal(-0.5)
	assert_bool(AudioServer.is_bus_effect_enabled(bus, 0)).is_true()


func test_no_tip_over_what_a_place_shows_but_a_banner_may_explain_it() -> void:
	_go_down()
	_sim.journey.has_the_word = true
	_voice.tip("TIP_ORE")
	_voice.banner("Title", "The next thing to do", Color.WHITE)
	VoiceBench.wait(_voice, 1.0)
	assert_str(_hud.tip_text()).is_empty()
	assert_str(_hud.banner_text()).is_equal("Title")
	_sim.journey.has_the_word = false
	VoiceBench.wait(_voice, 6.0)
	assert_str(_hud.tip_text()).is_not_empty()
