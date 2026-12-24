extends GdUnitTestSuite
## Walks the real main menu scene with simulated keyboard and gamepad input.

const MENU: String = "res://src/ui/main_menu/main_menu.tscn"

var _dir: String


func before() -> void:
	_dir = create_temp_dir("menu_navigation")


func before_test() -> void:
	var settings_path: String = _dir.path_join("settings.cfg")
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	Settings.use_path(settings_path)
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Settings.data.first_launch_done = true
	Save.use_path(_dir.path_join("save.json"))
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func after_test() -> void:
	Mobile.pretend_phone(false)


func after() -> void:
	Settings.set_reduced_motion(false)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func _focused() -> String:
	var owner_control: Control = get_viewport().gui_get_focus_owner()
	return String(owner_control.name) if owner_control != null else ""


func _key(runner: GdUnitSceneRunner, key: Key) -> void:
	runner.simulate_key_pressed(key)
	await runner.await_input_processed()
	await runner.simulate_frames(2)


func _pad(runner: GdUnitSceneRunner, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await runner.await_input_processed()
	await runner.simulate_frames(2)


## From the first button down to the settings.
func _to_settings(runner: GdUnitSceneRunner) -> void:
	for step: int in 4:
		await _key(runner, KEY_DOWN)


func test_play_is_focused_first() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	assert_str(_focused()).is_equal("Play")


func test_keyboard_moves_focus_down_and_up() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Contracts")
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Daily")
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Ledger")
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Settings")
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Credits")
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Quit")
	await _key(runner, KEY_UP)
	assert_str(_focused()).is_equal("Credits")


func test_the_weekly_dig_appears_when_it_can_be_played() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var weekly: Button = runner.find_child("Weekly")
	assert_bool(weekly.visible).is_false()
	var known: Profile = Profile.new()
	known.deepest_layer = DemoRules.WALL_LAYER
	Save.data["mine"] = known.to_dict()
	runner = scene_runner(MENU)
	await runner.simulate_frames(3)
	weekly = runner.find_child("Weekly")
	assert_bool(weekly.visible).is_true()


func test_gamepad_moves_focus_and_switches_hints() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var hints: HintBar = runner.find_child("Hints")
	assert_array(Array(hints.shown_glyphs())).is_equal(["Enter", "Escape"])
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	assert_str(_focused()).is_equal("Contracts")
	assert_array(Array(hints.shown_glyphs())).is_equal(["A", "B"])
	await _key(runner, KEY_UP)
	assert_array(Array(hints.shown_glyphs())).is_equal(["Enter", "Escape"])


func test_enter_opens_settings_and_escape_returns_focus() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _to_settings(runner)
	await _key(runner, KEY_ENTER)
	var screen: SettingsScreen = runner.find_child("SettingsScreen")
	assert_object(screen).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_instanceof(HSlider)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("SettingsScreen", true, false)).is_null()
	assert_str(_focused()).is_equal("Settings")


func test_gamepad_a_opens_settings_and_b_closes_it() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	for step: int in 4:
		await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	await _pad(runner, JOY_BUTTON_A)
	assert_object(runner.find_child("SettingsScreen")).is_not_null()
	await _pad(runner, JOY_BUTTON_B)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("SettingsScreen", true, false)).is_null()


func test_settings_slider_changes_volume_with_keyboard() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _to_settings(runner)
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_LEFT)
	await _key(runner, KEY_LEFT)
	assert_float(Settings.data.master_volume).is_equal_approx(0.9, 0.001)
	await _key(runner, KEY_ESCAPE)
	var saved: SettingsData = SettingsData.new()
	saved.load_from(_dir.path_join("settings.cfg"))
	assert_float(saved.master_volume).is_equal_approx(0.9, 0.001)


func test_settings_focus_cannot_escape_to_the_menu_below() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _to_settings(runner)
	await _key(runner, KEY_ENTER)
	var screen: SettingsScreen = runner.find_child("SettingsScreen")
	for step: int in 30:
		await _key(runner, KEY_DOWN)
		var focused: Control = get_viewport().gui_get_focus_owner()
		assert_bool(focused != null and screen.is_ancestor_of(focused)).is_true()


func test_language_cycle_switches_texts_live() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _to_settings(runner)
	await _key(runner, KEY_ENTER)
	for step: int in 7:
		await _key(runner, KEY_DOWN)
	assert_object(get_viewport().gui_get_focus_owner()).is_instanceof(OptionCycle)
	var cycle: OptionCycle = get_viewport().gui_get_focus_owner()
	assert_str(cycle.current_text()).is_equal("English")
	await _key(runner, KEY_RIGHT)
	assert_str(cycle.current_text()).is_equal("Slovenčina")
	assert_str(TranslationServer.get_locale()).is_equal("sk")
	assert_str(tr("MENU_PLAY")).is_equal("Do bane")
	await _key(runner, KEY_LEFT)
	assert_str(TranslationServer.get_locale()).is_equal("en")


func test_rebinding_a_key_from_the_settings_screen() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _to_settings(runner)
	await _key(runner, KEY_ENTER)
	var screen: SettingsScreen = runner.find_child("SettingsScreen")
	for step: int in 12:
		await _key(runner, KEY_DOWN)
	var button: Button = get_viewport().gui_get_focus_owner()
	assert_str(button.text).is_equal("W")
	await _key(runner, KEY_ENTER)
	assert_bool(screen.is_listening()).is_true()
	await _key(runner, KEY_I)
	assert_bool(screen.is_listening()).is_false()
	assert_str(button.text).is_equal("I")
	assert_str(InputGlyphs.action_text(&"move_up", InputGlyphs.Device.KEYBOARD)).is_equal("I")
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_ESCAPE)
	assert_bool(screen.is_listening()).is_false()
	assert_str(button.text).is_equal("I")
	Settings.reset_bindings()


func test_escape_asks_before_quitting_and_cancel_is_default() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_ESCAPE)
	var dialog: ConfirmDialog = runner.find_child("ConfirmDialog")
	assert_object(dialog).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(dialog.cancel_button())
	await _key(runner, KEY_RIGHT)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(dialog.confirm_button())
	await _key(runner, KEY_LEFT)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("ConfirmDialog", true, false)).is_null()
	assert_str(_focused()).is_equal("Play")


func test_records_and_continue_are_shown_from_save() -> void:
	var profile: Profile = Profile.new()
	profile.record_descent(12, 80, false)
	Save.data["mine"] = profile.to_dict()
	Save.data["run"] = MineSnapshot.save(MineSim.new(3))
	Save.data["daily"] = {Time.get_date_string_from_system(true): 77}
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var label: Label = runner.find_child("BestScore")
	assert_str(label.text).contains("Depth record 12 m")
	assert_str(label.text).contains("Descents 1")
	assert_str(label.text).contains("Today 77")
	var play: Button = runner.find_child("Play")
	assert_str(play.text).is_equal("MENU_CONTINUE")
	Save.data = SaveMigrations.defaults()


func test_fresh_save_shows_no_records_and_a_live_mine() -> void:
	Save.data = SaveMigrations.defaults()
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var label: Label = runner.find_child("BestScore")
	assert_str(label.text).is_empty()
	var play: Button = runner.find_child("Play")
	assert_str(play.text).is_equal("MENU_PLAY")
	var world: MenuWorld = runner.find_child("Backdrop")
	assert_int(world.sim.ticks).is_greater(0)
	assert_int(world.sim.light.explored_count()).is_greater(10)


func test_contracts_open_from_the_menu_and_locked_ones_do_not_start() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	var screen: ContractsScreen = runner.find_child("ContractsScreen")
	assert_object(screen).is_not_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(screen.card(0))
	assert_bool(screen.is_open(0)).is_true()
	assert_bool(screen.is_open(ContractTable.find("gate"))).is_false()
	var started: Array[int] = []
	screen.picked.connect(func(contract: int) -> void: started.append(contract))
	screen.card(ContractTable.find("gate")).pressed.emit()
	assert_array(started).is_empty()
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("ContractsScreen", true, false)).is_null()
	assert_str(_focused()).is_equal("Contracts")


func test_the_first_launch_asks_for_language_and_comfort_once() -> void:
	Settings.data.first_launch_done = false
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(4)
	var screen: SettingsScreen = runner.find_child("SettingsScreen", true, false)
	assert_object(screen).is_not_null()
	assert_bool(screen.first_launch).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_instanceof(OptionCycle)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_bool(Settings.data.first_launch_done).is_true()
	assert_str(_focused()).is_equal("Play")


func test_ledger_and_credits_open_and_close_with_the_pad() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	for step: int in 3:
		await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Ledger")
	await _pad(runner, JOY_BUTTON_A)
	var ledger: LedgerScreen = runner.find_child("LedgerScreen", true, false)
	assert_object(ledger).is_not_null()
	# The menu steps out, so its title does not show through behind the page.
	var menu: Node = runner.scene()
	assert_bool(menu.call("is_covered")).is_true()
	assert_str(_focused()).is_equal(AchievementTable.IDS[0])
	await _pad(runner, JOY_BUTTON_DPAD_DOWN)
	assert_str(_focused()).is_equal(AchievementTable.IDS[1])
	await _pad(runner, JOY_BUTTON_B)
	await runner.simulate_frames(3)
	assert_str(_focused()).is_equal("Ledger")
	await runner.simulate_frames(20, 20)
	assert_bool(menu.call("is_covered")).is_false()
	for step: int in 2:
		await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Credits")
	await _key(runner, KEY_ENTER)
	var credits: CreditsScreen = runner.find_child("CreditsScreen", true, false)
	assert_object(credits).is_not_null()
	await runner.simulate_frames(5)
	# Every block has room and text: the roll is not an empty page under the title.
	var made: Label = credits.find_child("CREDITS_MADE_TEXT", true, false)
	assert_object(made).is_not_null()
	assert_float(made.size.y).is_greater(10.0)
	# The full licences are one press to the left of the way back.
	await _key(runner, KEY_LEFT)
	assert_str(_focused()).is_equal("Licences")
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(5)
	assert_object(runner.find_child("LicencesScreen", true, false)).is_not_null()
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_str(_focused()).is_equal("Licences")
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_str(_focused()).is_equal("Credits")


## A demo player has a way to the store from the menu. On app id 480 there is no page of the
## full game yet: a toast says so and nothing opens.
func test_the_demo_menu_leads_to_the_store_page() -> void:
	var full: Entitlements = Platform.entitlements
	Platform.entitlements = Entitlements.new(
		Platform.backend,
		Platform.iap,
		Entitlements.Model.PREMIUM,
		true,
		GameConfig.DLC_APP_IDS,
		GameConfig.FULL_UNLOCK_PRODUCT
	)
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var store: Button = runner.find_child("Store", true, false)
	assert_bool(store.visible).is_true()
	# The store takes the place of the weekly dig, which a demo cannot play.
	var weekly: Button = runner.find_child("Weekly", true, false)
	assert_bool(weekly.visible).is_false()
	await _key(runner, KEY_DOWN)
	assert_str(_focused()).is_equal("Store")
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(2)
	assert_array(Array(SceneRouter.toasts_pending())).contains(["DEMO_STORE_LATER"])
	Platform.entitlements = full


func test_the_full_game_menu_has_no_store_button() -> void:
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(3)
	var store: Button = runner.find_child("Store", true, false)
	assert_bool(store.visible).is_false()


## On a phone every button of the menu is tall enough for a finger, on the screen, off the others,
## also with the weekly dig open and in the demo; keys and pads still get to all of them.
func test_the_menu_of_a_phone_is_made_for_fingers() -> void:
	Mobile.pretend_phone(true)
	var veteran: Profile = Profile.new()
	veteran.deepest_layer = DemoRules.WALL_LAYER
	Save.data["mine"] = veteran.to_dict()
	var full: Entitlements = Platform.entitlements
	for demo: bool in [false, true]:
		Platform.entitlements = Entitlements.new(
			Platform.backend,
			Platform.iap,
			Entitlements.Model.PREMIUM,
			demo,
			GameConfig.DLC_APP_IDS,
			GameConfig.FULL_UNLOCK_PRODUCT
		)
		var runner: GdUnitSceneRunner = scene_runner(MENU)
		await runner.simulate_frames(6)
		var screen: Rect2 = get_viewport().get_visible_rect()
		var page: PhonePage = runner.find_child("PhonePage", true, false)
		var taken: Array[Rect2] = []
		for id: String in _menu_buttons(demo):
			var button: Button = runner.find_child(id, true, false)
			var rect: Rect2 = button.get_global_rect()
			assert_bool(button.is_visible_in_tree()).override_failure_message(id).is_true()
			assert_bool(screen.encloses(rect)).override_failure_message(id).is_true()
			assert_float(button.size.y).is_greater_equal(PhonePage.BUTTON_HEIGHT)
			for other: Rect2 in taken:
				assert_bool(rect.intersects(other)).override_failure_message(id).is_false()
			taken.append(rect)
		assert_float(page.zoom()).is_greater_equal(1.0)
		assert_str(_focused()).is_equal("Play")
		var seen: Array[String] = ["Play"]
		for key: Key in [KEY_DOWN, KEY_DOWN, KEY_RIGHT, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_DOWN]:
			await _key(runner, key)
			if not seen.has(_focused()):
				seen.append(_focused())
		assert_array(seen).contains(["Contracts"])
		assert_int(seen.size()).is_greater(4)
		runner.scene().queue_free()
		await get_tree().process_frame
	Platform.entitlements = full
	Save.data["mine"] = {}


func _menu_buttons(demo: bool) -> Array[String]:
	var ids: Array[String] = ["Play", "Contracts", "Daily", "Ledger", "Settings", "Credits", "Quit"]
	ids.append("Store" if demo else "Weekly")
	return ids


## Every row of the phone's settings can be reached with keys, and stands in sight then.
func test_keys_reach_every_row_of_the_phone_settings() -> void:
	Mobile.pretend_phone(true)
	var runner: GdUnitSceneRunner = scene_runner(MENU)
	await runner.simulate_frames(4)
	(runner.find_child("Settings", true, false) as Button).pressed.emit()
	await runner.simulate_frames(4)
	var screen: SettingsScreen = runner.find_child("SettingsScreen", true, false)
	var scroll: ScrollContainer = screen.find_child("Scroll", true, false)
	var rows: int = 0
	while scroll.is_ancestor_of(get_viewport().gui_get_focus_owner()) and rows < 20:
		var row: Control = get_viewport().gui_get_focus_owner()
		assert_bool(scroll.get_global_rect().grow(1.0).encloses(row.get_global_rect())).is_true()
		rows += 1
		await _key(runner, KEY_DOWN)
		await runner.simulate_frames(2)
	# Three volumes, size, language, motion, shake, flashes, colors, vibration, play log.
	assert_int(rows).is_equal(12)
