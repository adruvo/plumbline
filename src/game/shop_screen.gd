class_name ShopScreen
extends Control
## The winch house: the workshop with the winch, the miner and the parts he owns on the left,
## the parts for sale on the wall beside it, a row more once the miner has earned it.
## Emits what the player wants, the game applies it to the profile and calls refresh().

signal buy_requested(id: StringName)
signal new_mine_requested
signal mend_requested
signal closed

const UNITS: Dictionary[StringName, String] = {
	&"cable": "%d m",
	&"drill": "%dx",
	&"tank": "%d s",
	&"bag": "%d",
	&"lamp": "%.1f m",
	&"winch": "%d m/s",
	&"grease": "-%d%%",
	&"boots": "+%d%%",
	&"pitons": "%d",
	&"dynamite": "%d",
	&"scanner": "%d m",
	&"sheath": "%d",
	&"jacket": "-%d%%",
	&"beacon": "%d%%",
	&"survey": "%d",
}
## The more rows are for sale, the lower a card, so the wall fills the page either way.
const CARD: Vector2 = Vector2(252.0, 212.0)
const CARD_ROOMY: Vector2 = Vector2(252.0, 268.0)
const CARD_PHONE: Vector2 = Vector2(252.0, 200.0)
const ICON: float = 104.0
const ICON_ROOMY: float = 130.0
## Height of the moving pictures of the part, now and one level on.
const DEMO: float = 176.0
const DEMO_ROOMY: float = 236.0
const DEMO_WIDE: float = 344.0
const ICON_PHONE: float = 78.0
## The part of the screen where the workshop shows, with the sign and the ways out.
const STAGE: float = 432.0
const STAGE_PHONE: float = 420.0
const STAGE_HEIGHT: float = 400.0
const STAGE_HEIGHT_PHONE: float = 230.0

var profile: Profile
## True when the mine has nothing left in reach: the new mine button is highlighted.
var suggest_new_mine: bool = false
## False on the first trips: there is nothing to leave yet.
var offer_new_mine: bool = true
## Metres the cable has lost for more than this dive, and what it costs to get them back.
var metres_lost: int = 0
var mend_price: int = 0

var _content: Container
var _panel: HBoxContainer
var _room: WorkshopView
var _money: Label
var _detail_name: Label
var _detail_text: Label
var _now: PartDemo
var _next: PartDemo
var _now_text: Label
var _next_text: Label
var _next_side: Control
var _cards: Dictionary[StringName, Button] = {}
var _close: Button
var _mend: Button
var _new_mine: Button
var _accepts_input: bool = false
## Built and laid out, but waiting out of sight for the next visit.
var _rests: bool = false
var _built_roomy: bool = false


## Built out of sight while the mine opens: every visit then only fills it in. Building it on
## the spot stopped the game for 25 to 50 ms each time.
static func shelved(owner_profile: Profile) -> ShopScreen:
	var shop: ShopScreen = ShopScreen.new()
	shop.profile = owner_profile
	shop._rests = true
	shop.visible = false
	shop.set_meta(UiOverlay.META_KEPT, true)
	return shop


func _ready() -> void:
	name = "ShopScreen"
	_built_roomy = _is_roomy()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_room = WorkshopView.new()
	_room.profile = profile
	add_child(_room)
	_content = PhonePage.frame(self)
	_panel = HBoxContainer.new()
	_panel.add_theme_constant_override("separation", 26)
	_panel.add_to_group(Toast.AVOID)
	_content.add_child(_panel)
	var left: VBoxContainer = VBoxContainer.new()
	left.custom_minimum_size.x = STAGE_PHONE if PhonePage.active() else STAGE
	left.add_theme_constant_override("separation", 12)
	_panel.add_child(left)
	var wall: PanelContainer = PanelContainer.new()
	wall.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_panel.add_child(wall)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	wall.add_child(column)
	_build_header(left)
	var grid: GridContainer = GridContainer.new()
	grid.columns = UpgradeTable.ROW
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	column.add_child(grid)
	for id: StringName in UpgradeTable.IDS:
		var card: Button = _build_card(id)
		grid.add_child(card)
		_cards[id] = card
	_build_detail(column)
	_build_ways_out(left)
	refresh()
	if _rests:
		_rest()
	else:
		appear()


## More lines are for sale by now than the wall was built for: the same cards, only smaller.
## Building the shop anew for that stopped the game for 25 to 50 ms in the middle of a career.
func _fit_cards() -> void:
	if _built_roomy == _is_roomy():
		return
	_built_roomy = _is_roomy()
	for id: StringName in _cards:
		_cards[id].custom_minimum_size = _card_size()
		var icon: Emblem = _cards[id].find_child("Icon", true, false)
		icon.custom_minimum_size = Vector2.ONE * _icon_size()
	for demo: PartDemo in [_now, _next]:
		if demo != null:
			demo.custom_minimum_size = _demo_size()


## Opens for a visit, on top of everything.
func appear() -> void:
	_rests = false
	name = "ShopScreen"
	process_mode = Node.PROCESS_MODE_INHERIT
	visible = true
	_new_mine.visible = offer_new_mine or suggest_new_mine
	_fit_cards()
	refresh()
	focus_first()
	Juice.fade_in(self, 0.14)
	await get_tree().process_frame
	var shown: Array[Control] = []
	for id: StringName in _cards:
		if _cards[id].visible:
			shown.append(_cards[id])
	Parts.cascade(shown, 0.02)
	_accepts_input = not _rests


func _rest() -> void:
	_rests = true
	_accepts_input = false
	name = "ShelvedShop"
	process_mode = Node.PROCESS_MODE_DISABLED


func _unhandled_input(event: InputEvent) -> void:
	if not _accepts_input or _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"open_shop"):
		get_viewport().set_input_as_handled()
		close()


## The card worth looking at first, or the way on when there is none.
func focus_first() -> void:
	var first: Button = _close
	if suggest_new_mine:
		first = _new_mine
	else:
		# The card the goal panel of the HUD names, so the shop opens where the player looks.
		var goal: GoalRules = GoalRules.next(profile, 0, 0)
		var wanted: StringName = profile.next_goal()
		if goal.kind == GoalRules.Kind.BUY or goal.kind == GoalRules.Kind.SAVE:
			wanted = goal.upgrade
		if _cards.has(wanted):
			first = _cards[wanted]
	UiOverlay.focus(first)


func close() -> void:
	if is_queued_for_deletion() or _rests:
		return
	Audio.play_ui(&"ui_back")
	UiOverlay.close(self)
	if has_meta(UiOverlay.META_KEPT):
		_rest()
	closed.emit()


func card(id: StringName) -> Button:
	return _cards[id]


func mend_button() -> Button:
	return _mend


func new_mine_button() -> Button:
	return _new_mine


## Updates every card from the profile. Call after a purchase.
func refresh() -> void:
	_money.text = str(profile.money)
	_mend.visible = metres_lost > 0
	_mend.text = tr("SHOP_MEND").format({"count": metres_lost, "price": mend_price})
	var rich: bool = profile.money >= mend_price
	_mend.add_theme_color_override("font_color", Palette.gold() if rich else Palette.TEXT_DIM)
	for id: StringName in _cards:
		_cards[id].visible = profile.sells(id)
		_fill_card(id)


## Shakes a card the player cannot pay for.
func refuse(id: StringName) -> void:
	var button: Button = _cards[id]
	button.pivot_offset = button.size * 0.5
	Juice.punch(button, -0.04, 0.2)
	Audio.play_ui(&"ui_back")


func celebrate(id: StringName) -> void:
	_show_detail(id)
	var button: Button = _cards[id]
	button.pivot_offset = button.size * 0.5
	Juice.punch(button, 0.07, 0.25)
	_room.fit(id)


## The name of the house on an enamel sign, the purse under it, then the room itself.
func _build_header(left: VBoxContainer) -> void:
	var sign_board: PanelContainer = PanelContainer.new()
	sign_board.add_theme_stylebox_override(
		"panel", MaterialBox.create(MaterialBox.Kind.PLANK, 30.0, 6.0)
	)
	left.add_child(sign_board)
	var title: Label = Parts.label(sign_board, &"HeaderLabel", "SHOP_TITLE")
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Palette.lamp())
	var purse: HBoxContainer = HBoxContainer.new()
	purse.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(purse)
	_money = Parts.purse(purse)
	var stage: Control = Control.new()
	stage.custom_minimum_size.y = STAGE_HEIGHT_PHONE if PhonePage.active() else STAGE_HEIGHT
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(stage)
	_room.stage = stage


## The bench under the wall: the part at work as it is and as it would be, and its words.
func _build_detail(column: VBoxContainer) -> void:
	var detail: PanelContainer = PanelContainer.new()
	detail.theme_type_variation = &"RowPanel"
	column.add_child(detail)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	detail.add_child(row)
	if not PhonePage.active():
		_now = _demo(row)
		_now_text = _demo_text(_now)
		_next = _demo(row)
		_next_text = _demo_text(_next)
		_next_side = _next.get_parent()
	var words: BoxContainer = BoxContainer.new()
	words.vertical = not PhonePage.active()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 6 if words.vertical else 18)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_detail_name = Label.new()
	_detail_name.theme_type_variation = &"AccentLabel"
	_detail_name.uppercase = true
	words.add_child(_detail_name)
	_detail_text = Label.new()
	_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(_detail_text)
	if words.vertical:
		_detail_name.add_theme_font_size_override("font_size", 40)
		_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		_detail_text.clip_text = true
		_detail_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _demo(row: HBoxContainer) -> PartDemo:
	var frame: PanelContainer = PanelContainer.new()
	frame.add_theme_stylebox_override(
		"panel", MaterialBox.create(MaterialBox.Kind.BRASS, 12.0, 12.0)
	)
	row.add_child(frame)
	var demo: PartDemo = PartDemo.new()
	demo.custom_minimum_size = _demo_size()
	frame.add_child(demo)
	return demo


## The value on a small plate in the corner of its picture.
func _demo_text(demo: PartDemo) -> Label:
	var plate: PanelContainer = PanelContainer.new()
	plate.add_theme_stylebox_override(
		"panel", MaterialBox.create(MaterialBox.Kind.BRASS, 16.0, 6.0)
	)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.position = Vector2(6.0, 6.0)
	demo.add_child(plate)
	var label: Label = Parts.label(plate, &"DialNumber", "")
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label


## Two rows for sale leave room for larger cards.
func _is_roomy() -> bool:
	var sold: int = 0
	for id: StringName in UpgradeTable.IDS:
		sold += 1 if profile.sells(id) else 0
	return sold <= UpgradeTable.ROW * 2


func _build_ways_out(left: VBoxContainer) -> void:
	_mend = Parts.button(left, "", false)
	_mend.name = "Mend"
	_mend.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_mend.theme_type_variation = &"SmallButton"
	_mend.pressed.connect(mend_requested.emit)
	_new_mine = Parts.button(left, "SHOP_NEW_MINE", false)
	_new_mine.pressed.connect(_on_new_mine)
	_close = Parts.button(left, "SHOP_CLOSE", true)
	_close.pressed.connect(close)
	for button: Button in [_mend, _new_mine, _close]:
		button.custom_minimum_size = Vector2(0.0, 72.0)
		PhonePage.touch(button)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_BUY", "HINT_CLOSE"])
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(hints)


func _card_size() -> Vector2:
	if PhonePage.active():
		return CARD_PHONE
	return CARD_ROOMY if _is_roomy() else CARD


func _icon_size() -> float:
	if PhonePage.active():
		return ICON_PHONE
	return ICON_ROOMY if _is_roomy() else ICON


func _demo_size() -> Vector2:
	return Vector2(DEMO_WIDE, DEMO_ROOMY if _is_roomy() else DEMO)


func _build_card(id: StringName) -> Button:
	var button: Button = Button.new()
	button.name = "Card_%s" % id
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = _card_size()
	button.pressed.connect(buy_requested.emit.bind(id))
	button.focus_entered.connect(_show_detail.bind(id))
	button.mouse_entered.connect(_show_detail.bind(id))
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	button.add_child(box)
	var title: Label = Parts.label(box, &"AccentLabel", UpgradeTable.name_key(id))
	title.name = "Title"
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 32)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var middle: HBoxContainer = HBoxContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_theme_constant_override("separation", 14)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(middle)
	# The part itself, so the card reads before its words.
	var icon: Emblem = Emblem.create(Emblem.part(id), _icon_size())
	icon.name = "Icon"
	middle.add_child(icon)
	var facts: VBoxContainer = VBoxContainer.new()
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 4)
	middle.add_child(facts)
	var level: Label = Parts.label(facts, &"DimLabel", "")
	level.name = "Level"
	level.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var pips: GaugeBar = GaugeBar.create(Palette.ACCENT, UpgradeTable.max_level(id), 140.0)
	pips.name = "Pips"
	pips.custom_minimum_size = Vector2(17.0 * float(UpgradeTable.max_level(id)), 14.0)
	pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	facts.add_child(pips)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	facts.add_child(row)
	var coin: HudIcon = HudIcon.create(HudIcon.Kind.COIN, 28.0)
	coin.name = "Coin"
	row.add_child(coin)
	var cost: Label = Parts.label(row, &"GoldLabel", "")
	cost.name = "Cost"
	cost.add_theme_font_size_override("font_size", 36)
	var change: Label = Parts.label(box, &"", "")
	change.name = "Change"
	change.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	change.add_theme_font_size_override("font_size", 27)
	change.clip_text = true
	change.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return button


## "18 m/s > 23 m/s" says the unit once: "18 > 23 m/s", so it fits on the card.
static func change_text(now: String, next: String) -> String:
	var unit: int = now.rfind(" ")
	if unit > 0 and next.ends_with(now.substr(unit)):
		now = now.substr(0, unit)
	return "%s > %s" % [now, next]


func _fill_card(id: StringName) -> void:
	var button: Button = _cards[id]
	var level: int = profile.level(id)
	var top: int = UpgradeTable.max_level(id)
	var pips: GaugeBar = button.find_child("Pips", true, false)
	pips.value = float(level) / float(maxi(top, 1))
	var level_text: Label = button.find_child("Level", true, false)
	level_text.text = "%d / %d" % [level, top]
	var change: Label = button.find_child("Change", true, false)
	var cost: Label = button.find_child("Cost", true, false)
	var coin: HudIcon = button.find_child("Coin", true, false)
	var icon: Emblem = button.find_child("Icon", true, false)
	var title: Label = button.find_child("Title", true, false)
	var maxed: bool = profile.is_maxed(id)
	coin.visible = not maxed
	if maxed:
		change.text = _stat_text(id, level)
		change.add_theme_color_override("font_color", Palette.TEXT)
		cost.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT
		cost.text = "SHOP_MAX"
		cost.add_theme_color_override("font_color", Palette.ACCENT)
		title.add_theme_color_override("font_color", Palette.TEXT)
		icon.modulate = Color.WHITE
		return
	change.text = ShopScreen.change_text(_stat_text(id, level), _stat_text(id, level + 1))
	cost.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cost.text = str(profile.next_cost(id))
	# What can be bought now stands out; the rest waits, readable but quiet.
	var affordable: bool = profile.can_buy(id)
	cost.add_theme_color_override("font_color", Palette.gold() if affordable else Palette.TEXT_DIM)
	change.add_theme_color_override("font_color", Palette.TEXT if affordable else Palette.TEXT_DIM)
	title.add_theme_color_override("font_color", Palette.TEXT if affordable else Palette.TEXT_DIM)
	coin.modulate.a = 1.0 if affordable else 0.4
	icon.modulate = Color.WHITE if affordable else Color(0.62, 0.6, 0.62)


## The number an upgrade level stands for, in words a player understands.
func _stat_text(id: StringName, level: int) -> String:
	var stat: float = UpgradeTable.value(id, level)
	if id == UpgradeTable.GREASE:
		stat = 100.0 * (1.0 - stat / UpgradeTable.value(id, 0))
	elif id == UpgradeTable.JACKET:
		stat = 100.0 * (1.0 - stat)
	elif id == UpgradeTable.BEACON:
		stat *= 100.0
	elif id == UpgradeTable.CABLE:
		stat *= CableTable.LENGTH[profile.cable]
	elif id == UpgradeTable.BOOTS:
		stat = 100.0 * (UpgradeTable.value(id, 0) / stat - 1.0)
	var pattern: String = UNITS[id]
	if roundi(stat) == 0:
		pattern = pattern.trim_prefix("-").trim_prefix("+")
	if pattern.contains("%.1f"):
		return pattern % stat
	return pattern % roundi(stat)


func _show_detail(id: StringName) -> void:
	_room.show_part(id)
	_detail_name.text = UpgradeTable.name_key(id)
	if _now != null:
		_play(id)
	_detail_text.text = UpgradeTable.text_key(id)
	var price: int = profile.next_cost(id)
	if price > profile.money and not profile.is_maxed(id):
		# Says how far away it is, so a player who cannot buy yet knows what one more dive is for.
		_detail_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		_detail_text.text = (
			"%s %s"
			% [
				tr(UpgradeTable.text_key(id)),
				tr("SHOP_MISSING").format({"count": price - profile.money})
			]
		)
	else:
		_detail_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_INHERIT


## The part at work now, and beside it what the next level changes.
func _play(id: StringName) -> void:
	var level: int = profile.level(id)
	_now.cable = profile.cable
	_next.cable = profile.cable
	_now.play(id, level)
	_now_text.text = _stat_text(id, level)
	_next_side.visible = not profile.is_maxed(id)
	if _next_side.visible:
		_next.play(id, level + 1)
		_next_text.text = _stat_text(id, level + 1)
		_next_text.add_theme_color_override("font_color", Palette.ACCENT_BRIGHT)


func _on_new_mine() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"SHOP_NEW_MINE_TITLE", "SHOP_NEW_MINE_TEXT", "SHOP_NEW_MINE_CONFIRM"
	)
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_new_mine_answer)


func _on_new_mine_answer(confirmed: bool) -> void:
	if confirmed:
		new_mine_requested.emit()
