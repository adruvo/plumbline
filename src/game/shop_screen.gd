class_name ShopScreen
extends Control
## The winch house: the workshop with the winch, the miner and the parts he owns on the left,
## the parts for sale on the wall beside it, a row more once the miner has earned it.
## Emits what the player wants, the game applies it to the profile and calls refresh().

signal buy_requested(id: StringName)
signal new_mine_requested
signal mend_requested
signal relic_requested
## A harness for the heart, in the hall over it.
signal harness_requested
## The list of what could be built in the yard.
signal homes_requested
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
	&"runner": "%dx",
	&"fork": "%d m",
}
## Height of the moving pictures of the part, now and one level on.
const DEMO: float = 176.0
const DEMO_FULL: float = 144.0
const DEMO_ROOMY: float = 236.0
const DEMO_WIDE: float = 344.0
const DEMO_NARROW: float = 296.0
## The part of the screen where the workshop shows, with the sign and the ways out.
const STAGE: float = 432.0
const STAGE_PHONE: float = 420.0
const STAGE_HEIGHT: float = 400.0
const STAGE_HEIGHT_PHONE: float = 230.0
## What a line that is not always for sale takes from the room above it.
const EXTRA_LINE: float = 66.0

var profile: Profile
## True when the mine has nothing left in reach: the new mine button is highlighted.
var suggest_new_mine: bool = false
## False on the first trips: there is nothing to leave yet.
var offer_new_mine: bool = true
## Metres the cable has lost for more than this dive, and what it costs to get them back.
var metres_lost: int = 0
var mend_price: int = 0
## Price of a relic of the keeper, 0 where he sells none.
var relic_price: int = 0
var harness_price: int = 0

var _content: Container
var _panel: HBoxContainer
var _tools: HBoxContainer
var _room: WorkshopView
var _money: Label
var _detail_name: Label
var _detail_text: Label
var _now: PartDemo
var _next: PartDemo
var _now_text: Label
var _next_text: Label
var _next_side: Control
var _cards: Dictionary[StringName, ShopCard] = {}
## What is worth having most right now, and why.
var _advice: ShopAdvice = ShopAdvice.new()
var _close: Button
var _mend: Button
var _relic: Button
var _harness: Button
var _stage: Control
var _new_mine: Button
var _homes: Button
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
	_build_wall(column)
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
	if _built_roomy == _is_roomy() and (_now == null or _now.custom_minimum_size == _demo_size()):
		return
	_built_roomy = _is_roomy()
	for id: StringName in _cards:
		_cards[id].fit(_built_roomy)
	for demo: PartDemo in [_now, _next]:
		if demo != null:
			demo.custom_minimum_size = _demo_size()
	_fit_words()


## With the shelf of the tools there is less room for words: smaller ones, or the last line hangs
## out of the screen.
func _fit_words() -> void:
	if PhonePage.active():
		return
	var full: bool = UpgradeTable.TOOLS.any(profile.sells)
	_detail_name.add_theme_font_size_override("font_size", 32 if full else 40)
	_detail_text.add_theme_font_size_override("font_size", 25 if full else 30)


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
		if _cards.has(_advice.id):
			first = _cards[_advice.id]
	UiOverlay.focus(first)


## Puts a page of the winch house over the wall until it is closed.
func open_page(page: Control) -> void:
	UiOverlay.open(_content, page, self)


func close() -> void:
	if is_queued_for_deletion() or _rests:
		return
	Audio.play_ui(&"ui_back")
	UiOverlay.close(self)
	if has_meta(UiOverlay.META_KEPT):
		_rest()
	closed.emit()


func card(id: StringName) -> ShopCard:
	return _cards[id]


func mend_button() -> Button:
	return _mend


func relic_button() -> Button:
	return _relic


func harness_button() -> Button:
	return _harness


func homes_button() -> Button:
	return _homes


func new_mine_button() -> Button:
	return _new_mine


## Updates every card from the profile. Call after a purchase.
func refresh() -> void:
	_money.text = str(profile.money)
	_mend.visible = metres_lost > 0
	_mend.text = tr("SHOP_MEND").format({"count": metres_lost, "price": mend_price})
	var rich: bool = profile.money >= mend_price
	_mend.add_theme_color_override("font_color", Palette.gold() if rich else Palette.TEXT_DIM)
	_relic.visible = relic_price > 0
	_relic.text = tr("SHOP_RELIC").format({"price": relic_price})
	rich = profile.money >= relic_price
	_relic.add_theme_color_override("font_color", Palette.gold() if rich else Palette.TEXT_DIM)
	_harness.visible = harness_price > 0
	_harness.text = tr("SHOP_HARNESS").format({"price": harness_price})
	rich = profile.money >= harness_price
	_harness.add_theme_color_override("font_color", Palette.gold() if rich else Palette.TEXT_DIM)
	var room: float = STAGE_HEIGHT_PHONE if PhonePage.active() else STAGE_HEIGHT
	_homes.visible = Homestead.is_open(profile)
	for line: Button in [_mend, _relic, _harness]:
		room -= EXTRA_LINE if line.visible else 0.0
	_stage.custom_minimum_size.y = maxf(room, 60.0)
	_advice = ShopAdvice.of(profile, profile.money)
	for id: StringName in _cards:
		_cards[id].visible = profile.sells(id)
		_cards[id].fill(profile, _change_of(id), _advice)
	_tools.visible = UpgradeTable.TOOLS.any(profile.sells)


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


## Five groups side by side, each on its own boards under its own sign.
func _build_wall(column: VBoxContainer) -> void:
	var wall: HBoxContainer = HBoxContainer.new()
	wall.add_theme_constant_override("separation", 10)
	column.add_child(wall)
	_build_tools(column)
	for group: int in UpgradeTable.GROUPS.size():
		var shelf: VBoxContainer = VBoxContainer.new()
		shelf.add_theme_constant_override("separation", 8)
		wall.add_child(shelf)
		var title: Label = Parts.label(shelf, &"DialWord", UpgradeTable.GROUP_KEYS[group])
		title.uppercase = true
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 27)
		title.add_theme_color_override("font_color", ShelfBox.light_of(group))
		for id: StringName in UpgradeTable.GROUPS[group]:
			var card: ShopCard = ShopCard.create(id)
			card.fit(_built_roomy)
			card.pressed.connect(buy_requested.emit.bind(id))
			card.focus_entered.connect(_show_detail.bind(id))
			card.mouse_entered.connect(_show_detail.bind(id))
			shelf.add_child(card)
			_cards[id] = card


## Under the wall lie the tools that are found in the mine, on wide boards.
func _build_tools(column: VBoxContainer) -> void:
	_tools = HBoxContainer.new()
	_tools.add_theme_constant_override("separation", 10)
	column.add_child(_tools)
	for id: StringName in UpgradeTable.TOOLS:
		var card: ShopCard = ShopCard.create(id, true)
		card.fit(_built_roomy)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed.connect(buy_requested.emit.bind(id))
		card.focus_entered.connect(_show_detail.bind(id))
		card.mouse_entered.connect(_show_detail.bind(id))
		_tools.add_child(card)
		_cards[id] = card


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
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(stage)
	_stage = stage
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
		_fit_words()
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


## Groups of two parts at most leave room for larger cards.
func _is_roomy() -> bool:
	for group: Array in UpgradeTable.GROUPS:
		if group.all(func(id: StringName) -> bool: return profile.sells(id)):
			return false
	return true


func _build_ways_out(left: VBoxContainer) -> void:
	_mend = Parts.button(left, "", false)
	_mend.name = "Mend"
	_mend.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_mend.theme_type_variation = &"SmallButton"
	_mend.pressed.connect(mend_requested.emit)
	_relic = Parts.button(left, "", false)
	_relic.name = "Relic"
	_relic.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_relic.theme_type_variation = &"SmallButton"
	_relic.pressed.connect(relic_requested.emit)
	_harness = Parts.button(left, "", false)
	_harness.name = "Harness"
	_harness.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_harness.theme_type_variation = &"SmallButton"
	_harness.pressed.connect(harness_requested.emit)
	# Side by side: the wall has no room for one more line.
	var pair: HBoxContainer = HBoxContainer.new()
	pair.add_theme_constant_override("separation", 12)
	left.add_child(pair)
	_homes = Parts.button(pair, "SHOP_HOMES", false)
	_homes.name = "Homes"
	_homes.pressed.connect(homes_requested.emit)
	_new_mine = Parts.button(pair, "SHOP_NEW_MINE", false)
	for button: Button in [_homes, _new_mine]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.theme_type_variation = &"SmallButton"
	_new_mine.pressed.connect(_on_new_mine)
	_close = Parts.button(left, "SHOP_CLOSE", true)
	_close.name = "Close"
	_close.pressed.connect(close)
	for button: Button in [_mend, _relic, _harness, _homes, _new_mine, _close]:
		button.custom_minimum_size = Vector2(0.0, 72.0)
		PhonePage.touch(button)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_BUY", "HINT_CLOSE"])
	hints.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(hints)


func _demo_size() -> Vector2:
	if UpgradeTable.TOOLS.any(profile.sells):
		return Vector2(DEMO_NARROW, DEMO_FULL)
	return Vector2(DEMO_WIDE, DEMO_ROOMY if _is_roomy() else DEMO)


## "18 m/s > 23 m/s" says the unit once: "18 > 23 m/s", so it fits on the card.
static func change_text(now: String, next: String) -> String:
	var unit: int = now.rfind(" ")
	if unit > 0 and next.ends_with(now.substr(unit)):
		now = now.substr(0, unit)
	return "%s > %s" % [now, next]


## What the next level brings, or what the last one stands for.
func _change_of(id: StringName) -> String:
	var level: int = profile.level(id)
	if profile.is_maxed(id):
		return _stat_text(id, level)
	return ShopScreen.change_text(_stat_text(id, level), _stat_text(id, level + 1))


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
	var words: PackedStringArray = PackedStringArray([tr(UpgradeTable.text_key(id))])
	if id == _advice.id:
		# First why this one: it is what the last trip asked for.
		words.insert(0, tr(_advice.text_key()))
	var price: int = profile.next_cost(id)
	if price > profile.money and not profile.is_maxed(id):
		# Says how far away it is, so a player who cannot buy yet knows what one more dive is for.
		words.append(tr("SHOP_MISSING").format({"count": price - profile.money}))
	_detail_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_detail_text.text = " ".join(words)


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
