class_name RelicPopup
extends Control
## A found relic: its name and what it changes for the rest of this mine. A chest with two
## of them asks which one to take. All cards of a page are alike: as tall as the tallest, picture
## and name on one line at the top, the words under them on one line too, the way to take it last.

signal closed

const CARD: Vector2 = Vector2(600.0, 456.0)
## Three of them have to fit beside one another, and what is different in a round is said shortly.
const SLIM_CARD: Vector2 = Vector2(510.0, 390.0)
const CARD_MARGIN: int = 26
const CARD_TITLE: int = 50
const ICON: float = 130.0

## One relic to read about, or two to choose from.
var relics: PackedInt32Array = PackedInt32Array()
## Which of them was taken.
var picked: int = 0
## What both of them cost, 0 when that is not for sale, and the money to pay with.
var both_price: int = 0
var purse: int = 0
## What is different counts until the next winch, not until the bottom of a round.
var in_mine: bool = false
## The card that is looked at first.
var first: int = 0
## The machines hang in the hall he stands in.
var is_here: bool = false
## The patent of this hall he has already, -1 for none, and what is said under the two of them.
var own: int = -1
var hint: String = ""
## Seconds in which the cards do not listen yet.
var deaf: float = 0.0
## Seconds the card waits for the light of its chest.
var wait: float = 0.0

var _buttons: Array[Button] = []
## The picture and the name of every card.
var _heads: Array[Container] = []
var _titles: Array[Label] = []
var _panel: Control


func _ready() -> void:
	name = "RelicPopup"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.dim(self, 0.7)
	var center: Container = PhonePage.frame(self)
	if relics.size() > 1:
		_build_choice(center)
	else:
		_build_single(center)
	for title: Label in _titles:
		Parts.whole_words(title)
	_panel.add_to_group(Toast.AVOID)
	UiOverlay.focus(_buttons[first])
	if wait > 0.0:
		# The mine stays in sight until the chest has had its moment.
		modulate.a = 0.0
		await get_tree().create_timer(wait).timeout
	Juice.fade_in(self, 0.2)
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.3, 0.8)


func _process(delta: float) -> void:
	deaf = maxf(deaf - delta, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if relics.has(own):
		pick(relics.find(own))
	elif relics.size() > 1:
		# A chest with two relics stays open until one of them is taken.
		_buttons[first].grab_focus()
		Audio.play_ui(&"ui_back")
	else:
		close()


## The two machines of the hall he stands in: the one he walked up to comes first, and the one he
## has can be kept.
func ask_for_patent(sim: MineSim) -> void:
	var hall: int = PatentTable.hall_of(relics[0])
	hint = tr("RELIC_HINT")
	if PatentRules.hall_at(sim.cell) != hall:
		return
	is_here = true
	first = clampi(sim.offer_pick, 0, relics.size() - 1)
	own = PatentRules.taken(sim, hall)
	hint = Phrase.count("PATENT_TRIAL", PatentRules.trials_left(sim, hall))
	if PatentRules.takes_both(sim, hall):
		hint = tr("PATENT_BOTH")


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


func _build_single(center: Container) -> void:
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


func _build_choice(center: Container) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	center.add_child(column)
	_panel = column
	var title: Label = Parts.label(column, &"HeaderLabel", _choose_key())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	column.add_child(row)
	for at: int in relics.size():
		var button: Button = Button.new()
		button.name = "Relic%d" % at
		button.theme_type_variation = &"CardButton"
		button.custom_minimum_size = SLIM_CARD if _is_twist() else CARD
		button.pressed.connect(pick.bind(at))
		row.add_child(button)
		_buttons.append(button)
		var box: VBoxContainer = VBoxContainer.new()
		box.add_theme_constant_override("separation", 18)
		_fill(box, relics[at], 0.0).add_theme_font_size_override("font_size", CARD_TITLE)
		var gap: Control = Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(gap)
		var take: Label = Parts.label(box, &"AccentLabel", _take_key(relics[at]))
		take.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		Parts.into_card(button, box, CARD_MARGIN)
	Parts.level(_heads)
	# Both for money only once the purse can pay: an offer far out of reach is noise to a new
	# player.
	if both_price > 0 and purse >= both_price:
		_build_both(column)
	for at: int in relics.size():
		# Left and right move between the cards, never down to the button below them.
		var before: Button = _buttons[posmod(at - 1, relics.size())]
		var after: Button = _buttons[(at + 1) % relics.size()]
		_buttons[at].focus_neighbor_left = _buttons[at].get_path_to(before)
		_buttons[at].focus_neighbor_right = _buttons[at].get_path_to(after)
	# On a plate of its own: the mine behind the page is not one dark plane.
	var plate: PanelContainer = PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ground: StyleBoxFlat = StyleBoxFlat.new()
	ground.bg_color = Palette.BACKGROUND_DEEP
	ground.content_margin_left = 24.0
	ground.content_margin_right = 24.0
	ground.set_expand_margin_all(8.0)
	plate.add_theme_stylebox_override("panel", ground)
	column.add_child(plate)
	var under: Label = Parts.label(plate, &"DimLabel", _hint_key() if hint.is_empty() else hint)
	if not hint.is_empty():
		under.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _is_twist() -> bool:
	return TwistTable.is_valid(relics[0])


func _hint_key() -> String:
	if _is_twist():
		return "TWIST_HINT_MINE" if in_mine else "TWIST_HINT"
	return "RELIC_HINT"


func _choose_key() -> String:
	if _is_twist():
		return "TWIST_CHOOSE_MINE" if in_mine else "TWIST_CHOOSE"
	if not PatentTable.is_valid(relics[0]):
		return "RELIC_CHOOSE"
	if own >= 0:
		return "PATENT_CHANGE"
	return "PATENT_CHOOSE_HERE" if is_here else "PATENT_CHOOSE"


func _take_key(relic: int) -> String:
	if not PatentTable.is_valid(relic):
		return "RELIC_TAKE"
	return "PATENT_KEEP" if relic == own else "PATENT_TAKE"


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
	_heads.append(row)
	row.add_child(_shrine(relic))
	var title: Label = Parts.label(row, &"HeaderLabel", RelicTable.name_key(relic))
	title.uppercase = true
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_color_override("font_color", Palette.ACCENT_BRIGHT)
	_titles.append(title)
	var text: Label = Parts.label(column, &"", RelicTable.text_key(relic))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(width, 0.0)
	return title


## The relic in its own light, in the lined box it came in.
static func _shrine(relic: int) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var lining: StyleBoxFlat = StyleBoxFlat.new()
	lining.bg_color = Color("3b1626")
	lining.border_color = Color("c98a34")
	lining.set_border_width_all(4)
	lining.shadow_color = Color(1.0, 0.72, 0.36, 0.28)
	lining.shadow_size = 22
	box.add_theme_stylebox_override("panel", lining)
	box.add_child(Emblem.create(Emblem.relic(relic), ICON))
	return box
