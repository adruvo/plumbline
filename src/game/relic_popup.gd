class_name RelicPopup
extends Control
## A found relic: its name and what it changes for the rest of this mine.

signal closed

var relic: int = 0

var _button: Button
var _panel: PanelContainer


func _ready() -> void:
	name = "RelicPopup"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(760.0, 0.0)
	center.add_child(_panel)
	var column: VBoxContainer = VBoxContainer.new()
	_panel.add_child(column)
	var caption: Label = Label.new()
	caption.theme_type_variation = &"SectionLabel"
	caption.text = "RELIC_FOUND"
	caption.uppercase = true
	column.add_child(caption)
	var row: HBoxContainer = HBoxContainer.new()
	column.add_child(row)
	row.add_child(HudIcon.create(HudIcon.Kind.RELIC, 84.0))
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = RelicTable.name_key(relic)
	title.uppercase = true
	title.add_theme_color_override("font_color", Palette.ACCENT_BRIGHT)
	row.add_child(title)
	var text: Label = Label.new()
	text.text = RelicTable.text_key(relic)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(660.0, 0.0)
	column.add_child(text)
	var hint: Label = Label.new()
	hint.theme_type_variation = &"DimLabel"
	hint.text = "RELIC_HINT"
	column.add_child(hint)
	_button = Button.new()
	_button.theme_type_variation = &"PrimaryButton"
	_button.text = "RELIC_CONTINUE"
	_button.custom_minimum_size = Vector2(0.0, 80.0)
	_button.pressed.connect(close)
	column.add_child(_button)
	UiOverlay.focus(_button)
	Juice.fade_in(self, 0.15)
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.3, 0.8)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.play_ui(&"ui_confirm")
	UiOverlay.close(self)
	closed.emit()


func continue_button() -> Button:
	return _button
