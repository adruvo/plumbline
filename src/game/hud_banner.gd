class_name HudBanner
extends Control
## The nameplate of the HUD: a new layer, a cut cable, a room. A plate of enamel comes down on
## two chains between the instruments and the purse, hangs there for a moment and is pulled up
## again. It never leaves that slot, so nothing of the mine is hidden under it: long words are
## written smaller. Only where the slot is too narrow for words, with the largest text on a small
## screen, it hangs under the instruments, in the half of the picture he is not in.

const SECONDS: float = 2.8
## A rule stays for as long as it takes to read: a start, and more for every letter.
const START: float = 0.8
const LETTER: float = 0.055
const LONGEST: float = 8.0
## Sizes of the title and the line over it, and how small they may get.
const TITLE: Vector2i = Vector2i(58, 34)
const SUB: Vector2i = Vector2i(34, 30)
## A phone is read from farther away.
const PHONE: float = 1.3
## Room kept to the panels at both sides and over the plate.
const GAP: float = 22.0
## A slot narrower than this holds no words.
const NARROW: float = 380.0
## Share of the width it may take under the instruments: he is in the middle or on the other side.
const HALF: float = 0.45
## Where it hangs between them, from the top.
const HIGH: float = 4.0
const DROP: float = 0.34
const CHAIN: Array[Color] = [Color("14161a"), Color("7d8791"), Color("3d434c")]
const RED: Color = Color(2.1, 0.62, 0.5)

## The panels at the left and the right of the slot.
var left: Control
var right: Control
## Where it hangs when it has to hang under them: he is on the other side.
var on_the_left: bool = false

var _plate: PanelContainer
var _title: Label
var _sub: Label
var _tween: Tween
## The slot the words were fitted to: the HUD may be laid out only after they were given.
var _fitted: Vector2 = Vector2.ZERO
## Where it hangs, from the top.
var _top: float = HIGH
## 0 the plate is out of the picture, 1 it hangs in its place.
var _down: float = 0.0:
	set(value):
		_down = value
		_place()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_plate = PanelContainer.new()
	_plate.theme_type_variation = &"HudPanel"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", -8)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(lines)
	_sub = _line(lines, &"AccentLabel")
	_title = _line(lines, &"BannerLabel")
	# The words know their new size a moment after they are written: no plate of the old one.
	_plate.minimum_size_changed.connect(_settle)


func _ready() -> void:
	# The goal under the purse may come or grow while the plate hangs beside it.
	for panel: Control in [left, right]:
		if panel != null:
			panel.resized.connect(_settle)


func announce(title_text: String, sub: String, color: Color) -> void:
	_title.text = title_text
	_title.add_theme_color_override("font_color", color)
	_sub.text = sub
	_sub.visible = not sub.is_empty()
	# A rule is a sentence and is written like one, a few words are written like a sign.
	_sub.uppercase = not Phrase.is_sentence(sub)
	# Bad news is red enamel.
	_plate.self_modulate = RED if color == Palette.negative() else Color.WHITE
	visible = true
	_fit()
	_restart()
	if Juice.reduced_motion:
		_down = 1.0
	else:
		_down = 0.0
		_tween.tween_property(self, "_down", 1.0, DROP).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_OUT
		)
	_tween.tween_interval(time_for(title_text, sub))
	_leave()


## Seconds a plate with these words hangs.
static func time_for(title_text: String, sub: String) -> float:
	var letters: float = Phrase.reading_length(title_text) + Phrase.reading_length(sub)
	return clampf(START + LETTER * letters, SECONDS, LONGEST)


## Up before its time.
func fold() -> void:
	if not visible:
		return
	_restart()
	_leave()


## The part of the screen the plate covers, empty while it is hidden.
func covers() -> Rect2:
	return _plate.get_global_rect() if visible else Rect2()


func title() -> String:
	return _title.text if visible else ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible:
		_place()


func _restart() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()


func _leave() -> void:
	if not Juice.reduced_motion:
		_tween.tween_property(self, "_down", 0.0, 0.2).set_trans(Tween.TRANS_QUAD)
	_tween.tween_callback(hide)


## Free room between the panels, x to y, in units of this control.
func _slot() -> Vector2:
	var free: Vector2 = Vector2(0.0, size.x)
	var from: float = get_global_rect().position.x
	if left != null and left.is_visible_in_tree():
		free.x = maxf(left.get_global_rect().end.x - from + GAP, 0.0)
	if right != null and right.is_visible_in_tree():
		free.y = minf(right.get_global_rect().position.x - from - GAP, size.x)
	_top = HIGH
	if free.y - free.x >= NARROW or size.x < NARROW:
		return free
	for panel: Control in [left, right]:
		if panel != null and panel.is_visible_in_tree():
			_top = maxf(_top, panel.get_global_rect().end.y - get_global_rect().position.y + GAP)
	var half: float = size.x * HALF
	return Vector2(0.0, half) if on_the_left else Vector2(size.x - half, size.x)


static func sizes_of(given: Vector2i) -> Vector2i:
	return Vector2i(Vector2(given) * PHONE) if Mobile.is_phone() else given


## Writes the words as large as the slot allows.
func _fit() -> void:
	var free: Vector2 = _slot()
	_fitted = free
	if free.y - free.x < 200.0:
		return
	var room: float = free.y - free.x - _plate.get_theme_stylebox("panel").get_minimum_size().x
	for label: Label in [_title, _sub]:
		var sizes: Vector2i = sizes_of(TITLE if label == _title else SUB)
		var words: String = Phrase.upper(label.text) if label.uppercase else label.text
		var font: Font = label.get_theme_font("font")
		# Measured once: every size that is tried would have to be drawn letter by letter.
		var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, sizes.x).x
		var tall: int = clampi(floori(float(sizes.x) * room / maxf(wide, 1.0)), sizes.y, sizes.x)
		label.add_theme_font_size_override("font_size", tall)
		wide *= float(tall) / float(sizes.x)
		var folds: bool = wide > room
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if folds else TextServer.AUTOWRAP_OFF
		var line: float = room
		if label == _sub:
			# Lines about as long as each other: no single word under a full one.
			line = minf(wide / ceilf(wide / room) * 1.2, room)
		label.custom_minimum_size.x = line if folds else 0.0
	_plate.reset_size()


## A title that folds knows its second line only after the plate was laid out, and without the drop
## nothing would measure the plate again.
func _process(_delta: float) -> void:
	if visible and not _plate.size.is_equal_approx(_plate.get_combined_minimum_size()):
		_settle()


func _settle() -> void:
	_plate.reset_size()
	if visible:
		_place()


func _place() -> void:
	var free: Vector2 = _slot()
	if not free.is_equal_approx(_fitted):
		_fit()
	var wide: float = _plate.size.x
	# The middle of the screen if it fits there, else as near to it as the slot allows.
	var x: float = clampf(size.x * 0.5 - wide * 0.5, free.x, maxf(free.y - wide, free.x))
	var above: float = -get_global_rect().position.y - _plate.size.y - 12.0
	_plate.position = Vector2(x, lerpf(above, _top, _down)).round()
	queue_redraw()


func _line(parent: Control, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.uppercase = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


## The two chains the plate hangs on, up to the edge of the screen or of the instruments.
func _draw() -> void:
	var top: float = -get_global_rect().position.y
	if _top > HIGH:
		top = _top - GAP + 14.0
	for side: float in [0.16, 0.84]:
		var x: float = roundf(_plate.position.x + _plate.size.x * side)
		var y: float = _plate.position.y - 2.0
		var link: int = 0
		while y > top - 12.0:
			var wide: float = 9.0 if link % 2 == 0 else 3.0
			y -= 10.0
			draw_rect(Rect2(x - wide * 0.5 - 3.0, y - 1.0, wide + 6.0, 13.0), CHAIN[0])
			draw_rect(Rect2(x - wide * 0.5, y, wide, 11.0), CHAIN[1])
			if link % 2 == 0:
				draw_rect(Rect2(x - 1.5, y + 3.0, 3.0, 5.0), CHAIN[0])
			link += 1
