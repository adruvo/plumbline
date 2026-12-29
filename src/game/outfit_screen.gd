class_name OutfitScreen
extends Control
## What he takes along into a mine with a heart of its own, laid out on the table after the cable:
## four things that are bought for this mine only. Emits what the player wants; the game takes the
## money and calls refresh().

signal wanted(piece: int)
signal closed

const CARD: Vector2 = Vector2(380.0, 560.0)
const CARD_PHONE: Vector2 = Vector2(0.0, 380.0)
const PICTURE: float = 210.0
const PICTURE_PHONE: float = 110.0

var profile: Profile
var sim: MineSim

var _money: Label
var _go: Button
var _hints: HintBar
var _cards: Array[Button] = []
var _states: Array[HBoxContainer] = []


func _ready() -> void:
	name = "OutfitScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.table(self)
	var frame: Container = PhonePage.frame(self, true)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14 if PhonePage.active() else 26)
	column.add_to_group(Toast.AVOID)
	frame.add_child(column)
	_build_head(column)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	for piece: int in OutfitTable.COUNT:
		var offered: Button = _build_card(piece)
		offered.visible = OutfitRules.sells(sim, piece)
		row.add_child(offered)
	_build_foot(column)
	refresh()
	UiOverlay.focus(_go)
	Juice.fade_in(self, 0.14)
	var shown: Array[Control] = []
	shown.assign(_cards)
	Parts.cascade(shown, 0.05)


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


func card(piece: int) -> Button:
	return _cards[piece]


func refresh() -> void:
	_money.text = str(profile.money)
	for piece: int in OutfitTable.COUNT:
		_fill(piece)
	_explain_keys()


func refuse(piece: int) -> void:
	_punch(piece, -0.04)
	Audio.play_ui(&"ui_error")


func celebrate(piece: int) -> void:
	_punch(piece, 0.06)


func _punch(piece: int, amount: float) -> void:
	var button: Button = _cards[piece]
	button.pivot_offset = button.size * 0.5
	Juice.punch(button, amount, 0.22)


func _build_head(column: VBoxContainer) -> void:
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	column.add_child(head)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", -6)
	head.add_child(titles)
	Parts.label(titles, &"HeaderLabel", "OUTFIT_TITLE").uppercase = true
	Parts.label(titles, &"DimLabel", "OUTFIT_SUB")
	_money = Parts.purse(head)


func _build_card(piece: int) -> Button:
	var phone: bool = PhonePage.active()
	var button: Button = Button.new()
	button.name = "Outfit_%s" % OutfitTable.IDS[piece]
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = CARD_PHONE if phone else CARD
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(wanted.emit.bind(piece))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var side: float = PICTURE_PHONE if phone else PICTURE
	var picture: Emblem = Emblem.create(Emblem.outfit(piece), side)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(picture)
	var title: Label = Parts.label(box, &"AccentLabel", OutfitTable.name_key(piece))
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var words: Label = Parts.label(box, &"", OutfitTable.text_key(piece))
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.add_theme_font_size_override("font_size", 32 if phone else 27)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	Parts.into_card(button, box, 18.0)
	_states.append(row)
	_cards.append(button)
	return button


## The foot of a card: the price, or a tick once it is packed.
func _fill(piece: int) -> void:
	var row: HBoxContainer = _states[piece]
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
	var packed: bool = OutfitRules.has(sim, piece)
	var pays: bool = OutfitRules.can_buy(sim, profile, piece)
	var icon: HudIcon.Kind = HudIcon.Kind.CHECK if packed else HudIcon.Kind.COIN
	var picture: HudIcon = HudIcon.create(icon, 34.0)
	picture.modulate.a = 1.0 if packed or pays else 0.45
	row.add_child(picture)
	var price: String = str(OutfitRules.price(sim, piece))
	var label: Label = Parts.label(row, &"GoldLabel", tr("OUTFIT_PACKED") if packed else price)
	label.name = "State"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override("font_size", 34)
	if not packed and not pays:
		label.add_theme_color_override("font_color", Palette.TEXT_DIM)


func _build_foot(column: VBoxContainer) -> void:
	var foot: HBoxContainer = HBoxContainer.new()
	column.add_child(foot)
	_hints = HintBar.new()
	_hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_hints)
	_go = Parts.button(foot, "OUTFIT_GO", true)
	_go.name = "Go"
	_go.custom_minimum_size = Vector2(300.0, 80.0)
	PhonePage.touch(_go)
	_go.pressed.connect(close)
	_go.focus_entered.connect(_explain_keys)
	for offered: Button in _cards:
		offered.focus_entered.connect(_explain_keys)
	_explain_keys()


## What the keys do where the focus is: on the button there is nothing to take, and what is packed
## already cannot be taken twice.
func _explain_keys() -> void:
	var piece: int = _cards.find(get_viewport().gui_get_focus_owner())
	if piece < 0 or OutfitRules.has(sim, piece):
		_hints.set_hints([&"ui_accept" if piece < 0 else &"ui_cancel"], ["OUTFIT_GO"])
	else:
		_hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_TAKE", "OUTFIT_GO"])
