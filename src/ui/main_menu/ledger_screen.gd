class_name LedgerScreen
extends Control
## The ledger, opened from the main menu: on the left the seals, the highest shift each cable
## brought a heart up on and the natures a heart came out of; on the right every achievement,
## earned or not. Mastery goals the player can read at a glance.

const ROW: Vector2 = Vector2(960.0, 92.0)
const SEAL: float = 36.0
## A seal on a phone, where the page is drawn larger.
const SEAL_PHONE: float = 34.0
## Rows built at once when the ledger opens, and per frame after that, with one cable of the
## seals: laying out the words of all of them in one frame would be a visible stop.
const FIRST_ROWS: int = 1
const ROWS_PER_FRAME: int = 2
const SHELF_COLUMNS: int = 16
const SIDE_PHONE: int = 48
const TOY: Vector2 = Vector2(33.0, 40.0)
const TOY_PHONE: Vector2 = Vector2(32.0, 28.0)
const NATURE_ICONS: Array[HudIcon.Kind] = [
	HudIcon.Kind.CHECK,
	HudIcon.Kind.CAVERN,
	HudIcon.Kind.PLATE,
	HudIcon.Kind.WATER,
	HudIcon.Kind.MAGNET,
	HudIcon.Kind.HEAT,
	HudIcon.Kind.LIVING,
]

var profile: Profile

var _rows: Array[Button] = []
## Parts of the left side that are not there yet, one of them is built per frame.
var _steps: Array[Callable] = []
var _list: VBoxContainer
var _sub: Label
var _shelf_words: Label


func _ready() -> void:
	name = "LedgerScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.table(self)
	var center: Container = PhonePage.frame(self, true)
	if PhonePage.active():
		# The two columns are as wide as the screen: without it they would touch its edges.
		for side: String in ["margin_left", "margin_right"]:
			center.add_theme_constant_override(side, SIDE_PHONE)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	var titles: VBoxContainer = VBoxContainer.new()
	titles.add_theme_constant_override("separation", -6)
	column.add_child(titles)
	Parts.label(titles, &"HeaderLabel", "LEDGER_TITLE").uppercase = true
	_sub = Parts.label(titles, &"DimLabel", "")
	_sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_count()
	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 36)
	# On a phone the list takes the height the seals leave.
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	_build_seals(body)
	_build_feats(body)
	_build_footer(column)
	UiOverlay.focus(_rows[0])
	Juice.fade_in(self, 0.16)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _sub != null:
		_count()
		if _shelf_words != null:
			_say_the_last()


func _process(_delta: float) -> void:
	_add_rows(ROWS_PER_FRAME)
	if not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		step.call()
	if _steps.is_empty() and _rows.size() == AchievementTable.IDS.size():
		set_process(false)


func _count() -> void:
	var progress: Vector2i = AchievementRules.progress(profile)
	_sub.text = tr("LEDGER_SUB").format({"done": progress.x, "all": progress.y})


func _add_rows(count: int) -> void:
	var last: int = mini(_rows.size() + count, AchievementTable.IDS.size())
	for at: int in range(_rows.size(), last):
		var id: String = AchievementTable.IDS[at]
		var row: Button = _feat(id, profile.feats.has(id))
		_list.add_child(row)
		_rows.append(row)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.play_ui(&"ui_back")
	UiOverlay.close(self)


func feat_row(index: int) -> Button:
	_add_rows(index + 1 - _rows.size())
	return _rows[index]


## One line per cable: its name and a seal for every shift up to the best heart.
func _build_seals(body: HBoxContainer) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"HudPanel"
	if PhonePage.active():
		panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 3 if PhonePage.active() else 11)
	panel.add_child(box)
	Parts.label(box, &"SectionLabel", "LEDGER_SEALS").uppercase = true
	Parts.label(box, &"DimLabel", "LEDGER_SEALS_TEXT")
	var grid: GridContainer = GridContainer.new()
	grid.columns = ShiftTable.LAST + 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4 if PhonePage.active() else 9)
	box.add_child(grid)
	Parts.label(grid, &"DimLabel", "")
	for shift: int in ShiftTable.LAST + 1:
		var head: Label = Parts.label(grid, &"DimLabel", str(shift))
		head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for cable: int in CableTable.COUNT:
		_steps.append(_build_cable.bind(grid, cable))
	_steps.append(_build_natures.bind(box))
	_steps.append(_build_shelf.bind(box))


func _build_cable(grid: GridContainer, cable: int) -> void:
	var title: Label = Parts.label(grid, &"", CableTable.name_key(cable))
	title.custom_minimum_size = Vector2(190.0, 0.0)
	var owned: bool = profile.owns_cable(cable)
	title.add_theme_color_override(
		"font_color", MineActors.cable_color(cable) if owned else Palette.TEXT_DIM
	)
	for shift: int in ShiftTable.LAST + 1:
		grid.add_child(_seal(profile.cable_shift[cable] >= shift, MineActors.cable_color(cable)))


func _build_natures(box: VBoxContainer) -> void:
	Parts.label(box, &"SectionLabel", "LEDGER_NATURES").uppercase = true
	var natures: HFlowContainer = HFlowContainer.new()
	natures.custom_minimum_size = Vector2(560.0, 0.0)
	natures.add_theme_constant_override("h_separation", 16)
	box.add_child(natures)
	for nature: int in NatureTable.IDS.size():
		var won: bool = profile.natures_won.has(nature)
		var item: HBoxContainer = HBoxContainer.new()
		item.modulate = Color.WHITE if won else Color(1.0, 1.0, 1.0, 0.35)
		natures.add_child(item)
		item.add_child(HudIcon.create(NATURE_ICONS[nature], 30.0))
		Parts.label(item, &"", NatureTable.name_key(nature))


## The small finds of the upper layers, a dark shape for each that is still down there.
func _build_shelf(box: VBoxContainer) -> void:
	# On the low page of a phone the words stand beside the heading.
	var phone: bool = PhonePage.active()
	var head: BoxContainer = BoxContainer.new()
	head.vertical = not phone
	head.add_theme_constant_override("separation", 14)
	Parts.label(head, &"SectionLabel", "LEDGER_SHELF").uppercase = true
	box.add_child(head)
	var shelf: GridContainer = GridContainer.new()
	shelf.columns = SHELF_COLUMNS
	shelf.add_theme_constant_override("h_separation", 3)
	shelf.add_theme_constant_override("v_separation", 6)
	box.add_child(shelf)
	for curio: int in CurioTable.COUNT:
		var found: bool = profile.curios.has(curio)
		var toy: TextureRect = TextureRect.new()
		toy.texture = GroundArt.curio(curio)
		toy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		toy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		toy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		toy.custom_minimum_size = TOY_PHONE if phone else TOY
		toy.modulate = Color.WHITE if found else Color(0.0, 0.0, 0.0, 0.45)
		toy.tooltip_text = CurioTable.name_key(curio) if found else ""
		shelf.add_child(toy)
	_shelf_words = Parts.label(head if phone else box, &"DimLabel", "")
	_shelf_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A long sentence may not push the page wider.
	if phone:
		_shelf_words.clip_text = true
		_shelf_words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	else:
		_shelf_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shelf_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_say_the_last()


## About the thing that came up last.
func _say_the_last() -> void:
	if profile.curios.is_empty():
		_shelf_words.text = tr("LEDGER_SHELF_NONE")
		return
	var last: int = profile.curios[profile.curios.size() - 1]
	_shelf_words.text = "%s. %s." % [tr(CurioTable.name_key(last)), tr(CurioTable.text_key(last))]


## A filled seal, or an empty ring with a dot, so the two differ by shape and not by color.
func _seal(filled: bool, tint: Color) -> Control:
	var seal: Panel = Panel.new()
	var side: float = SEAL_PHONE if PhonePage.active() else SEAL
	seal.custom_minimum_size = Vector2(side, side)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.set_corner_radius_all(int(side * 0.5))
	style.set_border_width_all(3)
	style.border_color = tint if filled else Palette.TEXT_DIM
	style.bg_color = tint if filled else Color(0.0, 0.0, 0.0, 0.0)
	seal.add_theme_stylebox_override("panel", style)
	if filled:
		var check: HudIcon = HudIcon.create(HudIcon.Kind.CHECK, 24.0)
		check.position = Vector2.ONE * (side - 24.0) * 0.5
		check.modulate = Palette.BACKGROUND_DEEP
		seal.add_child(check)
	return seal


func _build_feats(body: HBoxContainer) -> void:
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(ROW.x + 36.0, ROW.y * 7.5)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PhonePage.fill(scroll)
	if PhonePage.active():
		_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(Parts.ringed(_list))
	body.add_child(scroll)
	_add_rows(FIRST_ROWS)


func _feat(id: String, done: bool) -> Button:
	var button: Button = Button.new()
	button.name = id
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = ROW
	# Lets a finger drag the list.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	button.add_child(row)
	var icon: HudIcon = HudIcon.create(HudIcon.Kind.CHECK if done else HudIcon.Kind.LOCK, 36.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation", -2)
	row.add_child(texts)
	var title: Label = Parts.label(texts, &"AccentLabel", id)
	title.add_theme_color_override("font_color", Palette.lamp() if done else Palette.TEXT_DIM)
	var text: Label = Parts.label(texts, &"", AchievementTable.text_key(id))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 24)
	text.add_theme_color_override("font_color", Palette.TEXT if done else Palette.TEXT_DIM)
	return button


func _build_footer(column: VBoxContainer) -> void:
	var footer: HBoxContainer = PhonePage.footer(column)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_up", &"ui_cancel"], ["HINT_SCROLL", "HINT_BACK"])
	hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hints)
	var back: Button = Button.new()
	back.name = "Back"
	back.text = "COMMON_BACK"
	back.custom_minimum_size = Vector2(220.0, 72.0)
	PhonePage.touch(back)
	back.pressed.connect(close)
	footer.add_child(back)
