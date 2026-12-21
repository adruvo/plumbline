class_name ShopScreen
extends Control
## The winch house: upgrades as cards, a row more once the miner has earned it.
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
const CARD: Vector2 = Vector2(336.0, 164.0)
## On a phone one row of cards is limited by the width and drawn larger with narrow cards; the
## full shop is limited by the height and has room for wide ones ("-27% > -52%" beside a price).
const CARD_PHONE: Vector2 = Vector2(296.0, 150.0)
const CARD_PHONE_FULL: Vector2 = Vector2(360.0, 150.0)

var profile: Profile
## True when the mine has nothing left in reach: the new mine button is highlighted.
var suggest_new_mine: bool = false
## False on the first trips: there is nothing to leave yet.
var offer_new_mine: bool = true
## Metres the cable has lost for more than this dive, and what it costs to get them back.
var metres_lost: int = 0
var mend_price: int = 0

var _content: Container
var _panel: PanelContainer
var _money: Label
var _detail_icon: HudIcon
var _detail_name: Label
var _detail_text: Label
var _cards: Dictionary[StringName, Button] = {}
var _close: Button
var _mend: Button
var _new_mine: Button
var _accepts_input: bool = false


func _ready() -> void:
	name = "ShopScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.dim(self, 0.8)
	_content = PhonePage.frame(self)
	_panel = PanelContainer.new()
	_panel.add_to_group(Toast.AVOID)
	_content.add_child(_panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	_panel.add_child(column)
	_build_header(column)
	var grid: GridContainer = GridContainer.new()
	grid.columns = UpgradeTable.ROW
	var gap: int = 10 if PhonePage.active() else 14
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", gap)
	column.add_child(grid)
	for id: StringName in UpgradeTable.IDS:
		var card: Button = _build_card(id)
		grid.add_child(card)
		_cards[id] = card
	_build_footer(column)
	refresh()
	focus_first()
	Juice.fade_in(self, 0.14)
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.2, 0.95)
	_accepts_input = true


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
	if is_queued_for_deletion():
		return
	Audio.play_ui(&"ui_back")
	UiOverlay.close(self)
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
	if PhonePage.active():
		var offered: int = UpgradeTable.IDS.filter(profile.sells).size()
		var size_now: Vector2 = CARD_PHONE if offered <= UpgradeTable.ROW else CARD_PHONE_FULL
		for id: StringName in _cards:
			_cards[id].custom_minimum_size = size_now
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
	var button: Button = _cards[id]
	button.pivot_offset = button.size * 0.5
	Juice.punch(button, 0.07, 0.25)


func _build_header(column: VBoxContainer) -> void:
	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = "SHOP_TITLE"
	title.uppercase = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_money = Parts.purse(header)


func _build_footer(column: VBoxContainer) -> void:
	var detail: PanelContainer = PanelContainer.new()
	detail.theme_type_variation = &"RowPanel"
	column.add_child(detail)
	var detail_row: HBoxContainer = HBoxContainer.new()
	detail_row.add_theme_constant_override("separation", 14)
	detail.add_child(detail_row)
	_detail_icon = HudIcon.create(HudIcon.Kind.CABLE, 36.0)
	_detail_icon.visible = false
	detail_row.add_child(_detail_icon)
	_detail_name = Label.new()
	_detail_name.theme_type_variation = &"AccentLabel"
	_detail_name.uppercase = true
	detail_row.add_child(_detail_name)
	_detail_text = Label.new()
	_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_row.add_child(_detail_text)
	var buttons: HBoxContainer = HBoxContainer.new()
	column.add_child(buttons)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_BUY", "HINT_CLOSE"])
	hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(hints)
	_mend = Parts.button(buttons, "", false)
	_mend.name = "Mend"
	_mend.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_mend.custom_minimum_size = Vector2(0.0, 76.0)
	_mend.pressed.connect(mend_requested.emit)
	_new_mine = Button.new()
	_new_mine.text = "SHOP_NEW_MINE"
	_new_mine.custom_minimum_size = Vector2(0.0, 76.0)
	_new_mine.pressed.connect(_on_new_mine)
	_new_mine.visible = offer_new_mine or suggest_new_mine
	buttons.add_child(_new_mine)
	_close = Button.new()
	_close.theme_type_variation = &"PrimaryButton"
	_close.text = "SHOP_CLOSE"
	_close.custom_minimum_size = Vector2(0.0, 76.0)
	_close.pressed.connect(close)
	buttons.add_child(_close)
	for button: Button in [_mend, _new_mine, _close]:
		PhonePage.touch(button)


func _build_card(id: StringName) -> Button:
	var button: Button = Button.new()
	button.name = "Card_%s" % id
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = CARD
	button.pressed.connect(buy_requested.emit.bind(id))
	button.focus_entered.connect(_show_detail.bind(id))
	button.mouse_entered.connect(_show_detail.bind(id))
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	button.add_child(box)
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 12)
	box.add_child(top)
	# The picture of the upgrade, so the card reads before its words.
	var icon: HudIcon = HudIcon.create(HudIcon.UPGRADES[id], 42.0)
	icon.name = "Icon"
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(icon)
	var names: VBoxContainer = VBoxContainer.new()
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_theme_constant_override("separation", 2)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(names)
	var title: Label = Label.new()
	title.name = "Title"
	title.theme_type_variation = &"AccentLabel"
	title.text = UpgradeTable.name_key(id)
	title.uppercase = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names.add_child(title)
	var level_row: HBoxContainer = HBoxContainer.new()
	level_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_row.add_theme_constant_override("separation", 10)
	names.add_child(level_row)
	var pips: GaugeBar = GaugeBar.create(Palette.ACCENT, UpgradeTable.max_level(id), 140.0)
	pips.name = "Pips"
	pips.custom_minimum_size = Vector2(28.0 * float(UpgradeTable.max_level(id)), 14.0)
	pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	level_row.add_child(pips)
	var level: Label = Label.new()
	level.name = "Level"
	level.theme_type_variation = &"DimLabel"
	level.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_row.add_child(level)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	box.add_child(row)
	var change: Label = Label.new()
	change.name = "Change"
	change.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	change.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	change.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A long change ("18 m/s > 23 m/s") must never push the price off the card.
	change.clip_text = true
	change.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(change)
	var coin: HudIcon = HudIcon.create(HudIcon.Kind.COIN, 30.0)
	coin.name = "Coin"
	row.add_child(coin)
	var cost: Label = Label.new()
	cost.name = "Cost"
	cost.theme_type_variation = &"GoldLabel"
	cost.add_theme_font_size_override("font_size", 36)
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cost)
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
	var icon: HudIcon = button.find_child("Icon", true, false)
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
	icon.modulate = Color.WHITE if affordable else Color(1.0, 1.0, 1.0, 0.5)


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
	_detail_icon.kind = HudIcon.UPGRADES[id]
	_detail_icon.visible = true
	_detail_icon.queue_redraw()
	_detail_name.text = UpgradeTable.name_key(id)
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


func _on_new_mine() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"SHOP_NEW_MINE_TITLE", "SHOP_NEW_MINE_TEXT", "SHOP_NEW_MINE_CONFIRM"
	)
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_new_mine_answer)


func _on_new_mine_answer(confirmed: bool) -> void:
	if confirmed:
		new_mine_requested.emit()
