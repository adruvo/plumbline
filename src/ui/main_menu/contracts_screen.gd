class_name ContractsScreen
extends Control
## The board of contracts, opened from the main menu: what is asked, what it pays, what is
## done and what is still locked.

signal picked(contract: int)

const COLUMNS: int = 2
const CARD: Vector2 = Vector2(850.0, 136.0)
## The cable on loan, drawn at the left of its card.
const COIL: float = 84.0
## Cards built at once when the board opens, and per frame after that: laying out the words
## of all of them in one frame would be a visible stop.
const FIRST_CARDS: int = 6
const CARDS_PER_FRAME: int = 2

var profile: Profile
var full_game: bool = true
## Id of the contract that is in progress, "" for none.
var running: String = ""

var _cards: Array[Button] = []
var _grid: GridContainer


func _ready() -> void:
	name = "ContractsScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.table(self)
	var center: Container = PhonePage.frame(self, true)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.add_theme_constant_override("separation", -6)
	column.add_child(titles)
	Parts.label(titles, &"HeaderLabel", "CONTRACTS_TITLE").uppercase = true
	Parts.label(titles, &"DimLabel", "CONTRACTS_SUB")
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 12)
	# Five rows and a bit of the sixth, so it is plain that there is more.
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var width: float = CARD.x * float(COLUMNS) + 14.0 * float(COLUMNS - 1) + 36.0
	scroll.custom_minimum_size = Vector2(width, CARD.y * 5.35 + 60.0)
	if PhonePage.active():
		# Two cards as wide as the phone allows.
		scroll.custom_minimum_size.x = 0.0
		PhonePage.fill(scroll)
		_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(Parts.ringed(_grid))
	column.add_child(scroll)
	_add_cards(maxi(FIRST_CARDS, _first() + 1))
	_build_footer(column)
	UiOverlay.focus(_cards[_first()])
	Juice.fade_in(self, 0.16)


func _process(_delta: float) -> void:
	_add_cards(CARDS_PER_FRAME)
	if _cards.size() == ContractTable.count():
		set_process(false)


func _add_cards(count: int) -> void:
	for contract: int in range(_cards.size(), mini(_cards.size() + count, ContractTable.count())):
		var button: Button = _build_card(contract)
		_grid.add_child(button)
		_cards.append(button)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.play_ui(&"ui_back")
	UiOverlay.close(self)


func card(contract: int) -> Button:
	_add_cards(contract + 1 - _cards.size())
	return _cards[contract]


func is_open(contract: int) -> bool:
	return (
		DemoRules.contract_allowed(contract, full_game)
		and ContractRules.is_unlocked(contract, profile.deepest_layer)
	)


## The running contract, or the first open one that is not done.
func _first() -> int:
	if ContractTable.find(running) >= 0:
		return ContractTable.find(running)
	for contract: int in ContractTable.count():
		if is_open(contract) and not profile.is_contract_done(contract):
			return contract
	return 0


func _on_pressed(contract: int) -> void:
	if is_open(contract):
		picked.emit(contract)
		return
	var button: Button = _cards[contract]
	button.pivot_offset = button.size * 0.5
	Juice.punch(button, -0.03, 0.2)
	Audio.play_ui(&"ui_error")


func _build_footer(column: VBoxContainer) -> void:
	var footer: HBoxContainer = PhonePage.footer(column)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_TAKE", "HINT_BACK"])
	hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hints)
	var back: Button = Button.new()
	back.name = "Back"
	back.text = "COMMON_BACK"
	back.custom_minimum_size = Vector2(220.0, 72.0)
	PhonePage.touch(back)
	back.pressed.connect(close)
	footer.add_child(back)


func _build_card(contract: int) -> Button:
	var usable: bool = is_open(contract)
	var button: Button = Button.new()
	button.name = "Contract_%s" % ContractTable.id_of(contract)
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = CARD
	if PhonePage.active():
		button.custom_minimum_size = Vector2(0.0, CARD.y)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_on_pressed.bind(contract))
	# Lets a finger drag the list.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	button.add_child(row)
	var cable: int = ContractTable.number(contract, "cable")
	var coil: Emblem = Emblem.create(Emblem.cable(cable), COIL)
	coil.modulate = Color.WHITE if usable else Color(0.4, 0.38, 0.38, 0.7)
	row.add_child(coil)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var title: Label = Parts.label(texts, &"AccentLabel", ContractTable.name_key(contract))
	title.uppercase = true
	title.add_theme_color_override(
		"font_color", MineActors.cable_color(cable) if usable else Palette.TEXT_DIM
	)
	var text: Label = Parts.label(texts, &"", ContractTable.text_key(contract))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 25)
	text.add_theme_color_override("font_color", Palette.TEXT if usable else Palette.TEXT_DIM)
	_build_state(row, contract, usable)
	return button


## The right end of a card: the reward, a check, or why it is locked.
func _build_state(row: HBoxContainer, contract: int, usable: bool) -> void:
	var side: VBoxContainer = VBoxContainer.new()
	side.custom_minimum_size = Vector2(170.0, 0.0)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(side)
	var line: HBoxContainer = HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_END
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(line)
	if not usable:
		line.add_child(HudIcon.create(HudIcon.Kind.LOCK, 35.0))
		var layer: int = ContractTable.number(contract, "layer")
		var why: String = tr("CONTRACT_REACH").format({"layer": layer})
		if not DemoRules.contract_allowed(contract, full_game):
			why = tr("CABLE_LOCKED")
		var lock: Label = Parts.label(side, &"DimLabel", why)
		lock.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		return
	var done: bool = profile.is_contract_done(contract)
	if done:
		line.add_child(HudIcon.create(HudIcon.Kind.CHECK, 35.0))
	line.add_child(HudIcon.create(HudIcon.Kind.COIN, 35.0))
	var pay: Label = Parts.label(line, &"GoldLabel", str(ContractTable.reward(contract, done)))
	pay.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pay.add_theme_font_size_override("font_size", 36)
	if running == ContractTable.id_of(contract):
		var label: Label = Parts.label(side, &"SectionLabel", "CONTRACT_RUNNING")
		label.uppercase = true
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
