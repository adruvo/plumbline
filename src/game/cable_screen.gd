class_name CableScreen
extends Control
## The choice before a mine: which cable to hang on. Three cards with a moving picture,
## what it does well and what it costs the player.

## The profile already owns the cable and has it picked.
signal chosen(cable: int)

const CARD: Vector2 = Vector2(540.0, 700.0)

var profile: Profile
var full_game: bool = true

var _panel: VBoxContainer
var _cards: Array[Button] = []


func _ready() -> void:
	name = "CableScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	SafeArea.keep(center)
	add_child(center)
	_panel = VBoxContainer.new()
	_panel.add_theme_constant_override("separation", 20)
	center.add_child(_panel)
	_build_header()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_panel.add_child(row)
	for cable: int in CableTable.COUNT:
		var button: Button = _build_card(cable)
		row.add_child(button)
		_cards.append(button)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept"], ["HINT_TAKE"])
	_panel.add_child(hints)
	UiOverlay.focus(_cards[_allowed_cable()])
	Juice.fade_in(self, 0.18)
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.25, 0.94)


## Back keeps the cable of the last mine.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		pick(_allowed_cable())


func card(cable: int) -> Button:
	return _cards[cable]


func pick(cable: int) -> void:
	if is_queued_for_deletion():
		return
	if not DemoRules.cable_allowed(cable, full_game) or not profile.take_cable(cable):
		var button: Button = _cards[cable]
		button.pivot_offset = button.size * 0.5
		Juice.punch(button, -0.03, 0.2)
		Audio.play_ui(&"ui_error")
		return
	Audio.play_ui(&"ui_confirm")
	UiOverlay.close(self)
	chosen.emit(cable)


func _allowed_cable() -> int:
	var allowed: bool = DemoRules.cable_allowed(profile.cable, full_game)
	return profile.cable if allowed else CableTable.LINE


func _build_header() -> void:
	var header: HBoxContainer = HBoxContainer.new()
	_panel.add_child(header)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", -6)
	header.add_child(titles)
	_label(titles, &"HeaderLabel", "CABLE_TITLE").uppercase = true
	_label(titles, &"DimLabel", "CABLE_SUB")
	var purse: PanelContainer = PanelContainer.new()
	purse.theme_type_variation = &"HudPanel"
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(purse)
	var row: HBoxContainer = HBoxContainer.new()
	purse.add_child(row)
	row.add_child(HudIcon.create(HudIcon.Kind.COIN, 42.0))
	var money: Label = _label(row, &"GoldLabel", str(profile.money))
	money.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _build_card(cable: int) -> Button:
	var button: Button = Button.new()
	button.name = "Cable_%s" % CableTable.IDS[cable]
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = CARD
	button.pressed.connect(pick.bind(cable))
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 12)
	button.add_child(box)
	var preview: CablePreview = CablePreview.new()
	preview.cable = cable
	preview.custom_minimum_size = Vector2(0.0, 270.0)
	preview.clip_contents = true
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(preview)
	var title: Label = _label(box, &"AccentLabel", CableTable.name_key(cable))
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", MineActors.cable_color(cable))
	_paragraph(box, CableTable.text_key(cable), Palette.TEXT)
	_point(box, "+", CableTable.good_key(cable), Palette.positive())
	_point(box, "-", CableTable.bad_key(cable), Palette.negative())
	var gap: Control = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)
	_build_price(box, cable)
	return button


func _build_price(box: VBoxContainer, cable: int) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	if not DemoRules.cable_allowed(cable, full_game):
		row.add_child(HudIcon.create(HudIcon.Kind.LOCK, 35.0))
		_label(row, &"DimLabel", "CABLE_LOCKED")
		return
	if profile.owns_cable(cable):
		_label(row, &"AccentLabel", "CABLE_TAKE").uppercase = true
		return
	row.add_child(HudIcon.create(HudIcon.Kind.COIN, 35.0))
	var price: int = CableTable.PRICE[cable]
	var label: Label = _label(row, &"GoldLabel", tr("CABLE_BUY").format({"price": price}))
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override("font_size", 36)
	if profile.money < price:
		label.add_theme_color_override("font_color", Palette.TEXT_DIM)


func _point(box: VBoxContainer, mark: String, key: String, color: Color) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var sign_label: Label = _label(row, &"", mark)
	sign_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sign_label.custom_minimum_size = Vector2(22.0, 0.0)
	sign_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sign_label.add_theme_color_override("font_color", color)
	var text: Label = _paragraph(row, key, Palette.TEXT_DIM)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _paragraph(parent: Control, key: String, color: Color) -> Label:
	var label: Label = _label(parent, &"", key)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	return label


func _label(parent: Control, variation: StringName, text: String) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
