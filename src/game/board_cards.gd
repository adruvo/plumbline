class_name BoardCards
extends HBoxContainer
## The two slips of the board while the miner stands at a winch: a picture, a few words, how deep
## and on which side, what it pays and the key that takes it. A click or a finger on a slip does
## the same. The one he has gets a pin, the other one steps back.

const SLIP: Vector2 = Vector2(388.0, 104.0)
const ICON: float = 72.0
const PAPER: Color = Color("f1e2b8")
const SHADE: Color = Color("b89a62")
const INK: Color = Color("35241a")
const PAY_INK: Color = Color("8a3f12")
const PIN: Color = Color("d9463c")
const ACTIONS: Array[StringName] = [MinerHands.SEND, MinerHands.STRIKE]

var _slips: Array[PanelContainer] = []
var _icons: Array[TextureRect] = []
var _words: Array[Label] = []
var _places: Array[Label] = []
var _pays: Array[Label] = []
var _shown: String = ""
var _pressed: StringName = &""


func _init() -> void:
	name = "BoardCards"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 18)
	visible = false


func _ready() -> void:
	add_to_group(Toast.AVOID)
	for index: int in JobTable.SLIPS:
		_build(index)


func _build(index: int) -> void:
	var slip: PanelContainer = PanelContainer.new()
	slip.name = "Slip%d" % (index + 1)
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip.custom_minimum_size = SLIP
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.border_color = SHADE
	paper.border_width_bottom = 5
	paper.border_width_right = 3
	paper.set_content_margin_all(12.0)
	paper.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	paper.shadow_size = 8
	slip.add_theme_stylebox_override("panel", paper)
	slip.draw.connect(_draw_pin.bind(slip, index))
	add_child(slip)
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	slip.add_child(row)
	var icon: TextureRect = Emblem.create(JobArt.icon(0), ICON)
	row.add_child(icon)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 2)
	row.add_child(column)
	var words: Label = _label(column, INK)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD
	words.custom_minimum_size.x = SLIP.x - ICON - 110.0
	words.add_theme_constant_override("line_spacing", -4)
	var foot: HBoxContainer = HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_theme_constant_override("separation", 8)
	column.add_child(foot)
	var place: Label = _label(foot, INK.lightened(0.2))
	place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# It wraps rather than push the slip under the tools at its side.
	place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(HudIcon.create(HudIcon.Kind.COIN, 26.0))
	var pay: Label = _label(foot, PAY_INK)
	var keys: HintBar = HintBar.new()
	keys.set_hints([ACTIONS[index]], [""])
	keys.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(keys)
	_slips.append(slip)
	_icons.append(icon)
	_words.append(words)
	_places.append(place)
	_pays.append(pay)


func _label(parent: Control, color: Color) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = &"TipLabel"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_font_size_override("font_size", 24)
	parent.add_child(label)
	return label


## Call every frame.
func refresh(sim: MineSim) -> void:
	if not _pressed.is_empty():
		Input.action_release(_pressed)
		_pressed = &""
	var board: JobBoard = sim.board
	visible = sim.at_base() and not board.slips.is_empty() and not board.built
	visible = visible and board.deck.is_empty()
	if not visible:
		return
	var state: String = (
		"%d %d %d %s"
		% [sim.tales.trip, board.taken, sim.world.seed_value, TranslationServer.get_locale()]
	)
	if state == _shown:
		return
	_shown = state
	for index: int in _slips.size():
		_slips[index].visible = index < board.slips.size()
		if index >= board.slips.size():
			continue
		var slip: JobSlip = board.slips[index]
		_icons[index].texture = JobArt.icon(slip.kind)
		_words[index].text = tr(JobTable.goal_key(slip.kind))
		_places[index].text = JobWords.where(sim, slip)
		_places[index].custom_minimum_size.x = 0.0
		Parts.whole_words(_places[index])
		_pays[index].text = JobWords.pay(slip)
		var steps_back: bool = board.taken >= 0 and board.taken != index
		_slips[index].modulate = Color(1.0, 1.0, 1.0, 0.5) if steps_back else Color.WHITE
		_slips[index].set_meta(&"taken", board.taken == index)
		_slips[index].queue_redraw()


func _draw_pin(slip: PanelContainer, _index: int) -> void:
	if slip.get_meta(&"taken", false) != true:
		return
	var area: Rect2 = Rect2(Vector2.ZERO, slip.size)
	slip.draw_rect(area.grow(3.0), PIN, false, 4.0)
	var at: Vector2 = Vector2(slip.size.x * 0.5, 2.0)
	slip.draw_circle(at + Vector2(2.0, 4.0), 11.0, Color(0.0, 0.0, 0.0, 0.3))
	slip.draw_circle(at, 11.0, PIN)
	slip.draw_circle(at - Vector2(3.0, 3.0), 4.0, PIN.lightened(0.5))


## The action of the slip under this point of the screen, empty for none.
func action_at(point: Vector2) -> StringName:
	for index: int in _slips.size():
		if _slips[index].is_visible_in_tree() and _slips[index].get_global_rect().has_point(point):
			return ACTIONS[index]
	return &""


## A finger takes the slip itself. The mouse asks GameHud.action_at.
func _input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null or not touch.pressed or not is_visible_in_tree():
		return
	var action: StringName = action_at(touch.position)
	if action.is_empty() or not _pressed.is_empty():
		return
	_pressed = action
	Input.action_press(action)
	get_viewport().set_input_as_handled()
