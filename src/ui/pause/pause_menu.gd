class_name PauseMenu
extends Control
## Pause overlay. The owner pauses the tree and adds this with UiOverlay.open().

signal resumed
signal menu_requested
signal given_up

const SETTINGS_SCENE: PackedScene = preload("res://src/ui/settings/settings_screen.tscn")
## Relics named on the card, the rest are counted.
const MAX_RELICS: int = 4
## Rows of the controls: actions and their words, a key without a word belongs to the next.
const CONTROLS: Array[Array] = [
	[[&"move_left", &"move_down", &"move_right"], ["", "", "HINT_DIG"]],
	[[&"action_primary"], ["HINT_REEL"]],
	[[&"action_secondary"], ["HINT_PITON"]],
	[[&"use_dynamite"], ["HINT_DYNAMITE"]],
	[[&"send_runner"], ["HINT_SEND"]],
	[[&"strike_cable"], ["HINT_STRIKE"]],
	[[&"open_shop"], ["HINT_SHOP"]],
	[[&"pause"], ["HINT_RESUME"]],
]

## Shows the way out of a dive that cannot go on. Set it before adding the menu.
var can_give_up: bool = false
## What the player is asked to do in this mine, ready to read. Empty for nothing.
var task: String = ""
## The place he is in, or the heart on his cable, and its rule. Empty for nothing.
var place: String = ""
var rule: String = ""
## The mine being dug, for the card beside the buttons. cable below 0 leaves the card out.
var cable: int = -1
var shift: int = 0
var relics: PackedInt32Array = PackedInt32Array()

var _content: Container
var _panel: PanelContainer
var _resume: Button
var _controls: Control
var _accepts_input: bool = false


func _ready() -> void:
	name = "PauseMenu"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.dim(self, 0.78)
	_content = PhonePage.frame(self)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(620.0, 0.0)
	_panel.add_to_group(Toast.AVOID)
	_content.add_child(_panel)
	var sides: HBoxContainer = HBoxContainer.new()
	sides.add_theme_constant_override("separation", 36)
	_panel.add_child(sides)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	column.custom_minimum_size = Vector2(540.0, 0.0)
	sides.add_child(column)
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = "PAUSE_TITLE"
	title.uppercase = true
	column.add_child(title)
	if not rule.is_empty():
		_tell(column, &"AccentLabel", place).uppercase = true
		_tell(column, &"", rule)
	if not task.is_empty():
		_tell(column, &"DimLabel", task)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_RESUME"])
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, 8.0)
	column.add_child(gap)
	_resume = Parts.button(column, "PAUSE_RESUME", true)
	_resume.pressed.connect(resume)
	Parts.button(column, "MENU_SETTINGS", false).pressed.connect(_on_settings)
	Parts.button(column, "PAUSE_TO_MENU", false).pressed.connect(_on_menu)
	if can_give_up:
		var give_up: Button = Parts.button(column, "PAUSE_GIVE_UP", false)
		give_up.name = "GiveUp"
		give_up.pressed.connect(_on_give_up)
	var gap2: Control = Control.new()
	gap2.custom_minimum_size = Vector2(0.0, 8.0)
	gap2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap2)
	column.add_child(hints)
	if cable >= 0:
		_build_side(sides)
	UiOverlay.focus(_resume)
	Juice.fade_in(self, 0.14)
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.2, 0.94)
	_accepts_input = true


## A text that is ready to read, in as many lines as it needs.
func _tell(column: VBoxContainer, variation: StringName, words: String) -> Label:
	var about: Label = Parts.label(column, variation, words)
	about.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(540.0, 0.0)
	return about


## The list of controls, for tests. Hidden on touch, where the screen shows them.
func controls() -> Control:
	return _controls


## The mine being dug and the controls, so a player back after a break knows where he is.
func _build_side(sides: HBoxContainer) -> void:
	var side: VBoxContainer = VBoxContainer.new()
	side.add_theme_constant_override("separation", 12)
	side.custom_minimum_size = Vector2(560.0, 0.0)
	sides.add_child(side)
	Parts.label(side, &"SectionLabel", "PAUSE_MINE").uppercase = true
	var mine: PanelContainer = PanelContainer.new()
	mine.theme_type_variation = &"RowPanel"
	side.add_child(mine)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	mine.add_child(rows)
	_thing(rows, Emblem.cable(cable), CableTable.name_key(cable), Palette.TEXT)
	_fact(rows, HudIcon.Kind.SHIFT, ShiftTable.name_key(shift), Palette.TEXT)
	if relics.is_empty():
		_fact(rows, HudIcon.Kind.RELIC, "PAUSE_RELICS_NONE", Palette.TEXT_DIM)
	for at: int in mini(relics.size(), MAX_RELICS):
		var relic: int = relics[at]
		_thing(rows, Emblem.relic(relic), RelicTable.name_key(relic), Palette.ACCENT)
	if relics.size() > MAX_RELICS:
		var more: String = Phrase.count("PAUSE_MORE", relics.size() - MAX_RELICS)
		var label: Label = Parts.label(rows, &"DimLabel", more)
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	side.add_child(box)
	_controls = box
	Parts.label(box, &"SectionLabel", "SETTINGS_CONTROLS").uppercase = true
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for line: Array in CONTROLS:
		var bar: HintBar = HintBar.new()
		var listed: Array = line[0]
		var words: Array = line[1]
		var actions: Array[StringName] = []
		actions.assign(listed)
		var labels: Array[String] = []
		labels.assign(words)
		bar.set_hints(actions, labels)
		grid.add_child(bar)
	box.visible = InputHints.device != InputGlyphs.Device.TOUCH
	Events.input_device_changed.connect(_on_device_changed)


func _on_device_changed(device: int) -> void:
	if is_instance_valid(_controls):
		_controls.visible = device != InputGlyphs.Device.TOUCH


func _fact(parent: Control, icon: HudIcon.Kind, text: String, color: Color) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	row.add_child(HudIcon.create(icon, 32.0))
	var label: Label = Parts.label(row, &"", text)
	label.add_theme_color_override("font_color", color)


## A line with the picture of a cable or a relic.
func _thing(parent: Control, picture: ImageTexture, text: String, color: Color) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	row.add_child(Emblem.create(picture, 40.0))
	Parts.label(row, &"", text).add_theme_color_override("font_color", color)


func _unhandled_input(event: InputEvent) -> void:
	if not _accepts_input:
		return
	if _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		resume()


func resume() -> void:
	if is_queued_for_deletion():
		return
	UiOverlay.close(self)
	resumed.emit()


func resume_button() -> Button:
	return _resume


func _on_settings() -> void:
	var screen: Control = SETTINGS_SCENE.instantiate()
	UiOverlay.open(_content, screen, self)


func _on_give_up() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"PAUSE_GIVE_UP_TITLE", "PAUSE_GIVE_UP_TEXT", "PAUSE_GIVE_UP"
	)
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(
		func(confirmed: bool) -> void:
			if confirmed:
				resume()
				given_up.emit()
	)


func _on_menu() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"PAUSE_TO_MENU_TITLE", "PAUSE_TO_MENU_TEXT", "PAUSE_TO_MENU_CONFIRM"
	)
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_menu_answer)


func _on_menu_answer(confirmed: bool) -> void:
	if confirmed:
		menu_requested.emit()
