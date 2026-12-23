extends GdUnitTestSuite
## The autoloads are thin, these tests prove they push values into the engine.

var _dir: String
var _device_changes: Array[int] = []
var _toasts: Array[String] = []


func before() -> void:
	_dir = create_temp_dir("autoloads")


func before_test() -> void:
	_device_changes = []
	_toasts = []
	var settings_path: String = _dir.path_join("settings.cfg")
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	Settings.use_path(settings_path)
	SaveStore.new(_dir.path_join("save.json")).delete_all()
	Save.use_path(_dir.path_join("save.json"))


func after() -> void:
	Settings.use_path(_dir.path_join("unused.cfg"))
	Settings.set_language("en")
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func _on_device(device: int) -> void:
	_device_changes.append(device)


func _on_toast(text: String) -> void:
	_toasts.append(text)


func _bus_db(bus: StringName) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))


func test_audio_bus_layout() -> void:
	for bus: StringName in [&"Master", &"Music", &"SFX", &"UI"]:
		assert_int(AudioServer.get_bus_index(bus)).is_greater_equal(0)
	assert_str(String(AudioServer.get_bus_send(AudioServer.get_bus_index(&"UI")))).is_equal(
		"Master"
	)


func test_volume_settings_reach_the_buses() -> void:
	Settings.set_master_volume(0.5)
	Settings.set_music_volume(0.25)
	Settings.set_sfx_volume(0.0)
	assert_float(_bus_db(&"Master")).is_equal_approx(linear_to_db(0.5), 0.01)
	assert_float(_bus_db(&"Music")).is_equal_approx(linear_to_db(0.25), 0.01)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX"))).is_true()
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"UI"))).is_true()
	Settings.set_sfx_volume(1.0)
	assert_bool(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX"))).is_false()
	Settings.set_master_volume(9.0)
	assert_float(Settings.data.master_volume).is_equal(1.0)


func test_simple_settings_apply() -> void:
	Settings.set_ui_scale(1.25)
	assert_float(get_tree().root.content_scale_factor).is_equal_approx(1.25, 0.001)
	Settings.set_ui_scale(1.0)
	Settings.set_reduced_motion(true)
	assert_bool(Juice.reduced_motion).is_true()
	Settings.set_reduced_motion(false)
	Settings.set_color_safe_palette(true)
	assert_bool(Palette.color_safe).is_true()
	Settings.set_color_safe_palette(false)
	Settings.set_screen_shake(0.3)
	assert_float(Settings.data.screen_shake).is_equal_approx(0.3, 0.001)
	Settings.set_vsync(false)
	assert_bool(Settings.data.vsync).is_false()
	Settings.set_window_mode(SettingsData.WindowMode.WINDOWED)
	assert_int(Settings.data.window_mode).is_equal(SettingsData.WindowMode.WINDOWED)


func test_f11_and_alt_enter_switch_the_window() -> void:
	assert_int(Settings.data.window_mode).is_equal(SettingsData.WindowMode.WINDOWED)
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_F11
	Settings._input(key)
	assert_int(Settings.data.window_mode).is_equal(SettingsData.WindowMode.BORDERLESS_FULLSCREEN)
	key.keycode = KEY_ENTER
	Settings._input(key)
	assert_int(Settings.data.window_mode).is_equal(SettingsData.WindowMode.BORDERLESS_FULLSCREEN)
	key.alt_pressed = true
	Settings._input(key)
	assert_int(Settings.data.window_mode).is_equal(SettingsData.WindowMode.WINDOWED)


func test_language_setting_changes_locale() -> void:
	Settings.set_language("sk")
	assert_str(TranslationServer.get_locale()).is_equal("sk")
	assert_str(Settings.current_language()).is_equal("sk")
	Settings.set_language("en")
	assert_str(tr("MENU_QUIT")).is_equal("Quit")


func test_settings_persist_and_are_applied_on_load() -> void:
	Settings.set_master_volume(0.4)
	Settings.set_language("sk")
	assert_int(Settings.save()).is_equal(OK)
	Settings.use_path(_dir.path_join("other.cfg"))
	assert_float(Settings.data.master_volume).is_equal(1.0)
	Settings.use_path(_dir.path_join("settings.cfg"))
	assert_float(Settings.data.master_volume).is_equal_approx(0.4, 0.001)
	assert_float(_bus_db(&"Master")).is_equal_approx(linear_to_db(0.4), 0.01)
	assert_str(TranslationServer.get_locale()).is_equal("sk")


func test_rebind_replaces_only_the_same_device_kind() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_K
	Settings.rebind(&"action_primary", key)
	assert_str(InputGlyphs.action_text(&"action_primary", InputGlyphs.Device.KEYBOARD)).is_equal(
		"K"
	)
	assert_str(InputGlyphs.action_text(&"action_primary", InputGlyphs.Device.GAMEPAD)).is_equal("A")
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_Y
	Settings.rebind(&"action_primary", pad)
	assert_str(InputGlyphs.action_text(&"action_primary", InputGlyphs.Device.GAMEPAD)).is_equal("Y")
	assert_str(InputGlyphs.action_text(&"action_primary", InputGlyphs.Device.KEYBOARD)).is_equal(
		"K"
	)
	Settings.rebind(&"no_such_action", key)


## A key taken from another action hands that action the old key, so none is left without.
func test_rebind_swaps_a_key_that_another_action_had() -> void:
	Settings.reset_bindings()
	var dynamite: String = InputGlyphs.action_text(&"use_dynamite", InputGlyphs.Device.KEYBOARD)
	var piton: String = InputGlyphs.action_text(&"action_secondary", InputGlyphs.Device.KEYBOARD)
	var copy: InputEventKey = InputEventKey.new()
	for event: InputEvent in InputMap.action_get_events(&"use_dynamite"):
		if event is InputEventKey:
			var found: InputEventKey = event
			copy.physical_keycode = found.physical_keycode
			copy.keycode = found.keycode
			break
	Settings.rebind(&"action_secondary", copy)
	assert_str(InputGlyphs.action_text(&"action_secondary", InputGlyphs.Device.KEYBOARD)).is_equal(
		dynamite
	)
	assert_str(InputGlyphs.action_text(&"use_dynamite", InputGlyphs.Device.KEYBOARD)).is_equal(
		piton
	)
	# The stick stays on a move when a pad button is bound to it.
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_LEFT_SHOULDER
	Settings.rebind(&"move_up", pad)
	var kinds: Array[String] = []
	for event: InputEvent in InputMap.action_get_events(&"move_up"):
		kinds.append(event.get_class())
	assert_bool(kinds.has("InputEventJoypadMotion")).is_true()
	Settings.reset_bindings()


func test_fewer_flashes_reach_the_juice() -> void:
	Settings.set_fewer_flashes(true)
	assert_bool(Juice.fewer_flashes).is_true()
	Settings.set_fewer_flashes(false)
	assert_bool(Juice.fewer_flashes).is_false()


func test_bindings_survive_save_and_reset_restores_defaults() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_P
	Settings.rebind(&"pause", key)
	Settings.save()
	Settings.use_path(_dir.path_join("other.cfg"))
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.KEYBOARD)).is_equal("Escape")
	Settings.use_path(_dir.path_join("settings.cfg"))
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.KEYBOARD)).is_equal("P")
	Settings.reset_bindings()
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.KEYBOARD)).is_equal("Escape")
	assert_str(InputGlyphs.action_text(&"pause", InputGlyphs.Device.GAMEPAD)).is_equal("Start")


func test_reset_to_defaults() -> void:
	Settings.set_master_volume(0.1)
	Settings.set_reduced_motion(true)
	Settings.reset_to_defaults()
	assert_float(Settings.data.master_volume).is_equal(1.0)
	assert_bool(Juice.reduced_motion).is_false()
	assert_float(_bus_db(&"Master")).is_equal_approx(0.0, 0.01)


func test_save_autoload_round_trip() -> void:
	assert_int(SaveProfile.best_score(Save.data)).is_equal(0)
	SaveProfile.record_run(Save.data, 33, 33)
	assert_int(Save.save_game()).is_equal(OK)
	Save.data = {}
	Save.load_game()
	assert_int(SaveProfile.best_score(Save.data)).is_equal(33)


func test_save_autoload_reports_recovery_with_a_toast() -> void:
	Events.toast_requested.connect(_on_toast)
	DirAccess.copy_absolute("res://test/fixtures/saves/corrupt.json", _dir.path_join("save.json"))
	Save.load_game()
	await get_tree().process_frame
	await get_tree().process_frame
	Events.toast_requested.disconnect(_on_toast)
	assert_array(_toasts).contains(["TOAST_SAVE_RESET"])
	assert_int(SaveProfile.best_score(Save.data)).is_equal(0)


func test_audio_has_placeholder_sounds_and_plays() -> void:
	for sound: StringName in [&"ui_hover", &"ui_click", &"ui_confirm", &"ui_back", &"pickup"]:
		assert_bool(Audio.has_sound(sound)).is_true()
	Audio.play_ui(&"ui_click")
	Audio.play_sfx(&"pickup", 0.1)
	Audio.quiet_ui(0.01)
	Audio.play_ui(&"ui_hover")
	Audio.register(&"custom", SfxSynth.click())
	assert_bool(Audio.has_sound(&"custom")).is_true()
	Audio.register_all(MineSounds.all())
	assert_bool(Audio.has_sound(&"boom")).is_true()
	assert_object(Audio.stream_of(&"reel")).is_not_null()
	assert_object(Audio.stream_of(&"nothing")).is_null()
	Audio.play_sfx_pitched(&"ore", MineSounds.streak_pitch(3), -3.0)
	Audio.play_sfx_pitched(&"nothing", 1.0)


func test_music_is_only_rendered_when_there_is_a_sound_device() -> void:
	var before: StringName = Audio.music.current()
	Audio.music.play(MusicBook.MENU)
	var silent: bool = AudioServer.get_driver_name() == "Dummy"
	assert_bool(Audio.music.current() == &"").is_equal(silent)
	if not silent and before == &"":
		Audio.music.stop(0.0)


func test_loud_sounds_push_the_music_down() -> void:
	Audio.play_sfx(&"boom")
	Audio.music.advance(0.2)
	assert_float(Audio.music.loudness()).is_less(0.5)
	for step: int in 30:
		Audio.music.advance(0.1)
	assert_float(Audio.music.loudness()).is_equal_approx(1.0, 0.001)


func test_buttons_get_ui_sounds_automatically() -> void:
	var button: Button = auto_free(Button.new())
	add_child(button)
	assert_bool(button.pressed.is_connected(Audio.play_ui)).is_true()


func test_input_hints_follow_last_device() -> void:
	Events.input_device_changed.connect(_on_device)
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)
	assert_str(InputHints.glyph(&"ui_accept")).is_equal("A")
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	assert_str(InputHints.glyph(&"ui_accept")).is_equal("Enter")
	Events.input_device_changed.disconnect(_on_device)
	assert_array(_device_changes).is_equal(
		[InputGlyphs.Device.GAMEPAD, InputGlyphs.Device.KEYBOARD]
	)


func test_scene_router_knows_existing_scenes() -> void:
	assert_bool(ResourceLoader.exists(SceneRouter.MAIN_MENU)).is_true()
	assert_bool(ResourceLoader.exists(SceneRouter.GAME)).is_true()
	assert_bool(SceneRouter.is_transitioning).is_false()
	assert_str(str(ProjectSettings.get_setting("application/run/main_scene"))).is_equal(
		SceneRouter.MAIN_MENU
	)


func test_toast_shows_message_from_event_bus() -> void:
	Events.toast_requested.emit("TOAST_NEW_BEST")
	assert_array(SceneRouter.toasts_pending()).contains(["TOAST_NEW_BEST"])
	# Twice the same is shown once.
	Events.toast_requested.emit("TOAST_NEW_BEST")
	var shown: int = 0
	for text: String in SceneRouter.toasts_pending():
		shown += 1 if text == "TOAST_NEW_BEST" else 0
	assert_int(shown).is_equal(1)


func test_toast_never_lies_over_a_panel() -> void:
	var toast: Vector2 = Vector2(400.0, 70.0)
	var screen: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)
	# Nothing in the way: the top middle.
	var free: Rect2 = Toast.spot(toast, screen, [])
	assert_vector(free.position).is_equal(Vector2(760.0, Toast.TOP_MARGIN))
	# A panel that reaches the top: under it.
	var tall: Array[Rect2] = [Rect2(510.0, 40.0, 900.0, 800.0)]
	var below: Rect2 = Toast.spot(toast, screen, tall)
	assert_float(below.position.y).is_greater(840.0)
	# A phone with a panel from top to bottom: beside it, inside the safe area.
	var phone: Rect2 = Rect2(90.0, 0.0, 1420.0, 680.0)
	var full: Array[Rect2] = [Rect2(495.0, 0.0, 610.0, 686.0)]
	var side: Rect2 = Toast.spot(Vector2(300.0, 60.0), phone, full)
	assert_vector(side.size).is_not_equal(Vector2.ZERO)
	assert_bool(phone.encloses(side)).is_true()
	assert_bool(full[0].intersects(side)).is_false()
	# No room anywhere: it waits.
	var wall: Array[Rect2] = [Rect2(100.0, 0.0, 1720.0, 1080.0)]
	assert_vector(Toast.spot(toast, screen, wall).size).is_equal(Vector2.ZERO)
