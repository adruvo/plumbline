extends Node
## Loads, applies and saves player settings. Values live in SettingsData; this node only
## pushes them into the engine. Applied once at boot, then on every change.

const DEFAULT_PATH: String = "user://settings.cfg"
const BUS_MASTER: StringName = &"Master"
const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"
const BUS_UI: StringName = &"UI"
## Smaller than this the words of the panels run into each other.
const SMALLEST_WINDOW: Vector2i = Vector2i(960, 540)
## Actions the player may rebind. ui_* actions stay fixed so menus always work.
const REMAPPABLE_ACTIONS: Array[StringName] = [
	&"move_up",
	&"move_down",
	&"move_left",
	&"move_right",
	&"action_primary",
	&"action_secondary",
	&"use_dynamite",
	&"send_runner",
	&"strike_cable",
	&"open_shop",
	&"pause",
]

var data: SettingsData = SettingsData.new()

var _path: String = DEFAULT_PATH
var _platform_language: String = ""
var _default_bindings: Dictionary[StringName, Array] = {}


func _ready() -> void:
	for action: StringName in REMAPPABLE_ACTIONS:
		if InputMap.has_action(action):
			_default_bindings[action] = InputMap.action_get_events(action)
	var known: bool = data.load_from(_path) == OK
	if not known and not DevTools.is_automated():
		# A new player gets the whole screen; the first page asks whether that is right.
		data.window_mode = SettingsData.WindowMode.BORDERLESS_FULLSCREEN
	apply_all()


## F11 and Alt+Enter, as everywhere else. Here, before a focused button takes the Enter.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var enter: bool = key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER
	if key.keycode == KEY_F11 or (enter and key.alt_pressed):
		get_viewport().set_input_as_handled()
		toggle_fullscreen()


func toggle_fullscreen() -> void:
	var mode: SettingsData.WindowMode = SettingsData.WindowMode.WINDOWED
	if data.window_mode == mode:
		mode = SettingsData.WindowMode.BORDERLESS_FULLSCREEN
	set_window_mode(mode)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save()


## Switches the settings file (tests use a throwaway path) and reloads from it.
func use_path(file_path: String) -> void:
	_path = file_path
	data.reset()
	data.load_from(_path)
	apply_all()


func save() -> Error:
	return data.save_to(_path)


func reset_to_defaults() -> void:
	data.reset()
	apply_all()
	save()


func apply_all() -> void:
	_apply_audio()
	_apply_window()
	_apply_ui_scale()
	_apply_language()
	_apply_bindings()
	Juice.reduced_motion = data.reduced_motion
	Palette.color_safe = data.color_safe_palette
	Juice.fewer_flashes = data.fewer_flashes
	Juice.simple_effects = data.simple_effects
	Haptics.enabled = data.haptics
	Events.setting_changed.emit(&"")


func set_master_volume(value: float) -> void:
	data.master_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_changed(&"master_volume")


func set_music_volume(value: float) -> void:
	data.music_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_changed(&"music_volume")


func set_sfx_volume(value: float) -> void:
	data.sfx_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_changed(&"sfx_volume")


func set_window_mode(mode: SettingsData.WindowMode) -> void:
	data.window_mode = mode
	_apply_window()
	_changed(&"window_mode")


func set_vsync(enabled: bool) -> void:
	data.vsync = enabled
	_apply_window()
	_changed(&"vsync")


func set_ui_scale(value: float) -> void:
	data.ui_scale = clampf(value, SettingsData.UI_SCALE_MIN, SettingsData.UI_SCALE_MAX)
	_apply_ui_scale()
	_changed(&"ui_scale")


func set_language(locale: String) -> void:
	data.language = locale
	_apply_language()
	_changed(&"language")


func set_reduced_motion(enabled: bool) -> void:
	data.reduced_motion = enabled
	Juice.reduced_motion = enabled
	_changed(&"reduced_motion")


func set_color_safe_palette(enabled: bool) -> void:
	data.color_safe_palette = enabled
	Palette.color_safe = enabled
	_changed(&"color_safe_palette")


func set_fewer_flashes(enabled: bool) -> void:
	data.fewer_flashes = enabled
	Juice.fewer_flashes = enabled
	_changed(&"fewer_flashes")


func set_simple_effects(enabled: bool) -> void:
	data.simple_effects = enabled
	Juice.simple_effects = enabled
	_changed(&"simple_effects")


## The first launch screen was answered; it does not come again.
func finish_first_launch() -> void:
	data.first_launch_done = true
	_changed(&"first_launch_done")
	save()


func set_haptics(on: bool) -> void:
	data.haptics = on
	Haptics.enabled = on
	if on:
		Haptics.play(Haptics.Kind.LIGHT)
	_changed(&"haptics")


## The autoload Playtest hears of it and starts or ends the file.
func set_playtest_log(on: bool) -> void:
	data.playtest_log = on
	_changed(&"playtest_log")


## Language in use right now ("en", "sk").
func current_language() -> String:
	return data.resolve_language(OS.get_locale(), GameConfig.SUPPORTED_LOCALES, _platform_language)


## The platform starts after the settings and may know better what the player reads.
func hear_platform(language: String) -> void:
	if language != _platform_language:
		_platform_language = language
		_apply_language()


## Replaces the binding of one device kind (keyboard or gamepad) for an action and keeps
## the bindings of the other kind.
func rebind(action: StringName, event: InputEvent) -> void:
	if not InputMap.has_action(action):
		return
	# Only the same kind of input is replaced: a new pad button keeps the stick, a new key
	# keeps the pad.
	var kept: Array[InputEvent] = []
	var before: Array[InputEvent] = []
	for existing: InputEvent in InputMap.action_get_events(action):
		if existing.get_class() == event.get_class():
			before.append(existing)
		else:
			kept.append(existing)
	kept.append(event)
	data.set_binding(action, kept)
	# Another action that had this key gets the old one of this action, so none is left
	# without a key.
	for other: StringName in REMAPPABLE_ACTIONS:
		if other == action or not InputMap.has_action(other):
			continue
		var events: Array[InputEvent] = InputMap.action_get_events(other)
		var swapped: Array[InputEvent] = []
		var changed: bool = false
		for existing: InputEvent in events:
			if existing.is_match(event, true):
				changed = true
				swapped.append_array(before)
			else:
				swapped.append(existing)
		if changed:
			data.set_binding(other, swapped)
	_apply_bindings()
	_changed(&"input_bindings")


func reset_bindings() -> void:
	data.clear_bindings()
	_apply_bindings()
	_changed(&"input_bindings")


func _changed(key: StringName) -> void:
	Events.setting_changed.emit(key)


func _apply_audio() -> void:
	_set_bus(BUS_MASTER, data.master_volume)
	_set_bus(BUS_MUSIC, data.music_volume)
	_set_bus(BUS_SFX, data.sfx_volume)
	_set_bus(BUS_UI, data.sfx_volume)


func _set_bus(bus: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)))


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile"):
		return
	if _window_is_embedded():
		return
	DisplayServer.window_set_min_size(SMALLEST_WINDOW)
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
	match data.window_mode:
		SettingsData.WindowMode.BORDERLESS_FULLSCREEN:
			mode = DisplayServer.WINDOW_MODE_FULLSCREEN
		SettingsData.WindowMode.EXCLUSIVE_FULLSCREEN:
			mode = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	var current: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var is_full: bool = (
		current == DisplayServer.WINDOW_MODE_FULLSCREEN
		or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	# Leave maximized / user sized windows alone when the setting says windowed.
	if mode != current and (mode != DisplayServer.WINDOW_MODE_WINDOWED or is_full):
		DisplayServer.window_set_mode(mode)
	if mode == DisplayServer.WINDOW_MODE_WINDOWED and not DevTools.is_automated():
		_fit_window()
	var vsync: DisplayServer.VSyncMode = (
		DisplayServer.VSYNC_ENABLED if data.vsync else DisplayServer.VSYNC_DISABLED
	)
	if DisplayServer.window_get_vsync_mode() != vsync:
		DisplayServer.window_set_vsync_mode(vsync)


## A window larger than a small screen would hide its own title bar and the lower buttons.
func _fit_window() -> void:
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	var screen: int = DisplayServer.window_get_current_screen()
	var free: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	var now: Vector2i = DisplayServer.window_get_size()
	if now.x <= free.size.x and now.y <= free.size.y:
		return
	var fit: Vector2i = Vector2i(Vector2(free.size) * 0.85)
	DisplayServer.window_set_size(fit)
	DisplayServer.window_set_position(free.position + (free.size - fit) / 2)


func _window_is_embedded() -> bool:
	return Engine.is_embedded_in_editor()


func _apply_ui_scale() -> void:
	get_tree().root.content_scale_factor = data.ui_scale


func _apply_language() -> void:
	var language: String = current_language()
	WorldFonts.apply(language)
	TranslationServer.set_locale(language)


func _apply_bindings() -> void:
	for action: StringName in _default_bindings:
		var events: Array = _default_bindings[action]
		var key: String = String(action)
		if data.input_bindings.has(key):
			events = data.input_bindings[key]
		InputMap.action_erase_events(action)
		for item: Variant in events:
			if item is InputEvent:
				var event: InputEvent = item
				InputMap.action_add_event(action, event)
