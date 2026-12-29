extends GdUnitTestSuite
## The rule of a place: PlaceRule for the goal panel, the pause and the plate that comes again, how
## long a plate hangs (HudBanner), and what a tip still has a reason for (TipReasons).

var _sim: MineSim
var _hud: GameHud
var _voice: MineVoice
var _said: Array[String] = []


## The miner is seen and spoken to.
func _show(sim: MineSim) -> void:
	_sim = sim
	var view: MineView = auto_free(MineView.new())
	add_child(view)
	view.bind(_sim)
	_hud = auto_free(GameHud.new())
	_hud.sim = _sim
	_hud.profile = Profile.new()
	add_child(_hud)
	_voice = VoiceBench.voice(_sim, view, _hud)
	_said.clear()
	_voice.spoken.connect(
		func(way: MineVoice.Way, text: String, _seconds: float) -> void:
			if way == MineVoice.Way.BANNER:
				_said.append(text)
	)


func _texts(from: Node) -> String:
	var all: PackedStringArray = PackedStringArray()
	for found: Node in from.find_children("*", "Label", true, false):
		var label: Label = found
		if label.is_visible_in_tree():
			all.append(label.text)
	return "\n".join(all)


func test_every_place_has_a_name_and_a_rule() -> void:
	for nature: int in range(1, NatureTable.COUNT):
		var asked: Array[Vector2i] = PageBook.places(nature)
		# Three places and a hall with a second half each, and the heart.
		assert_int(asked.size()).is_greater(7)
		for at: int in asked.size():
			for text: String in PlaceRule.for_pause(PageBook.in_place(nature, at)):
				assert_str(text).is_not_empty()
				assert_str(text).is_not_equal(text.to_upper())


func test_the_panel_shows_the_rule_until_the_place_is_solved() -> void:
	_show(PageBook.in_place(NatureTable.HOLLOW, 0))
	_hud.refresh(0.1)
	var rule: String = tr(PlaceRule.text_key(_sim))
	assert_str(_texts(_hud)).contains(rule)
	_sim.journey.done[0] = 1
	_hud.refresh(0.1)
	assert_str(PlaceRule.text_key(_sim)).is_empty()
	assert_str(_texts(_hud)).not_contains(rule)


func test_between_places_the_goal_is_the_next_place_and_never_the_shop() -> void:
	_show(PageBook.in_place(NatureTable.HOLLOW, 0))
	_sim.cell.y = _sim.journey.places[0].y - 9
	_hud.refresh(0.1)
	var place: String = tr(RoomTable.name_key(_sim.journey.rooms()[0]))
	assert_str(_texts(_hud)).contains(tr("JOURNEY_NEXT").format({"name": place}))
	_sim.journey.done.fill(1)
	assert_int(PlaceRule.next(_sim)).is_equal(-1)
	_hud.refresh(0.1)
	assert_str(_texts(_hud)).contains(tr("GAME_GOAL_HEART"))


func test_the_second_failure_brings_the_rule_back() -> void:
	_show(PageBook.in_place(NatureTable.HOLLOW, 0))
	var to: MineFeedback = MineFeedback.new()
	to.sim = _sim
	to.voice = _voice
	for time: int in PlaceRule.AGAIN:
		assert_array(_said).is_empty()
		to.place.failed(to)
		VoiceBench.wait(_voice, 0.5)
	assert_str(_hud.banner_text()).is_equal(tr(PlaceRule.name_key(_sim)))


func test_a_plate_hangs_as_long_as_it_takes_to_read() -> void:
	assert_float(HudBanner.time_for("Ember Hall", "")).is_equal(HudBanner.SECONDS)
	var long: float = HudBanner.time_for("The great bell", "Swing on the cable. ".repeat(4))
	assert_float(long).is_greater(HudBanner.SECONDS + 1.0)
	assert_float(HudBanner.time_for("", "word ".repeat(200))).is_equal(HudBanner.LONGEST)


func test_a_tip_whose_reason_is_gone_is_not_said() -> void:
	_show(MineSim.new(5))
	RigBench.go(_sim, Vector2i.DOWN, 4)
	_sim.air = float(_sim.gear.air_ticks) * 0.95
	_voice.tip("TIP_AIR")
	_voice.tip("TIP_CHEST")
	VoiceBench.wait(_voice, 1.0)
	assert_str(_hud.tip_text()).is_empty()
	assert_array(Array(_voice.waiting())).is_empty()
	_sim.air = float(_sim.gear.air_ticks) * 0.2
	_voice.tip("TIP_AIR")
	VoiceBench.wait(_voice, 0.5)
	assert_str(_hud.tip_text()).is_not_empty()


func test_what_was_asked_for_below_is_old_news_at_the_winch() -> void:
	var sim: MineSim = MineSim.new(5)
	assert_bool(TipReasons.still_there("TIP_MOVE", sim, false)).is_true()
	assert_bool(TipReasons.still_there("TIP_MOVE", sim, true)).is_false()
	assert_bool(TipReasons.still_there("TIP_SHOP", sim, true)).is_true()
