extends GdUnitTestSuite
## The play log: what is in it, what is not, that it is off, and that the summary reads it.

var _lines: PackedStringArray = PackedStringArray()


func before_test() -> void:
	_lines = PackedStringArray()


func after_test() -> void:
	Settings.set_playtest_log(false)


func _log() -> PlaytestLog:
	var made: PlaytestLog = PlaytestLog.new()
	made.sink = func(line: String) -> void: _lines.append(line)
	made.open({"game": "1", "system": "Test", "input": "KEYBOARD", "round": "trip", "unit": "m"})
	return made


func _notes() -> MineNotes:
	var notes: MineNotes = MineNotes.new()
	notes.book = _log()
	return notes


func _kinds() -> Array[String]:
	var kinds: Array[String] = []
	for line: String in _lines:
		kinds.append(str(Loose.dict(JSON.parse_string(line)).get("e")))
	return kinds


func test_it_is_off_until_somebody_switches_it_on() -> void:
	assert_bool(SettingsData.new().playtest_log).is_false()
	assert_bool(Playtest.is_on()).is_false()
	var before: PackedStringArray = DirAccess.get_files_at(Playtest.FOLDER)
	# Without a log a note is nothing.
	MineNotes.new().hear(Vector4i(MineSim.Ev.BLACKOUT, 0, 0, 0), MineSim.new(1))
	Settings.set_playtest_log(true)
	assert_bool(Playtest.is_on()).is_true()
	Playtest.follow(_play_a_little)
	await get_tree().process_frame
	await get_tree().process_frame
	Playtest.follow(Callable())
	await get_tree().process_frame
	Settings.set_playtest_log(false)
	assert_bool(Playtest.is_on()).is_false()
	var fresh: String = ""
	for name: String in DirAccess.get_files_at(Playtest.FOLDER):
		if not before.has(name):
			fresh = name
	assert_str(fresh).ends_with(".jsonl")
	var text: String = FileAccess.get_file_as_string(Playtest.FOLDER.path_join(fresh))
	assert_str(text).contains('"e":"start"').contains("switched the log off")
	assert_str(text).contains('"what":"played"').contains('"menu"')
	# Nothing in it says whose computer it is.
	for private: String in [OS.get_environment("USERNAME"), OS.get_environment("COMPUTERNAME")]:
		if private.length() > 2:
			assert_str(text).not_contains(private)
	assert_str(Playtest.folder()).contains("playtest")
	DirAccess.remove_absolute(Playtest.FOLDER.path_join(fresh))


func _play_a_little(book: PlaytestLog, delta: float) -> void:
	book.tick(delta, "play")
	book.note("played")


func test_long_stands_purchases_and_the_place_are_noted() -> void:
	var notes: MineNotes = _notes()
	var sim: MineSim = MineSim.new(1)
	var profile: Profile = Profile.new()
	profile.money = 100000
	profile.deepest_layer = 5
	notes.watch(0.1, "mine", sim, profile)
	notes.watch(PlaytestLog.LONG_STAND + 1.0, "mine", sim, profile)
	sim.cell += Vector2i.DOWN
	notes.watch(0.1, "mine", sim, profile)
	profile.buy(UpgradeTable.CABLE)
	Homestead.buy(profile, HomeTable.FIRE)
	notes.watch(0.1, "ShopScreen", sim, profile)
	notes.watch(PlaytestLog.HEARTBEAT, "ShopScreen", sim, profile)
	notes.book.close("closed the game")
	notes.book.close("closed the game")
	notes.book.note("nothing is written after the end")
	assert_array(_kinds()).is_equal(["start", "stood", "bought", "bought", "at", "end"])
	assert_str(_lines[2]).contains("cable")
	assert_str(_lines[3]).contains("yard fire")
	assert_str(_lines[5]).contains("ShopScreen").contains("closed the game")


func test_it_says_why_the_air_ran_out() -> void:
	var notes: MineNotes = _notes()
	var sim: MineSim = MineSim.new(1)
	assert_str(notes.why_lost(sim)).is_equal("did not turn back")
	sim.reeling = true
	notes.watch(0.1, "mine", sim, Profile.new())
	assert_str(notes.why_lost(sim)).is_equal("turned back too late")
	sim.carries_heart = true
	assert_str(notes.why_lost(sim)).is_equal("with the heart")
	notes.hear(Vector4i(MineSim.Ev.BURN, 0, 0, 0), sim)
	sim.cable_cut = true
	assert_str(notes.why_lost(sim)).is_equal("cable lost to heat")
	notes.hear(Vector4i(MineSim.Ev.BLACKOUT, 0, 0, 0), sim)
	assert_array(_kinds()).is_equal(["start", "setback", "lost", "round"])


## Other games take this folder over: nothing in it may name what is only in this one.
func test_the_log_knows_no_game() -> void:
	for path: String in ["res://src/playtest/playtest.gd", "res://src/playtest/playtest_log.gd"]:
		var code: String = FileAccess.get_file_as_string(path)
		for word: String in ["MineSim", "Profile", "UpgradeTable", "Homestead", "MineWorld"]:
			assert_str(code).not_contains(word)
	var book: PlaytestLog = _log()
	book.tick(1.0, "play")
	book.stand(1.0, "castle", Vector2i(3, 4), true)
	book.own({"sword": 1}, 10)
	book.own({"sword": 2}, 5)
	book.reach("castle")
	book.setback("lost a horse")
	book.lose("dragon")
	book.round_over(7, 0, PackedStringArray(["dragon"]))
	book.win()
	book.close("closed the game")
	var summary: PlaytestSummary = PlaytestSummary.new()
	summary.add(_lines)
	assert_str(summary.text()).contains("castle 0:01").contains("dragon (castle) x1")
	assert_str(summary.text()).contains("sword 2 at 0:01").contains("won: 1").contains("1 trips")


func test_the_summary_reads_a_whole_game_of_a_bot() -> void:
	var bot: PlaytestBot = PlaytestBot.new()
	bot.kind = PoorMiner.Kind.GREEDY
	bot.notes = _notes()
	bot.run(4, 60 * 60 * 5)
	bot.notes.book.close("bot")
	var summary: PlaytestSummary = PlaytestSummary.new()
	summary.add(_lines)
	assert_int(summary.rounds).is_equal(_kinds().count("round"))
	assert_int(summary.rounds).is_greater(3)
	# The log ends in the middle of a trip, which may be the deepest one.
	assert_int(summary.best).is_between(10, bot.profile.best_depth)
	assert_float(summary.areas["layer 1"]).is_greater(10.0)
	assert_int(summary.bought.size()).is_greater(1)
	assert_float(summary.seconds).is_equal_approx(bot.minutes() * 60.0, 2.0)
	assert_str(summary.text()).contains("Stopped playing:").contains("bot")
	# A game that was killed leaves half a line.
	var torn: PlaytestSummary = PlaytestSummary.new()
	torn.add(PackedStringArray([_lines[0], '{"t":3,"e":"ro']))
	assert_int(torn.broken).is_equal(1)
	assert_str(torn.text()).contains("killed")
	assert_str(PlaytestSummary.clock_text(75.4)).is_equal("1:15")
