class_name GreatWinchScreen
extends Control
## The page of the Great Winch, from the main menu and the winch house: the seven hearts, and for
## the chosen one the mine it comes from, how it comes up and what it opens. Once the whole map is
## open a hook also chooses the kind of the next mine.

signal closed
signal set_out(nature: int)

const CARD: Vector2 = Vector2(212.0, 336.0)
const CARD_PHONE: Vector2 = Vector2(178.0, 244.0)
const PICTURE: float = 208.0
const PICTURE_PHONE: float = 124.0
const EMPTY: Color = Color(0.09, 0.07, 0.11, 0.9)

var profile: Profile

var _cards: Array[Button] = []
var _shown: int = 0
var _name: Label
var _from: Label
var _how: Label
var _opens: Label
var _dig: Button


func _ready() -> void:
	name = "GreatWinchScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.table(self)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12 if PhonePage.active() else 24)
	column.add_to_group(Toast.AVOID)
	PhonePage.frame(self).add_child(column)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.add_theme_constant_override("separation", -6)
	column.add_child(titles)
	Parts.label(titles, &"HeaderLabel", "WINCH_TITLE").uppercase = true
	var sub: Label = Parts.label(titles, &"DimLabel", "")
	sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sub.text = tr("WINCH_SUB").format({"count": GreatWinch.count(profile)})
	if DrumRules.is_open(profile):
		sub.text = tr("WINCH_DRUM" if profile.drums == 0 else "WINCH_DRUM_UP")
		sub.add_theme_color_override("font_color", Palette.gold())
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	for heart: int in HeartTable.COUNT:
		_cards.append(_build_card(row, heart))
	_build_words(column)
	_build_footer(column)
	var next: PackedInt32Array = GreatWinch.missing(profile)
	UiOverlay.focus(_cards[next[0] if not next.is_empty() else 0])
	_tell(next[0] if not next.is_empty() else 0)
	Juice.fade_in(self, 0.14)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"open_shop"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.play_ui(&"ui_back")
	UiOverlay.close(self)
	closed.emit()


func card(heart: int) -> Button:
	return _cards[heart]


func dig_button() -> Button:
	return _dig


func _build_card(row: HBoxContainer, heart: int) -> Button:
	var button: Button = Button.new()
	button.name = "Heart%d" % heart
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = CARD_PHONE if PhonePage.active() else CARD
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_entered.connect(_tell.bind(heart))
	button.mouse_entered.connect(_tell.bind(heart))
	button.pressed.connect(_tell.bind(heart))
	row.add_child(button)
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	var won: bool = GreatWinch.has(profile, heart)
	var picture: TextureRect = TextureRect.new()
	picture.texture = GreatWinchArt.large_heart(heart)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.custom_minimum_size.y = PICTURE_PHONE if PhonePage.active() else PICTURE
	picture.modulate = Color.WHITE if won else EMPTY
	box.add_child(picture)
	var title: Label = Parts.label(box, &"AccentLabel", NatureTable.name_key(heart))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override(
		"font_color", HeartTable.COLORS[heart].lightened(0.25) if won else Palette.TEXT_DIM
	)
	var state: HudIcon = HudIcon.create(HudIcon.Kind.CHECK if won else HudIcon.Kind.LOCK, 32.0)
	state.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(state)
	return button


func _build_words(column: VBoxContainer) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"RowPanel"
	column.add_child(panel)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2 if PhonePage.active() else 8)
	panel.add_child(lines)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	lines.add_child(head)
	_name = Parts.label(head, &"AccentLabel", "")
	_name.uppercase = true
	_name.add_theme_font_size_override("font_size", 40)
	_from = Parts.label(head, &"DimLabel", "")
	_from.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_from.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_how = _line(lines, "WINCH_HOW", Palette.TEXT)
	_opens = _line(lines, "WINCH_OPENS", Palette.gold())


## A word in front, and the sentence it is about behind it.
func _line(lines: VBoxContainer, key: String, tone: Color) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	lines.add_child(row)
	var title: Label = Parts.label(row, &"DimLabel", key)
	title.custom_minimum_size.x = 250.0
	title.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var words: Label = Parts.label(row, &"", "")
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_color_override("font_color", tone)
	return words


func _tell(heart: int) -> void:
	_shown = heart
	_name.text = HeartTable.name_key(heart)
	_name.add_theme_color_override("font_color", HeartTable.COLORS[heart].lightened(0.2))
	_from.text = tr("WINCH_FROM").format({"mine": tr(NatureTable.name_key(heart))})
	if heart == NatureTable.PLAIN:
		_from.text = tr("WINCH_FIRST")
	elif not GreatWinch.has(profile, NatureTable.PLAIN):
		_from.text = tr("WINCH_WAITS")
	_how.text = HeartTable.journey_key(heart)
	_opens.text = HeartTable.gift_key(heart)
	_dig.visible = GreatWinch.has(profile, HeartTable.Gift.MAP) and heart != NatureTable.PLAIN
	_dig.text = "WINCH_SET" if profile.wish == heart else "WINCH_HERE"


func _on_dig() -> void:
	if not GreatWinch.set_wish(profile, _shown):
		Audio.play_ui(&"ui_error")
		return
	Audio.play_ui(&"ui_confirm")
	set_out.emit(_shown)
	_tell(_shown)


func _build_footer(column: VBoxContainer) -> void:
	var footer: HBoxContainer = PhonePage.footer(column)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_cancel"], ["HINT_BACK"])
	hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hints)
	_dig = Parts.button(footer, "WINCH_HERE", false)
	_dig.name = "Dig"
	_dig.pressed.connect(_on_dig)
	var back: Button = Parts.button(footer, "COMMON_BACK", false)
	back.name = "Back"
	back.pressed.connect(close)
	for button: Button in [_dig, back]:
		button.custom_minimum_size = Vector2(260.0, 72.0)
		PhonePage.touch(button)
