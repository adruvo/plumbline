class_name CableScreen
extends Control
## The choice before a mine: which cable to hang on, and for old hands the shift and where
## to start. One card per cable with a moving picture, what it does well and what it costs.

## The profile already owns the cable and has it picked.
signal chosen(cable: int)

const CARD: Vector2 = Vector2(290.0, 684.0)
## How much of a card is left that the purse cannot pay.
const QUIET: float = 0.5
## On a phone a card holds the picture, the name and the price; what the chosen cable does well
## and badly stands under the row, and a tap chooses a card before a second tap takes it.
const CARD_PHONE: Vector2 = Vector2(0.0, 250.0)
const TAG: float = 76.0
const TAG_PHONE: float = 56.0
const PREVIEW_PHONE: float = 104.0
## Room on the right of a shift or start button for its "2 / 9" and "Change".
const STEP_WIDTH: float = 120.0
## Height of those buttons: room for a name and a rule that wraps once.
const OPTION_HEIGHT: float = 116.0
const OPTION_HEIGHT_PHONE: float = 136.0

var profile: Profile
var full_game: bool = true
## Where the mine starts, see ShiftTable.START_PRICE.
var start: int = 0
## The mine has a heart of its own: it begins at Slate Landing, and no lift goes past its places.
var is_journey: bool = false

var _panel: VBoxContainer
var _cards: Array[Button] = []
var _shift_button: Button
var _start_button: Button
var _money: Label
## The card a phone shows under the row and takes with the button there.
var _selected: int = 0
var _good: Label
var _bad: Label
var _seal: Label
var _picture: Emblem
var _take: Button
## Cards whose insides are still to be built, one a frame while the page fades in: all six at
## once were the longest frame of a career.
var _empty_cards: Array[int] = []


func _ready() -> void:
	name = "CableScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var room: WorkshopView = WorkshopView.new()
	room.dim = 0.5
	add_child(room)
	var center: Container = PhonePage.frame(self, true)
	_panel = VBoxContainer.new()
	_panel.add_to_group(Toast.AVOID)
	_panel.add_theme_constant_override("separation", 20)
	center.add_child(_panel)
	_build_header()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_build_options()
	_panel.add_child(row)
	for cable: int in CableTable.COUNT:
		var button: Button = _build_card(cable)
		row.add_child(button)
		_cards.append(button)
	if PhonePage.active():
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_build_detail()
		_select(_allowed_cable())
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept"], ["HINT_TAKE"])
	_panel.add_child(hints)
	UiOverlay.focus(_cards[_allowed_cable()])
	Juice.fade_in(self, 0.18)
	await get_tree().process_frame
	var shown: Array[Control] = []
	shown.assign(_cards)
	Parts.cascade(shown, 0.05)


func _process(_delta: float) -> void:
	if _empty_cards.is_empty():
		set_process(false)
		return
	var cable: int = _empty_cards[0]
	_empty_cards.remove_at(0)
	_fill_card(cable)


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
	var price: int = ShiftTable.START_PRICE[start]
	price += 0 if profile.owns_cable(cable) else CableTable.PRICE[cable]
	var allowed: bool = DemoRules.cable_allowed(cable, full_game) and profile.money >= price
	if not allowed or not profile.take_cable(cable) or not profile.pay_start(start):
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
	Parts.label(titles, &"HeaderLabel", "CABLE_TITLE").uppercase = true
	Parts.label(titles, &"DimLabel", "CABLE_SUB")
	_money = Parts.purse(header)
	_money.text = str(profile.money)


## Two buttons that step through the shifts and the starts. Hidden until there is a choice.
func _build_options() -> void:
	var deep: bool = DemoRules.deep_modes_allowed(full_game)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.visible = deep and (profile.shifts_open > 0 or profile.deepest_layer >= 3)
	_panel.add_child(row)
	_shift_button = _option(row, "Shift", next_shift)
	_shift_button.visible = profile.shifts_open > 0
	_start_button = _option(row, "Start", next_start)
	_start_button.visible = profile.deepest_layer >= 3
	if not deep:
		profile.shift = 0
	_show_options()


func _option(row: HBoxContainer, id: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.name = id
	button.theme_type_variation = &"SmallButton"
	var height: float = OPTION_HEIGHT_PHONE if PhonePage.active() else OPTION_HEIGHT
	button.custom_minimum_size = Vector2(0.0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	row.add_child(button)
	var inside: HBoxContainer = HBoxContainer.new()
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_theme_constant_override("separation", 16)
	button.add_child(inside)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	# What is chosen: the name and what it does, ready text.
	var text: Label = Parts.label(inside, &"", "")
	text.name = "Text"
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_font_override("font", button.get_theme_font(&"font"))
	text.add_theme_font_size_override("font_size", ThemeBuilder.FONT_SIZE_SMALL)
	# Says that a press steps on, and how far: "2 / 9" over "Change".
	var step: VBoxContainer = VBoxContainer.new()
	step.name = "Step"
	step.mouse_filter = Control.MOUSE_FILTER_IGNORE
	step.alignment = BoxContainer.ALIGNMENT_CENTER
	step.custom_minimum_size = Vector2(STEP_WIDTH, 0.0)
	step.add_theme_constant_override("separation", -8)
	inside.add_child(step)
	var count: Label = Parts.label(step, &"AccentLabel", "")
	count.name = "Count"
	count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var change: Label = Parts.label(step, &"DimLabel", "HINT_CHANGE")
	change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return button


## The "2 / 9" of an option button, for tests.
static func step_text(button: Button) -> String:
	var count: Label = button.find_child("Count", true, false)
	return count.text


## The words on an option button, for tests.
static func option_text(button: Button) -> String:
	var text: Label = button.find_child("Text", true, false)
	return text.text


func next_shift() -> void:
	profile.shift = (profile.shift + 1) % (profile.shifts_open + 1)
	Audio.play_ui(&"ui_confirm")
	_show_options()


## Steps to the next start the miner knows and can pay.
func next_start() -> void:
	for step: int in ShiftTable.START_PRICE.size():
		start = (start + 1) % ShiftTable.START_PRICE.size()
		if can_start_at(start):
			break
	Audio.play_ui(&"ui_confirm")
	_show_options()


func can_start_at(index: int) -> bool:
	var skips: bool = index > 0 and index < ShiftTable.START_ENDLESS
	return profile.can_start_at(index) and not (is_journey and skips)


func _show_options() -> void:
	var shift: int = profile.shift
	var pay: int = roundi((ShiftTable.pay(shift) - 1.0) * 100.0)
	var rule: String = tr(ShiftTable.text_key(shift))
	if pay > 0:
		rule = "%s  %s" % [rule, tr("SHIFT_PAY").format({"percent": pay})]
	_set_text(_shift_button, "%s\n%s" % [tr(ShiftTable.name_key(shift)), rule])
	var from: String = ShiftTable.start_key(start)
	from = "GAME_LANDING" if is_journey and start == 0 else from
	var place: String = tr("START_AT").format({"place": tr(from)})
	var price: String = tr("START_FREE")
	if start == ShiftTable.START_ENDLESS:
		price = tr("START_ENDLESS_TEXT")
	elif start == ShiftTable.START_DRUM:
		price = tr("START_DRUM_TEXT")
	elif start > 0:
		var counts: bool = start <= ShiftTable.DEEPEST_COUNTED_START
		counts = counts or profile.shifts_open >= ShiftTable.LAST
		price = tr("START_PRICE" if counts else "START_NOT_COUNTED")
		price = price.format({"price": ShiftTable.START_PRICE[start]})
	_set_text(_start_button, "%s\n%s" % [place, price])
	_set_step(_shift_button, shift + 1, profile.shifts_open + 1)
	var starts: int = 0
	var at: int = 1
	for index: int in ShiftTable.START_PRICE.size():
		if index == 0 or can_start_at(index):
			starts += 1
			if index == start:
				at = starts
	_set_step(_start_button, at, starts)


func _set_step(button: Button, at: int, all: int) -> void:
	var count: Label = button.find_child("Count", true, false)
	count.text = "%d / %d" % [at, all]


func _set_text(button: Button, words: String) -> void:
	var text: Label = button.find_child("Text", true, false)
	text.text = words


func _build_card(cable: int) -> Button:
	var button: Button = Button.new()
	button.name = "Cable_%s" % CableTable.IDS[cable]
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = CARD
	if PhonePage.active():
		button.custom_minimum_size = CARD_PHONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_phone_pressed.bind(cable))
		button.focus_entered.connect(_on_focus.bind(cable))
	else:
		button.pressed.connect(pick.bind(cable))
	_empty_cards.append(cable)
	return button


func _fill_card(cable: int) -> void:
	var button: Button = _cards[cable]
	var phone: bool = PhonePage.active()
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	button.add_child(box)
	var preview: CablePreview = CablePreview.new()
	preview.cable = cable
	preview.custom_minimum_size = Vector2(0.0, PREVIEW_PHONE if phone else 148.0)
	preview.clip_contents = true
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(preview)
	# The coil itself, on a tag in the corner of its picture.
	var tag: PanelContainer = PanelContainer.new()
	tag.theme_type_variation = &"HudPanel"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = Color(Palette.BACKGROUND_DEEP, 0.86)
	plate.border_color = MineActors.cable_color(cable).darkened(0.3)
	plate.set_border_width_all(3)
	tag.add_theme_stylebox_override("panel", plate)
	var coil: Emblem = Emblem.create(Emblem.cable(cable), 0.0)
	coil.size_flags_vertical = Control.SIZE_FILL
	tag.add_child(coil)
	preview.add_child(tag)
	var side: float = TAG_PHONE if phone else TAG
	tag.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tag.offset_left = -side - 4.0
	tag.offset_top = -side - 4.0
	tag.offset_right = -4.0
	tag.offset_bottom = -4.0
	var title: Label = Parts.label(box, &"AccentLabel", CableTable.name_key(cable))
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", MineActors.cable_color(cable))
	if not phone:
		_point(box, "+", CableTable.good_key(cable), Palette.positive())
		_point(box, "-", CableTable.bad_key(cable), Palette.negative())
	var gap: Control = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)
	_build_price(box, cable)
	if not profile.owns_cable(cable) and profile.money < CableTable.PRICE[cable]:
		# What he cannot have today is quiet, so the few he can choose from stand out.
		box.modulate.a = QUIET


func _build_price(box: VBoxContainer, cable: int) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	if not DemoRules.cable_allowed(cable, full_game):
		row.add_child(HudIcon.create(HudIcon.Kind.LOCK, 35.0))
		Parts.label(row, &"DimLabel", "CABLE_LOCKED")
		return
	if profile.owns_cable(cable):
		# A phone card is too narrow for the seal beside the take; the detail says it there.
		if profile.hearts > 0 and not PhonePage.active():
			_build_seal(row, cable)
		Parts.label(row, &"AccentLabel", "CABLE_TAKE").uppercase = true
		return
	row.add_child(HudIcon.create(HudIcon.Kind.COIN, 35.0))
	var price: int = CableTable.PRICE[cable]
	var label: Label = Parts.label(row, &"GoldLabel", tr("CABLE_BUY").format({"price": price}))
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override("font_size", 36)
	if profile.money < price:
		label.add_theme_color_override("font_color", Palette.TEXT_DIM)


## The seal of the ledger this cable holds: the hardest shift it brought a heart up on.
func _build_seal(row: HBoxContainer, cable: int) -> void:
	var best: int = profile.cable_shift[cable]
	var text: String = tr("CABLE_NO_SEAL")
	if best >= 0:
		text = tr("CABLE_SEAL").format({"shift": best})
	var seal: Label = Parts.label(row, &"DimLabel", text)
	seal.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	seal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if best >= 0:
		seal.add_theme_color_override("font_color", MineActors.cable_color(cable))


## Phone: what the chosen cable does well and badly, under the cards, and the way to take it.
func _build_detail() -> void:
	var detail: PanelContainer = PanelContainer.new()
	detail.theme_type_variation = &"RowPanel"
	_panel.add_child(detail)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	detail.add_child(row)
	_picture = Emblem.create(Emblem.cable(_selected), 104.0)
	row.add_child(_picture)
	var points: VBoxContainer = VBoxContainer.new()
	points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	points.add_theme_constant_override("separation", 6)
	row.add_child(points)
	_good = _point(points, "+", "", Palette.positive())
	_bad = _point(points, "-", "", Palette.negative())
	_seal = Parts.label(points, &"DimLabel", "")
	_seal.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_take = Parts.button(row, "", true)
	_take.name = "Take"
	_take.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_take.custom_minimum_size.x = 300.0
	_take.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	PhonePage.touch(_take)
	_take.pressed.connect(func() -> void: pick(_selected))


## Phone: a tap on another card chooses it, a tap on the chosen one takes it.
func _on_phone_pressed(cable: int) -> void:
	if cable != _selected:
		Audio.play_ui(&"ui_hover")
		_select(cable)
		return
	pick(cable)


## Keys and pads choose by moving the focus; a finger chooses by tapping.
func _on_focus(cable: int) -> void:
	if InputHints.device != InputGlyphs.Device.TOUCH:
		_select(cable)


## The card under the detail, for tests.
func selected() -> int:
	return _selected


func _select(cable: int) -> void:
	_selected = cable
	if _take == null:
		return
	for index: int in _cards.size():
		if index == cable:
			var chosen: StyleBox = _cards[index].get_theme_stylebox(&"pressed")
			_cards[index].add_theme_stylebox_override(&"normal", chosen)
		else:
			_cards[index].remove_theme_stylebox_override(&"normal")
	_picture.texture = Emblem.cable(cable)
	_good.text = tr(CableTable.good_key(cable))
	_bad.text = tr(CableTable.bad_key(cable))
	_seal.visible = profile.hearts > 0 and profile.owns_cable(cable)
	var best: int = profile.cable_shift[cable]
	_seal.text = tr("CABLE_SEAL").format({"shift": best}) if best >= 0 else tr("CABLE_NO_SEAL")
	_seal.add_theme_color_override(
		"font_color", MineActors.cable_color(cable) if best >= 0 else Palette.TEXT_DIM
	)
	var open: bool = DemoRules.cable_allowed(cable, full_game)
	_take.disabled = not open
	if not open:
		_take.text = tr("CABLE_LOCKED")
	elif profile.owns_cable(cable):
		_take.text = tr("CABLE_TAKE")
	else:
		_take.text = tr("CABLE_BUY").format({"price": CableTable.PRICE[cable]})


func _point(box: VBoxContainer, mark: String, key: String, color: Color) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var sign_label: Label = Parts.label(row, &"", mark)
	sign_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	sign_label.custom_minimum_size = Vector2(20.0, 0.0)
	sign_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	sign_label.add_theme_color_override("font_color", color)
	var text: Label = _paragraph(row, key, Palette.TEXT)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_font_size_override("font_size", 27)
	return text


func _paragraph(parent: Control, key: String, color: Color) -> Label:
	var label: Label = Parts.label(parent, &"", key)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	return label
