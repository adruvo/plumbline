class_name HomeScreen
extends Control
## The keeper's list of what could be built in the yard, opened in the winch house. Nothing on
## it helps in the mine, and the page says so. Emits what the player wants; the game takes the
## money and calls refresh().

signal wanted(id: StringName)
signal closed

const COLUMNS: int = 4
const CARD: Vector2 = Vector2(372.0, 304.0)
const CARD_PHONE: Vector2 = Vector2(330.0, 214.0)
const PICTURE: float = 168.0
const PICTURE_PHONE: float = 92.0
const LOCKED: Color = Color(0.13, 0.11, 0.16, 0.85)

var profile: Profile

var _content: Container
var _money: Label
var _cards: Dictionary[StringName, Button] = {}
var _pictures: Dictionary[StringName, HomePicture] = {}
var _states: Dictionary[StringName, HBoxContainer] = {}
var _name: Label
var _words: Label
var _shown: StringName = HomeTable.FIRE


func _ready() -> void:
	name = "HomeScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.table(self)
	_content = PhonePage.frame(self)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10 if PhonePage.active() else 18)
	column.add_to_group(Toast.AVOID)
	_content.add_child(column)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	column.add_child(head)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", -6)
	head.add_child(titles)
	Parts.label(titles, &"HeaderLabel", "HOME_TITLE").uppercase = true
	Parts.label(titles, &"DimLabel", "HOME_SUB")
	_money = Parts.purse(head)
	var grid: GridContainer = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	column.add_child(grid)
	for id: StringName in HomeTable.IDS:
		grid.add_child(_build_card(id))
	_build_words(column)
	_build_footer(column)
	refresh()
	UiOverlay.focus(_cards[_first()])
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


func card(id: StringName) -> Button:
	return _cards[id]


## The first thing he can pay for, else the first one that is still to come.
func _first() -> StringName:
	for id: StringName in HomeTable.IDS:
		if Homestead.can_buy(profile, id):
			return id
	var wish: StringName = Homestead.next_wish(profile)
	return HomeTable.FIRE if wish.is_empty() else wish


## Updates every card from the profile. Call after a purchase.
func refresh() -> void:
	_money.text = str(profile.money)
	for id: StringName in HomeTable.IDS:
		_fill(id)
	_tell(_shown)


## A thing he cannot have: too dear, not spoken of yet, or already there.
func refuse(id: StringName) -> void:
	var button: Button = _cards[id]
	button.pivot_offset = button.size * 0.5
	Juice.punch(button, -0.04, 0.2)
	Audio.play_ui(&"ui_back")


func celebrate(id: StringName) -> void:
	var button: Button = _cards[id]
	button.pivot_offset = button.size * 0.5
	Juice.punch(button, 0.06, 0.25)


func _build_card(id: StringName) -> Button:
	var button: Button = Button.new()
	button.name = "Home_%s" % id
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = CARD_PHONE if PhonePage.active() else CARD
	button.pressed.connect(wanted.emit.bind(id))
	button.focus_entered.connect(_tell.bind(id))
	button.mouse_entered.connect(_tell.bind(id))
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	button.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	var picture: HomePicture = HomePicture.create(
		id, PICTURE_PHONE if PhonePage.active() else PICTURE
	)
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(picture)
	_pictures[id] = picture
	var title: Label = Parts.label(box, &"AccentLabel", HomeTable.name_key(id))
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 31)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_states[id] = row
	_cards[id] = button
	return button


## The foot of a card: the price, a tick, or the layer from which it is spoken of.
func _fill(id: StringName) -> void:
	var row: HBoxContainer = _states[id]
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
	var offered: bool = Homestead.is_offered(profile, id)
	var pays: bool = Homestead.can_buy(profile, id)
	_pictures[id].modulate = Color.WHITE if offered else LOCKED
	_pictures[id].roof = maxi(profile.home.roof, 0 if profile.home.has(id) else 1)
	var words: String = ""
	var tone: Color = Palette.TEXT_DIM
	if profile.home.has(id):
		row.add_child(HudIcon.create(HudIcon.Kind.CHECK, 32.0))
		words = tr("HOME_AGAIN" if id == HomeTable.PAINT else "HOME_BUILT")
		tone = Palette.TEXT
	elif not offered:
		row.add_child(HudIcon.create(HudIcon.Kind.LOCK, 32.0))
		words = tr("CONTRACT_REACH").format({"layer": HomeTable.LAYERS[id]})
	else:
		var coin: HudIcon = HudIcon.create(HudIcon.Kind.COIN, 32.0)
		coin.modulate.a = 1.0 if pays else 0.45
		row.add_child(coin)
		words = str(HomeTable.price(id))
		tone = Palette.gold() if pays else Palette.TEXT_DIM
	var label: Label = Parts.label(row, &"GoldLabel", words)
	label.name = "State"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.add_theme_font_size_override("font_size", 32 if words.is_valid_int() else 26)
	label.add_theme_color_override("font_color", tone)


func _build_words(column: VBoxContainer) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"RowPanel"
	column.add_child(panel)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	panel.add_child(lines)
	_name = Parts.label(lines, &"AccentLabel", "")
	_name.uppercase = true
	_name.visible = not PhonePage.active()
	_words = Parts.label(lines, &"", "")
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _tell(id: StringName) -> void:
	_shown = id
	_name.text = HomeTable.name_key(id)
	var words: String = tr(HomeTable.text_key(id))
	var missing: int = HomeTable.price(id) - profile.money
	if not profile.home.has(id) and Homestead.is_offered(profile, id) and missing > 0:
		words += " " + tr("SHOP_MISSING").format({"count": missing})
	_words.text = words


func _build_footer(column: VBoxContainer) -> void:
	var footer: HBoxContainer = HBoxContainer.new()
	column.add_child(footer)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_BUILD", "HINT_BACK"])
	hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hints)
	var back: Button = Button.new()
	back.name = "Back"
	back.text = "COMMON_BACK"
	back.custom_minimum_size = Vector2(220.0, 72.0)
	PhonePage.touch(back)
	back.pressed.connect(close)
	footer.add_child(back)
