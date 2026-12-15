class_name RelicPopup
extends Control
## A found relic: its name and what it changes for the rest of this mine. A chest with two
## of them asks which one to take.

signal closed

const CARD: Vector2 = Vector2(600.0, 400.0)
const CARD_MARGIN: int = 26
const CARD_TITLE: int = 50
## Pictogram of a relic, by what it has to do with. Everything else is a plain gem.
const ICONS: Dictionary[int, HudIcon.Kind] = {
	RelicTable.LODESTONE: HudIcon.Kind.COIN,
	RelicTable.SPOOL: HudIcon.Kind.CABLE,
	RelicTable.LUNG: HudIcon.Kind.AIR,
	RelicTable.CANARY: HudIcon.Kind.AIR,
	RelicTable.SAW: HudIcon.Kind.CABLE,
	RelicTable.KNIFE: HudIcon.Kind.CABLE,
	RelicTable.HOOK: HudIcon.Kind.BAG,
	RelicTable.AIRPIN: HudIcon.Kind.PITON,
	RelicTable.BALLAST: HudIcon.Kind.BAG,
	RelicTable.COIL: HudIcon.Kind.HEAT,
	RelicTable.CHARGE: HudIcon.Kind.DYNAMITE,
	RelicTable.PLUMB: HudIcon.Kind.CABLE,
	RelicTable.GREENLUNG: HudIcon.Kind.AIR,
	RelicTable.INCH: HudIcon.Kind.CABLE,
	RelicTable.ECHO: HudIcon.Kind.AIR,
	RelicTable.EATER: HudIcon.Kind.AIR,
	RelicTable.PULLEY: HudIcon.Kind.PITON,
	RelicTable.WORM: HudIcon.Kind.CABLE,
	RelicTable.TROLLEY: HudIcon.Kind.BAG,
	RelicTable.SHEARPIN: HudIcon.Kind.PITON,
	RelicTable.AIRHOSE: HudIcon.Kind.AIR,
	RelicTable.BEADS: HudIcon.Kind.COIN,
	RelicTable.FUSE: HudIcon.Kind.DYNAMITE,
	RelicTable.HARVEST: HudIcon.Kind.CABLE,
	RelicTable.HOTWIRE: HudIcon.Kind.HEAT,
}

## One relic to read about, or two to choose from.
var relics: PackedInt32Array = PackedInt32Array()
## Which of them was taken.
var picked: int = 0
## What both of them cost, 0 when that is not for sale, and the money to pay with.
var both_price: int = 0
var purse: int = 0
## Seconds in which the cards do not listen yet.
var deaf: float = 0.0

var _buttons: Array[Button] = []
var _panel: Control


func _ready() -> void:
	name = "RelicPopup"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.dim(self, 0.7)
	var center: CenterContainer = CenterContainer.new()
	SafeArea.keep(center)
	add_child(center)
	if relics.size() > 1:
		_build_choice(center)
	else:
		_build_single(center)
	_panel.add_to_group(Toast.AVOID)
	UiOverlay.focus(_buttons[0])
	Juice.fade_in(self, 0.15)
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.3, 0.8)


func _process(delta: float) -> void:
	deaf = maxf(deaf - delta, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if relics.size() > 1:
		# A chest with two relics stays open until one of them is taken.
		_buttons[0].grab_focus()
		Audio.play_ui(&"ui_back")
	else:
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.play_ui(&"ui_confirm")
	UiOverlay.close(self)
	closed.emit()


func pick(at: int) -> void:
	if deaf > 0.0:
		return
	if at == PaidHelp.BOTH and purse < both_price:
		Audio.play_ui(&"ui_error")
		return
	picked = at
	close()


## The button that goes on: the only one, or the first of two relics.
func continue_button() -> Button:
	return _buttons[0]


func card(at: int) -> Button:
	return _buttons[at]


static func icon_of(relic: int) -> HudIcon.Kind:
	return ICONS.get(relic, HudIcon.Kind.RELIC)


func _build_single(center: CenterContainer) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(760.0, 0.0)
	center.add_child(panel)
	_panel = panel
	var column: VBoxContainer = VBoxContainer.new()
	panel.add_child(column)
	Parts.label(column, &"SectionLabel", "RELIC_FOUND").uppercase = true
	_fill(column, relics[0], 660.0)
	Parts.label(column, &"DimLabel", "RELIC_HINT")
	var button: Button = Parts.button(column, "RELIC_CONTINUE", true)
	button.pressed.connect(close)
	_buttons.append(button)


func _build_choice(center: CenterContainer) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	center.add_child(column)
	_panel = column
	var title: Label = Parts.label(column, &"HeaderLabel", "RELIC_CHOOSE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	column.add_child(row)
	for at: int in relics.size():
		var button: Button = Button.new()
		button.name = "Relic%d" % at
		button.theme_type_variation = &"CardButton"
		button.custom_minimum_size = CARD
		button.pressed.connect(pick.bind(at))
		row.add_child(button)
		_buttons.append(button)
		var box: VBoxContainer = VBoxContainer.new()
		box.set_anchors_and_offsets_preset(
			Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, CARD_MARGIN
		)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 18)
		button.add_child(box)
		_fill(box, relics[at], 0.0).add_theme_font_size_override("font_size", CARD_TITLE)
		var gap: Control = Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(gap)
		var take: Label = Parts.label(box, &"AccentLabel", "RELIC_TAKE")
		take.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Both for money only once the purse can pay: an offer far out of reach is noise to a new
	# player.
	if both_price > 0 and purse >= both_price:
		_build_both(column)
	for at: int in relics.size():
		# Left and right move between the cards, never down to the button below them.
		var other: Button = _buttons[1 - at]
		_buttons[at].focus_neighbor_left = _buttons[at].get_path_to(other)
		_buttons[at].focus_neighbor_right = _buttons[at].get_path_to(other)
	var hint: Label = Parts.label(column, &"DimLabel", "RELIC_HINT")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Both relics for money, next to what is in the purse.
func _build_both(column: VBoxContainer) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	var button: Button = Parts.button(row, "", false)
	button.name = "Both"
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = tr("RELIC_BOTH").format({"price": both_price})
	button.pressed.connect(pick.bind(PaidHelp.BOTH))
	if purse < both_price:
		button.add_theme_color_override("font_color", Palette.TEXT_DIM)
	_buttons.append(button)
	Parts.purse(row).text = str(purse)


## Picture, name and words of a relic. Returns the name.
func _fill(column: VBoxContainer, relic: int, width: float) -> Label:
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	row.add_child(HudIcon.create(icon_of(relic), 84.0))
	var title: Label = Parts.label(row, &"HeaderLabel", RelicTable.name_key(relic))
	title.uppercase = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_color_override("font_color", Palette.ACCENT_BRIGHT)
	var text: Label = Parts.label(column, &"", RelicTable.text_key(relic))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(width, 0.0)
	return title
