class_name LicencesScreen
extends Control
## The full licence texts, opened from the credits. Long, so a few chapters are laid out per
## frame, and up and down scroll it like the credits.

const WIDTH: float = 1100.0
const PER_FRAME: int = 1
const SPEED: float = 900.0

var _scroll: ScrollContainer
var _list: VBoxContainer
var _chapters: Array[PackedStringArray] = []
var _next: int = 0


func _ready() -> void:
	name = "LicencesScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.table(self)
	var center: Container = PhonePage.frame(self, true)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	Parts.label(column, &"HeaderLabel", "LICENCES_TITLE").uppercase = true
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(WIDTH + 24.0, 640.0)
	PhonePage.fill(_scroll)
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(WIDTH, 0.0)
	_list.add_theme_constant_override("separation", 12)
	_scroll.add_child(_list)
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
	UiOverlay.focus(back)
	_chapters = LicenceTexts.chapters()


func _process(delta: float) -> void:
	for turn: int in PER_FRAME:
		if _next < _chapters.size():
			_add(_chapters[_next])
			_next += 1
	var by_hand: float = Input.get_axis(&"ui_up", &"ui_down")
	if absf(by_hand) > 0.2:
		_scroll.scroll_vertical += int(by_hand * SPEED * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.play_ui(&"ui_back")
	UiOverlay.close(self)


## The texts are in English in every language: they are the licences themselves.
func _add(chapter: PackedStringArray) -> void:
	var head: Label = Parts.label(_list, &"SectionLabel", "")
	head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	head.text = chapter[0]
	var text: Label = Parts.label(_list, &"DimLabel", "")
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(WIDTH, 0.0)
	text.text = chapter[1]
