extends "res://tools/autoplay_miner.gd"
## What it costs to open every page: each is opened twice, and the longest frame of the opening
## is printed with where its time went. The first time counts for a player, the second shows
## what the machine keeps. No pictures. Also the pages behind the menu, one by one.

## A button works when its key is let go, a few frames later.
const FRAMES: int = 60


func _pages() -> void:
	await _expect_scene("MainMenu")
	await _wait(1.0)
	for page: String in ["Contracts", "Ledger", "Settings", "Credits"]:
		for turn: int in 2:
			await _focus_menu(page)
			await _timed("%s %d" % [page, turn + 1], _press_enter)
			await _wait(0.5)
			await _key(KEY_ESCAPE)
			await _wait(0.5)
	var game: Game = await _continue_with(_played(7, 0, 0), _look_profile(CableTable.LINE))
	if game == null:
		return
	game.profile.money = 900
	await _wait(1.0)
	for turn: int in 2:
		await _timed("Shop %d" % (turn + 1), game.open_shop)
		await _wait(0.5)
		await _key(KEY_ESCAPE)
		await _wait(0.5)
	for turn: int in 2:
		var popup: RelicPopup = RelicPopup.new()
		popup.relics = PackedInt32Array([RelicTable.SPOOL, RelicTable.KNIFE])
		popup.closed.connect(game.close_overlay)
		await _timed("Relics %d" % (turn + 1), game.open_overlay.bind(popup))
		await _wait(0.8)
		await _key(KEY_ENTER)
		await _wait(0.6)
	for turn: int in 2:
		await _timed("Pause %d" % (turn + 1), _press_escape)
		await _wait(0.5)
		await _key(KEY_ESCAPE)
		await _wait(0.5)
	await _leave_to_menu()


func _press_enter() -> void:
	_key(KEY_ENTER)


func _press_escape() -> void:
	_key(KEY_ESCAPE)


## Opens something and prints its longest frames.
func _timed(label: String, open: Callable) -> void:
	var before: int = _watch.late.size()
	_watch.slowest_msec = 0.0
	FrameWatch.place = label
	open.call()
	for frame: int in FRAMES:
		await get_tree().process_frame
	print("AUTOPLAY PAGE: %s: %.1f ms %s" % [label, _watch.slowest_msec, _watch.slowest_frame])
	_check(_watch.late.size() >= before, "the watch runs")


## The ledger of a profile half way, the credits, and the screen of the first launch.
func _ledger_credits_first_launch() -> void:
	await _expect_scene("MainMenu")
	var profile: Profile = Profile.new()
	profile.deepest_layer = 5
	profile.hearts = 4
	profile.total_sold = 30000
	profile.cables_owned = PackedInt32Array([0, 1, 2, 3])
	profile.curios = PackedInt32Array([0, 2, 5, 6, 9, 11, 12, 4])
	profile.record_heart(CableTable.LINE, 3, NatureTable.PLAIN)
	profile.record_heart(CableTable.HEMP, 1, NatureTable.IRON)
	profile.record_heart(CableTable.SPRING, 0, NatureTable.DROWNED)
	AchievementRules.grant(profile)
	Save.data["mine"] = profile.to_dict()
	await _focus_menu("Ledger")
	await _key(KEY_ENTER)
	await _wait(0.6)
	_expect_node("LedgerScreen")
	await _shot("ledger")
	Settings.set_language("sk")
	await _wait(0.4)
	await _shot("ledger_slovak")
	Settings.set_language("en")
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	await _focus_menu("Credits")
	await _key(KEY_ENTER)
	await _wait(3.0)
	_expect_node("CreditsScreen")
	await _shot("credits")
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	var menu: Node = get_tree().current_scene
	menu.call("_open_first_launch")
	await _wait(0.6)
	_expect_node("SettingsScreen")
	await _shot("first_launch")
	await _key(KEY_ESCAPE)
	await _wait(0.5)
