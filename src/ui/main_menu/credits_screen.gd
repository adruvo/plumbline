class_name CreditsScreen
extends Control
## Who made the game and what it is made with, with the licenses that ask to be named.
## Opened from the main menu. Rolls slowly by itself; up and down scroll it by hand.

const WIDTH: float = 1000.0
const ROLL_SPEED: float = 38.0
## Seconds without a hand on it until it rolls again.
const ROLL_AGAIN: float = 4.0
## Title and lines of every block, all translation keys or names that stay as they are.
const BLOCKS: Array[PackedStringArray] = [
	["CREDITS_MADE", "CREDITS_MADE_TEXT"],
	["CREDITS_CODE", "CREDITS_CODE_TEXT"],
	["CREDITS_ENGINE", "CREDITS_ENGINE_TEXT"],
	["CREDITS_FONTS", "CREDITS_FONTS_TEXT"],
	["CREDITS_TOOLS", "CREDITS_TOOLS_TEXT"],
	["CREDITS_THANKS", "CREDITS_THANKS_TEXT"],
]

var _scroll: ScrollContainer
var _back: Button
var _idle: float = ROLL_AGAIN - 1.5
var _rolled: float = 0.0


func _ready() -> void:
	name = "CreditsScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.dim(self, 0.97)
	var center: CenterContainer = CenterContainer.new()
	SafeArea.keep(center)
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	Parts.label(column, &"HeaderLabel", "CREDITS_TITLE").uppercase = true
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(WIDTH + 24.0, 600.0)
	column.add_child(_scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.custom_minimum_size = Vector2(WIDTH, 0.0)
	list.add_theme_constant_override("separation", 34)
	_scroll.add_child(list)
	var title: Label = Parts.label(list, &"TitleLabel", "GAME_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for block: PackedStringArray in BLOCKS:
		var box: VBoxContainer = VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		list.add_child(box)
		var head: Label = Parts.label(box, &"SectionLabel", block[0])
		head.uppercase = true
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var text: Label = Parts.label(box, &"", block[1])
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.custom_minimum_size = Vector2(WIDTH, 0.0)
	var version: Label = Parts.label(list, &"DimLabel", "")
	version.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	version.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", ""))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var footer: HBoxContainer = HBoxContainer.new()
	column.add_child(footer)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_up", &"ui_cancel"], ["HINT_SCROLL", "HINT_BACK"])
	hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hints)
	_back = Button.new()
	_back.name = "Back"
	_back.text = "COMMON_BACK"
	_back.custom_minimum_size = Vector2(220.0, 72.0)
	_back.pressed.connect(close)
	footer.add_child(_back)
	UiOverlay.focus(_back)
	Juice.fade_in(self, 0.16)


func _process(delta: float) -> void:
	if absf(float(_scroll.scroll_vertical) - _rolled) > 2.0:
		# A wheel or a finger moved it.
		_idle = 0.0
		_rolled = float(_scroll.scroll_vertical)
	var by_hand: float = Input.get_axis(&"ui_up", &"ui_down")
	if absf(by_hand) > 0.2:
		_idle = 0.0
		_rolled += by_hand * ROLL_SPEED * 8.0 * delta
	else:
		_idle += delta
		if _idle >= ROLL_AGAIN and not Juice.reduced_motion:
			_rolled += ROLL_SPEED * delta
	var most: float = maxf(_scroll.get_v_scroll_bar().max_value - _scroll.size.y, 0.0)
	_rolled = clampf(_rolled, 0.0, most)
	_scroll.scroll_vertical = int(_rolled)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.play_ui(&"ui_back")
	UiOverlay.close(self)
