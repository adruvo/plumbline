class_name SettingsScreen
extends Control
## Settings overlay used from the main menu and the pause menu. Every change applies at
## once; the file is written when the screen closes.

signal closed

const UI_SCALES: Array[float] = [0.8, 0.9, 1.0, 1.1, 1.25, 1.5]
const WINDOW_MODES: PackedStringArray = [
	"SETTINGS_WINDOW_WINDOWED", "SETTINGS_WINDOW_BORDERLESS", "SETTINGS_WINDOW_FULLSCREEN"
]

## Rows built per frame while the page opens: laying out the words of all of them in one frame
## would be a visible stop.
const ROWS_PER_FRAME: int = 2

## The short version shown once at the first launch: language, size and the comfort options.
var first_launch: bool = false

var _first_control: Control
var _listening_action: StringName = &""
var _listening_button: Button
var _bind_buttons: Dictionary[StringName, Button] = {}
var _closing: bool = false
## Rows that are not there yet.
var _steps: Array[Callable] = []

@onready var _content: MarginContainer = %Content
@onready var _rows: VBoxContainer = %Rows
@onready var _hints: HintBar = %Hints
@onready var _reset: Button = %Reset
@onready var _back: Button = %Back
@onready var _header: Label = $Content/Panel/Column/Header
@onready var _panel: PanelContainer = %Panel
@onready var _scroll: ScrollContainer = %Scroll


func _ready() -> void:
	PhonePage.keep(_content)
	if PhonePage.active():
		# The whole width of the phone for the rows; the page is drawn larger instead.
		for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
			_content.add_theme_constant_override(side, 8)
		_panel.custom_minimum_size.x = 0.0
		_panel.size_flags_horizontal = Control.SIZE_FILL
		PhonePage.fill(_scroll)
		PhonePage.touch(_reset)
		PhonePage.touch(_back)
	else:
		_panel.add_to_group(Toast.AVOID)
	if first_launch:
		_header.text = "FIRST_TITLE"
		_reset.visible = false
		_back.text = "FIRST_START"
		_back.theme_type_variation = &"PrimaryButton"
	_build_rows()
	_back.pressed.connect(close)
	_reset.pressed.connect(_on_reset)
	_hints.set_hints(
		[&"ui_left", &"ui_accept", &"ui_cancel"], ["HINT_CHANGE", "HINT_SELECT", "HINT_BACK"]
	)
	Events.input_device_changed.connect(_on_device_changed)
	UiOverlay.focus(_first_control)
	Juice.fade_in(self, 0.16)
	Juice.slide_in(_content, Vector2(0.0, 40.0), 0.3)


func _input(event: InputEvent) -> void:
	if _listening_action == &"":
		return
	var is_key: bool = event is InputEventKey
	var is_pad: bool = event is InputEventJoypadButton
	if not (is_key or is_pad) or not event.is_pressed() or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	var action: StringName = _listening_action
	_listening_action = &""
	if not event.is_action(&"ui_cancel"):
		Settings.rebind(action, _clean_event(event))
		Audio.play_ui(&"ui_confirm")
	_refresh_bindings()


func _unhandled_input(event: InputEvent) -> void:
	if _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	if first_launch:
		Settings.finish_first_launch()
	Settings.save()
	UiOverlay.close(self)
	closed.emit()


func is_listening() -> bool:
	return _listening_action != &""


func _process(_delta: float) -> void:
	for row: int in mini(ROWS_PER_FRAME, _steps.size()):
		var step: Callable = _steps.pop_front()
		step.call()
	set_process(not _steps.is_empty())


func _build_rows() -> void:
	_steps.clear()
	if first_launch:
		_build_first_rows()
		return
	var data: SettingsData = Settings.data
	_section("SETTINGS_AUDIO")
	_first_control = _slider("SETTINGS_MASTER", data.master_volume, Settings.set_master_volume)
	# The rest comes while the page fades in.
	set_process(true)
	_later(_slider.bind("SETTINGS_MUSIC", data.music_volume, Settings.set_music_volume))
	_later(_slider.bind("SETTINGS_SFX", data.sfx_volume, Settings.set_sfx_volume))

	# Phones have no window, no vsync choice and no keys to rebind.
	var phone: bool = Mobile.is_phone()
	_later(_section.bind("SETTINGS_DISPLAY"))
	if not phone:
		var mode: int = int(data.window_mode)
		_later(_cycle.bind("SETTINGS_WINDOW_MODE", WINDOW_MODES, mode, _on_window_mode))
		_later(_switch.bind("SETTINGS_VSYNC", data.vsync, Settings.set_vsync))
	var size_now: int = _nearest_scale(data.ui_scale)
	_later(_cycle.bind("SETTINGS_UI_SCALE", _scale_names(), size_now, _on_ui_scale))
	_later(
		_switch.bind("SETTINGS_SIMPLE_EFFECTS", data.simple_effects, Settings.set_simple_effects)
	)

	_later(_section.bind("SETTINGS_ACCESSIBILITY"))
	_later(_languages)
	_later(
		_switch.bind("SETTINGS_REDUCED_MOTION", data.reduced_motion, Settings.set_reduced_motion)
	)
	_later(_switch.bind("SETTINGS_FLASHES", data.fewer_flashes, Settings.set_fewer_flashes))
	var safe: bool = data.color_safe_palette
	_later(_switch.bind("SETTINGS_COLOR_SAFE", safe, Settings.set_color_safe_palette))
	if phone:
		_later(_switch.bind("SETTINGS_HAPTICS", data.haptics, Settings.set_haptics))
		_build_playtest_rows()
		return

	_later(_section.bind("SETTINGS_CONTROLS"))
	for action: StringName in Settings.REMAPPABLE_ACTIONS:
		_later(_binding.bind(action))
	_later(_mouse_row)
	_later(_reset_row)
	_build_playtest_rows()


func _later(step: Callable) -> void:
	_steps.append(step)


## The play log, and in plain words what is in it and where it lies.
func _build_playtest_rows() -> void:
	_later(_section.bind("SETTINGS_PLAYTEST"))
	var on: bool = Settings.data.playtest_log
	# The words come first: whoever reaches the switch with a key has them above it.
	_later(_playtest_words)
	_later(_switch.bind("SETTINGS_PLAYTEST_LOG", on, Settings.set_playtest_log))
	if not Mobile.is_phone():
		_later(_playtest_folder)


func _playtest_words() -> void:
	var words: Label = Label.new()
	words.theme_type_variation = &"DimLabel"
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.name = "PlaytestWords"
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(words)
	_say_where_the_log_is()


## The folder stands in the middle of the words, so the engine cannot translate them by itself.
func _say_where_the_log_is() -> void:
	var words: Label = _rows.find_child("PlaytestWords", false, false)
	if words != null:
		words.text = tr("SETTINGS_PLAYTEST_TEXT").format({"folder": Playtest.folder()})


func _playtest_folder() -> void:
	var button: Button = Button.new()
	button.theme_type_variation = &"SmallButton"
	button.text = "SETTINGS_PLAYTEST_FOLDER"
	button.pressed.connect(Playtest.show_folder)
	_row("", button)


## The mouse needs no keys: it says here what it can do.
func _mouse_row() -> void:
	var words: Label = Label.new()
	words.theme_type_variation = &"DimLabel"
	words.text = "SETTINGS_MOUSE"
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(words)


func _reset_row() -> void:
	var reset_controls: Button = Button.new()
	reset_controls.theme_type_variation = &"SmallButton"
	reset_controls.text = "SETTINGS_RESET_CONTROLS"
	reset_controls.pressed.connect(_on_reset_controls)
	_row("", reset_controls)


static func _scale_names() -> PackedStringArray:
	var scales: PackedStringArray = PackedStringArray()
	for scale_option: float in UI_SCALES:
		scales.append(Phrase.percent(scale_option))
	return scales


## Language first, so the rest is read in it, then what makes the game easier to see and hold.
func _build_first_rows() -> void:
	var data: SettingsData = Settings.data
	var intro: Label = Label.new()
	intro.theme_type_variation = &"DimLabel"
	intro.text = "FIRST_TEXT"
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(intro)
	_first_control = _languages()
	if not Mobile.is_phone():
		_cycle("SETTINGS_WINDOW_MODE", WINDOW_MODES, int(data.window_mode), _on_window_mode)
	_cycle("SETTINGS_UI_SCALE", _scale_names(), _nearest_scale(data.ui_scale), _on_ui_scale)
	_switch("SETTINGS_REDUCED_MOTION", data.reduced_motion, Settings.set_reduced_motion)
	_switch("SETTINGS_FLASHES", data.fewer_flashes, Settings.set_fewer_flashes)
	_switch("SETTINGS_COLOR_SAFE", data.color_safe_palette, Settings.set_color_safe_palette)


func _section(title: String) -> void:
	var label: Label = Label.new()
	label.theme_type_variation = &"SectionLabel"
	label.text = title
	label.uppercase = true
	var holder: MarginContainer = MarginContainer.new()
	holder.add_theme_constant_override("margin_top", 18 if _rows.get_child_count() > 0 else 0)
	holder.add_theme_constant_override("margin_left", 8)
	holder.add_child(label)
	_rows.add_child(holder)


func _row(title: String, control: Control) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"RowPanel"
	var box: HBoxContainer = HBoxContainer.new()
	# A finger needs about 9 mm: on phones the rows are taller and the controls fill them.
	var phone: bool = Mobile.is_phone()
	box.custom_minimum_size = Vector2(0.0, 92.0 if phone else 60.0)
	panel.add_child(box)
	var label: Label = Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(label)
	control.size_flags_vertical = Control.SIZE_FILL if phone else Control.SIZE_SHRINK_CENTER
	box.add_child(control)
	_rows.add_child(panel)


func _slider(title: String, value: float, setter: Callable) -> HSlider:
	var holder: HBoxContainer = HBoxContainer.new()
	holder.add_theme_constant_override("separation", 20)
	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(380.0, 44.0)
	slider.size_flags_vertical = (
		Control.SIZE_FILL if Mobile.is_phone() else Control.SIZE_SHRINK_CENTER
	)
	holder.add_child(slider)
	var percent: Label = Label.new()
	percent.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	percent.custom_minimum_size = Vector2(96.0, 0.0)
	percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	percent.size_flags_vertical = Control.SIZE_FILL
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.text = Phrase.percent(value)
	holder.add_child(percent)
	slider.value_changed.connect(_on_slider_changed.bind(percent, setter))
	_row(title, holder)
	return slider


func _on_slider_changed(value: float, percent: Label, setter: Callable) -> void:
	percent.text = Phrase.percent(value)
	setter.call(value)
	Audio.play_ui(&"ui_hover")


func _switch(title: String, value: bool, setter: Callable) -> CheckButton:
	var toggle: CheckButton = CheckButton.new()
	toggle.button_pressed = value
	toggle.toggled.connect(setter)
	_row(title, toggle)
	return toggle


func _cycle(
	title: String, options: PackedStringArray, current: int, handler: Callable
) -> OptionCycle:
	var cycle: OptionCycle = OptionCycle.new()
	cycle.set_options(options, current)
	cycle.selected.connect(handler)
	_row(title, cycle)
	return cycle


## Every language by its own name, in the letters of that language.
func _languages() -> OptionCycle:
	var names: PackedStringArray = ["SETTINGS_LANGUAGE_SYSTEM"]
	for code: String in GameConfig.SUPPORTED_LOCALES:
		names.append(Languages.NAMES[code])
	var chosen: int = GameConfig.SUPPORTED_LOCALES.find(Settings.data.language) + 1
	var cycle: OptionCycle = _cycle("SETTINGS_LANGUAGE", names, chosen, _on_language)
	var tongues: PackedStringArray = [Settings.current_language()]
	tongues.append_array(GameConfig.SUPPORTED_LOCALES)
	cycle.speak(tongues)
	return cycle


func _binding(action: StringName) -> void:
	var button: Button = Button.new()
	button.theme_type_variation = &"SmallButton"
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.custom_minimum_size = Vector2(300.0, 52.0)
	button.pressed.connect(_on_bind_pressed.bind(action, button))
	_bind_buttons[action] = button
	_refresh_bindings()
	_row("ACTION_" + String(action).to_upper(), button)


func _refresh_bindings() -> void:
	for action: StringName in _bind_buttons:
		var button: Button = _bind_buttons[action]
		if action == _listening_action:
			button.text = tr("SETTINGS_PRESS_KEY")
			continue
		var device: int = InputHints.device
		if device == InputGlyphs.Device.TOUCH:
			device = InputGlyphs.Device.KEYBOARD
		var glyph: String = InputGlyphs.action_text(action, device, InputHints.family)
		button.text = glyph if not glyph.is_empty() else "-"


func _on_bind_pressed(action: StringName, button: Button) -> void:
	_listening_action = action
	_listening_button = button
	_refresh_bindings()


func _on_device_changed(_device: int) -> void:
	if not is_listening():
		_refresh_bindings()


func _on_window_mode(index: int) -> void:
	Settings.set_window_mode(index as SettingsData.WindowMode)


func _on_ui_scale(index: int) -> void:
	Settings.set_ui_scale(UI_SCALES[index])


func _on_language(index: int) -> void:
	Settings.set_language("" if index == 0 else GameConfig.SUPPORTED_LOCALES[index - 1])
	_refresh_bindings()
	_say_where_the_log_is()


func _on_reset_controls() -> void:
	Settings.reset_bindings()
	_refresh_bindings()
	Events.toast_requested.emit("TOAST_CONTROLS_RESET")


func _on_reset() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"SETTINGS_RESET_TITLE", "SETTINGS_RESET_TEXT", "SETTINGS_RESET_CONFIRM"
	)
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_reset_answer)


func _on_reset_answer(confirmed: bool) -> void:
	if not confirmed:
		return
	Settings.reset_to_defaults()
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_bind_buttons.clear()
	_build_rows()
	UiOverlay.focus(_first_control)
	Events.toast_requested.emit("TOAST_SETTINGS_RESET")


static func _nearest_scale(value: float) -> int:
	var best: int = 0
	for index: int in UI_SCALES.size():
		if absf(UI_SCALES[index] - value) < absf(UI_SCALES[best] - value):
			best = index
	return best


## Copy with only what identifies the binding, so the saved file stays small and stable.
static func _clean_event(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var source: InputEventKey = event
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = source.physical_keycode
		if key.physical_keycode == KEY_NONE:
			key.keycode = source.keycode
		return key
	if event is InputEventJoypadButton:
		var pad_source: InputEventJoypadButton = event
		var pad: InputEventJoypadButton = InputEventJoypadButton.new()
		pad.button_index = pad_source.button_index
		return pad
	return event
