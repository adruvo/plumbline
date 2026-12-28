class_name ChartScreen
extends Control
## The choice of the next mine: three charts of three natures, each with an order. What is
## drawn on a chart is the real mine, so a cable can be picked to fit it. Every card has the
## same things in the same places: the drawing, the name, six bars, the order.

## world is the mine that was dug for the drawing.
signal chosen(chart: Chart, world: MineWorld)

## The yard must not flash up between this page and the choice of the cable.
const LINGER: float = 0.5
const CARD: Vector2 = Vector2(566.0, 862.0)
## On a phone a card is lower: what the mine is like and its order stand under the cards for the
## chosen one, and a tap chooses a card before a second tap or "Dig here" takes it.
const CARD_PHONE: Vector2 = Vector2(0.0, 400.0)
const MAP_DOT_PHONE: float = 1.5
## Room for the longest words, so that bars and orders of three cards lie on one line.
const ABOUT_ROOM: float = 126.0
const ORDER_ROOM: float = 284.0

var charts: Array[Chart] = []
var profile: Profile

var _is_picked: bool = false

var _panel: VBoxContainer
var _row: HBoxContainer
var _redraw: Button
var _money: Label
var _cards: Array[Button] = []
var _maps: Array[ChartMap] = []
var _signatures: Array[ChartSignature] = []
var _shares: Array[PackedFloat32Array] = [
	PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()
]
var _worlds: Array[MineWorld] = [null, null, null]
var _tasks: Dictionary[int, int] = {}
## The card a phone shows under the row and takes with "Dig here".
var _selected: int = 0
var _about: Label
var _order: Label
var _goal: Label
var _reward: Label


func _ready() -> void:
	name = "ChartScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var table: WorkshopView = WorkshopView.new()
	table.is_table = true
	table.dim = 0.35
	add_child(table)
	var center: Container = PhonePage.frame(self, true)
	_panel = VBoxContainer.new()
	_panel.add_to_group(Toast.AVOID)
	_panel.add_theme_constant_override("separation", 16)
	center.add_child(_panel)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	_panel.add_child(header)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", -6)
	header.add_child(titles)
	Parts.label(titles, &"HeaderLabel", "CHART_TITLE").uppercase = true
	Parts.label(titles, &"DimLabel", "CHART_SUB")
	_redraw = Parts.button(header, "", false)
	_redraw.name = "Redraw"
	_redraw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_redraw.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_redraw.pressed.connect(redraw)
	_money = Parts.purse(header)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 20)
	_panel.add_child(_row)
	if PhonePage.active():
		_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_build_detail()
	_lay_out()
	Juice.fade_in(self, 0.18)
	await get_tree().process_frame
	_deal()


## Puts the three charts on the table and starts to dig their mines.
func _lay_out() -> void:
	_money.text = str(profile.money)
	_redraw.text = tr("CHART_REDRAW").format({"price": profile.redraw_price()})
	_redraw.visible = profile.money >= profile.redraw_price()
	for old: Button in _cards:
		old.queue_free()
	_cards.clear()
	_maps.clear()
	_signatures.clear()
	for at: int in charts.size():
		var made: Button = _build_card(at)
		_row.add_child(made)
		_cards.append(made)
		_tasks[at] = WorkerThreadPool.add_task(_dig.bind(at))
	_select(0)
	UiOverlay.focus(_cards[0])


## Three other charts for money.
func redraw() -> void:
	if not is_drawn() or not profile.redraw_charts():
		Audio.play_ui(&"ui_error")
		return
	Audio.play_sfx(&"buy")
	charts = profile.charts()
	_lay_out()


func _process(_delta: float) -> void:
	for at: int in _tasks.keys():
		if WorkerThreadPool.is_task_completed(_tasks[at]):
			_collect(at)
			# One drawing a frame.
			return


func _exit_tree() -> void:
	for at: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[at])
	_tasks.clear()


## There is no way around the choice: back points at the cards.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_cards[0].grab_focus()
		Audio.play_ui(&"ui_back")


func card(at: int) -> Button:
	return _cards[at]


## True once every mine is on paper.
func is_drawn() -> bool:
	return _tasks.is_empty()


func pick(at: int) -> void:
	if _is_picked:
		return
	_is_picked = true
	if _tasks.has(at):
		_collect(at)
	Audio.play_ui(&"ui_confirm")
	UiOverlay.close(self, LINGER)
	chosen.emit(charts[at], _worlds[at])


func _dig(at: int) -> void:
	_worlds[at] = MineWorld.generate_career(charts[at].world_seed, charts[at].nature)
	_shares[at] = ChartSignature.measure(_worlds[at])


func _collect(at: int) -> void:
	WorkerThreadPool.wait_for_task_completion(_tasks[at])
	_tasks.erase(at)
	_maps[at].show_world(_worlds[at])
	_signatures[at].show_shares(_shares[at])


## The charts are laid on the table one after the other.
func _deal() -> void:
	var shown: Array[Control] = []
	shown.assign(_cards)
	Parts.cascade(shown, 0.08)


func _build_card(at: int) -> Button:
	var chart: Chart = charts[at]
	var button: Button = Button.new()
	button.name = "Chart%d" % at
	button.theme_type_variation = &"PaperButton"
	button.custom_minimum_size = CARD
	button.pressed.connect(pick.bind(at))
	var phone: bool = PhonePage.active()
	if phone:
		button.custom_minimum_size = CARD_PHONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.disconnect(pick)
		button.pressed.connect(_on_phone_pressed.bind(at))
		button.focus_entered.connect(_on_focus.bind(at))
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 24)
	button.add_child(row)
	var map: ChartMap = ChartMap.new()
	if phone:
		map.dot = MAP_DOT_PHONE
	row.add_child(map)
	_maps.append(map)
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	row.add_child(box)
	var title: Label = _paragraph(box, NatureTable.name_key(chart.nature), MaterialBox.INK_RED)
	title.uppercase = true
	title.add_theme_font_override("font", get_theme_font(&"font", &"HeaderLabel"))
	title.add_theme_font_size_override("font_size", 48)
	if not phone:
		var about: Label = _paragraph(box, NatureTable.text_key(chart.nature), MaterialBox.INK)
		about.custom_minimum_size.y = ABOUT_ROOM
		if profile.hearts > 0:
			var heart: Label = _paragraph(box, "", MaterialBox.INK_RED)
			heart.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			heart.text = heart_text(chart.nature)
			heart.add_theme_font_size_override("font_size", 23)
	var signature: ChartSignature = ChartSignature.new()
	if phone:
		signature.gap = 8
	var slate: PanelContainer = PanelContainer.new()
	slate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slate.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	var ground: StyleBoxFlat = StyleBoxFlat.new()
	ground.bg_color = Color("1f1713")
	ground.border_color = Color("5b3a27")
	ground.set_border_width_all(3)
	ground.set_content_margin_all(12)
	slate.add_theme_stylebox_override("panel", ground)
	slate.add_child(signature)
	box.add_child(slate)
	_signatures.append(signature)
	if not phone:
		_build_order(box, chart)
	# A nature no heart came out of yet is a mark the ledger still misses.
	# The mark wraps beside the take: as one long line it made the card wider than the card.
	var foot: HBoxContainer = HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", 16)
	box.add_child(foot)
	var mark: Label = _paragraph(foot, "CHART_UNBEATEN", MaterialBox.INK_RED)
	mark.name = "Unbeaten"
	mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.add_theme_font_size_override("font_size", 24)
	mark.visible = not GreatWinch.has(profile, chart.nature)
	if phone:
		return button
	var take: Label = Parts.label(foot, &"AccentLabel", "CHART_TAKE")
	take.uppercase = true
	take.add_theme_color_override("font_color", MaterialBox.INK_GREEN)
	take.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	take.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	take.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return button


## Phone: what the chosen mine is like and its order, under the cards, and the way to take it.
func _build_detail() -> void:
	var detail: PanelContainer = PanelContainer.new()
	detail.theme_type_variation = &"RowPanel"
	_panel.add_child(detail)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	detail.add_child(row)
	_about = _paragraph(row, "", Palette.TEXT, true)
	_about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_about.size_flags_stretch_ratio = 0.8
	var order: VBoxContainer = VBoxContainer.new()
	order.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	order.add_theme_constant_override("separation", 2)
	row.add_child(order)
	_order = _paragraph(order, "", Palette.ACCENT_BRIGHT, true)
	_goal = _paragraph(order, "", Palette.TEXT, true)
	_reward = _paragraph(order, "", Palette.gold(), true)
	var take: Button = Parts.button(row, "CHART_TAKE", true)
	take.name = "Take"
	take.custom_minimum_size.x = 260.0
	take.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	PhonePage.touch(take)
	take.pressed.connect(func() -> void: pick(_selected))


## Phone: a tap on another card chooses it, a tap on the chosen one takes it.
func _on_phone_pressed(at: int) -> void:
	if at != _selected:
		Audio.play_ui(&"ui_hover")
		_select(at)
		return
	pick(at)


## Keys and pads choose by moving the focus; a finger chooses by tapping.
func _on_focus(at: int) -> void:
	if InputHints.device != InputGlyphs.Device.TOUCH:
		_select(at)


## The card under the detail, for tests.
func selected() -> int:
	return _selected


func _select(at: int) -> void:
	_selected = at
	if _about == null:
		return
	for index: int in _cards.size():
		if index == at:
			var chosen: StyleBox = _cards[index].get_theme_stylebox(&"pressed")
			_cards[index].add_theme_stylebox_override(&"normal", chosen)
		else:
			_cards[index].remove_theme_stylebox_override(&"normal")
	var chart: Chart = charts[at]
	_about.text = tr(NatureTable.text_key(chart.nature))
	if profile.hearts > 0:
		_about.text = heart_text(chart.nature)
	var known: bool = OrderTable.is_valid(chart.order)
	_order.visible = known
	_goal.visible = known
	_reward.visible = known
	if not known:
		return
	_order.text = tr("ORDER_TITLE").format({"name": tr(OrderTable.name_key(chart.order))})
	_goal.text = tr(OrderTable.text_key(chart.order))
	_reward.text = reward_text(chart)


## Its heart, and how that comes up: he can take what it needs with him.
func heart_text(nature: int) -> String:
	var rule: String = HeartTable.rule_key(nature)
	if profile.hearts > 0:
		rule = HeartTable.journey_key(nature)
	return "%s. %s" % [tr(HeartTable.name_key(nature)), tr(rule)]


func _build_order(box: VBoxContainer, chart: Chart) -> void:
	var order: int = chart.order
	if not OrderTable.is_valid(order):
		return
	var slip: PanelContainer = PanelContainer.new()
	slip.theme_type_variation = &"NotePanel"
	slip.custom_minimum_size.y = ORDER_ROOM
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(slip)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 6)
	slip.add_child(lines)
	var title: String = tr("ORDER_TITLE").format({"name": tr(OrderTable.name_key(order))})
	_paragraph(lines, title, MaterialBox.INK_GREEN, true)
	var goal: Label = _paragraph(lines, OrderTable.text_key(order), MaterialBox.INK)
	goal.size_flags_vertical = Control.SIZE_EXPAND
	_paragraph(lines, reward_text(chart), MaterialBox.INK_RED, true)


## What the order of a chart pays: money, and the relic it opens.
func reward_text(chart: Chart) -> String:
	var money: int = OrderTable.pay(profile.shift, chart.nature)
	if chart.relic < 0:
		return "+%d" % money
	var relic: String = tr(RelicTable.name_key(chart.relic))
	return tr("CHART_PAY").format({"money": "+%d" % money, "relic": relic})


func _paragraph(parent: Control, text: String, color: Color, ready_text: bool = false) -> Label:
	var label: Label = Parts.label(parent, &"", text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	if ready_text:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label
