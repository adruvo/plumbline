class_name ChartScreen
extends Control
## The choice of the next mine: three charts of three natures, each with an order. What is
## drawn on a chart is the real mine, so a cable can be picked to fit it. Every card has the
## same things in the same places: the drawing, the name, six bars, the order.

## world is the mine that was dug for the drawing.
signal chosen(chart: Chart, world: MineWorld)

const CARD: Vector2 = Vector2(566.0, 824.0)
## Room for the longest words, so that bars and orders of three cards lie on one line.
const ABOUT_ROOM: float = 126.0
const ORDER_ROOM: float = 284.0

var charts: Array[Chart] = []
var profile: Profile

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


func _ready() -> void:
	name = "ChartScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.dim(self, 0.96)
	var center: CenterContainer = CenterContainer.new()
	SafeArea.keep(center)
	add_child(center)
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
	_lay_out()
	Juice.fade_in(self, 0.18)
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.25, 0.94)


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
	if is_queued_for_deletion():
		return
	if _tasks.has(at):
		_collect(at)
	Audio.play_ui(&"ui_confirm")
	UiOverlay.close(self)
	chosen.emit(charts[at], _worlds[at])


func _dig(at: int) -> void:
	_worlds[at] = MineWorld.generate_charted(charts[at].world_seed, charts[at].nature)
	_shares[at] = ChartSignature.measure(_worlds[at])


func _collect(at: int) -> void:
	WorkerThreadPool.wait_for_task_completion(_tasks[at])
	_tasks.erase(at)
	_maps[at].show_world(_worlds[at])
	_signatures[at].show_shares(_shares[at])


func _build_card(at: int) -> Button:
	var chart: Chart = charts[at]
	var button: Button = Button.new()
	button.name = "Chart%d" % at
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = CARD
	button.pressed.connect(pick.bind(at))
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 24)
	button.add_child(row)
	var map: ChartMap = ChartMap.new()
	row.add_child(map)
	_maps.append(map)
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	row.add_child(box)
	var title: Label = _paragraph(box, NatureTable.name_key(chart.nature), Palette.lamp())
	title.uppercase = true
	title.add_theme_font_size_override("font_size", 40)
	var about: Label = _paragraph(box, NatureTable.text_key(chart.nature), Palette.TEXT)
	about.custom_minimum_size.y = ABOUT_ROOM
	var signature: ChartSignature = ChartSignature.new()
	signature.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	box.add_child(signature)
	_signatures.append(signature)
	_build_order(box, chart.order)
	# A nature no heart came out of yet is a mark the ledger still misses.
	# The mark wraps beside the take: as one long line it made the card wider than the card.
	var foot: HBoxContainer = HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", 16)
	box.add_child(foot)
	var mark: Label = _paragraph(foot, "CHART_UNBEATEN", Palette.gold())
	mark.name = "Unbeaten"
	mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.add_theme_font_size_override("font_size", 24)
	mark.visible = not profile.natures_won.has(chart.nature)
	var take: Label = Parts.label(foot, &"AccentLabel", "CHART_TAKE")
	take.uppercase = true
	take.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	take.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	take.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return button


func _build_order(box: VBoxContainer, order: int) -> void:
	if not OrderTable.is_valid(order):
		return
	var slip: PanelContainer = PanelContainer.new()
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = Color(0.0, 0.0, 0.0, 0.32)
	paper.border_color = Palette.gold()
	paper.border_width_left = 4
	paper.set_content_margin_all(16)
	slip.add_theme_stylebox_override("panel", paper)
	slip.custom_minimum_size.y = ORDER_ROOM
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(slip)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 6)
	slip.add_child(lines)
	var title: String = tr("ORDER_TITLE").format({"name": tr(OrderTable.name_key(order))})
	_paragraph(lines, title, Palette.ACCENT_BRIGHT, true)
	var goal: Label = _paragraph(lines, OrderTable.text_key(order), Palette.TEXT)
	goal.size_flags_vertical = Control.SIZE_EXPAND
	_paragraph(lines, reward_text(), Palette.gold(), true)


## What an order pays: money, and the next relic that is still closed.
func reward_text() -> String:
	var money: int = OrderTable.pay(profile.shift)
	var relic: int = profile.next_relic()
	if relic < 0:
		return "+%d" % money
	return tr("CHART_PAY").format({"money": "+%d" % money, "relic": tr(RelicTable.name_key(relic))})


func _paragraph(parent: Control, text: String, color: Color, ready_text: bool = false) -> Label:
	var label: Label = Parts.label(parent, &"", text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	if ready_text:
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label
