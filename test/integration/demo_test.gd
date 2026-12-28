extends GameSceneSuite
## The demo from its last page on: it ends when the first heart is up, and the full game goes on
## with the same save. DemoRules, DemoOutlook.

var _full: Entitlements


func before_test() -> void:
	super()
	_full = Platform.entitlements
	Platform.entitlements = Entitlements.new(
		Platform.backend,
		Platform.iap,
		Entitlements.Model.PREMIUM,
		true,
		GameConfig.DLC_APP_IDS,
		GameConfig.FULL_UNLOCK_PRODUCT
	)


func after_test() -> void:
	Platform.entitlements = _full
	super()


func test_the_first_heart_ends_the_demo_and_the_full_game_goes_on() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	assert_int(game.sim.goal_layer).is_equal(DemoRules.LAST_LAYER)
	await _bring_up_the_heart(runner)
	var screen: RunEndScreen = runner.find_child("RunEndScreen", true, false)
	assert_int(screen.mode).is_equal(RunEndScreen.Mode.DEMO)
	assert_bool(screen.brings_the_heart()).is_true()
	assert_object(screen.find_child("DemoOutlook", true, false)).is_not_null()
	assert_int(game.profile.hearts).is_equal(1)
	# What is on the disk now is what the full game reads: same folder, same file.
	assert_int(Save.save_game()).is_equal(OK)
	Save.finish_writing()
	Save.load_game()
	var kept: Profile = Profile.from_dict(Loose.dict(Save.data.get("mine")))
	assert_int(kept.hearts).is_equal(1)
	assert_int(kept.shifts_open).is_equal(1)
	assert_int(kept.money).is_equal(MineHeart.BONUS)
	assert_int(NextGoal.after(kept, NextGoal.After.MINE).kind).is_equal(NextGoal.Kind.HOOK)


func test_a_second_heart_of_the_demo_is_paid_but_not_kept() -> void:
	var runner: GdUnitSceneRunner = await _start()
	var game: Game = _game(runner)
	game.profile.hearts = 1
	game.profile.shifts_open = 1
	await _bring_up_the_heart(runner)
	var screen: RunEndScreen = runner.find_child("RunEndScreen", true, false)
	assert_int(screen.mode).is_equal(RunEndScreen.Mode.DEMO)
	assert_int(game.profile.hearts).is_equal(1)
	assert_int(game.profile.shifts_open).is_equal(1)
	assert_int(game.profile.money).is_equal(MineHeart.BONUS)


## Who keeps playing the demo digs the first kind of mine again: no journey, no outfit, no charts.
func test_the_journeys_stay_in_the_full_game() -> void:
	var known: Profile = Profile.new()
	known.hearts = 1
	known.deepest_layer = 5
	known.first_dives = TaleTable.OPENINGS
	Save.data["mine"] = known.to_dict()
	var game: Game = _game(await _start())
	assert_int(game.profile.hearts).is_equal(1)
	assert_int(game.sim.journey.kind()).is_equal(NatureTable.PLAIN)
	assert_bool(OutfitRules.is_offered(game.sim)).is_false()
	assert_object(game.find_child("OutfitScreen", true, false)).is_null()


func test_the_last_page_fits_the_screen_in_both_languages() -> void:
	for language: String in ["en", "sk"]:
		TranslationServer.set_locale(language)
		var page: RunEndScreen = auto_free(RunEndScreen.new())
		page.mode = RunEndScreen.Mode.DEMO
		page.bonus = MineHeart.BONUS
		page.is_record = true
		add_child(page)
		await get_tree().process_frame
		await get_tree().process_frame
		var panel: Rect2 = page._panel.get_global_rect()
		assert_float(panel.size.y).is_less(page.size.y - RunEndScreen.AIR)
		assert_float(panel.size.x).is_less(page.size.x)
		assert_bool(page._picture.visible).is_true()
	TranslationServer.set_locale(Settings.current_language())


func test_the_last_page_counts_what_the_full_game_has() -> void:
	var words: String = DemoOutlook.promise()
	for more: int in [
		HeartTable.COUNT - 1,
		CableTable.COUNT - DemoRules.DEMO_CABLES,
		ContractTable.count() - DemoRules.DEMO_CONTRACTS
	]:
		assert_str(words).contains(": %d" % more)
	assert_str(words).not_contains("{")


func _bring_up_the_heart(runner: GdUnitSceneRunner) -> void:
	var game: Game = _game(runner)
	game.sim.state = MineSim.State.WON
	game.profile.earn(MineHeart.BONUS)
	game.ending.finish(RunEndScreen.Mode.WIN, MineHeart.BONUS)
	await runner.simulate_frames(5)
