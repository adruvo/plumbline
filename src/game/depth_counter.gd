class_name DepthCounter
extends Label
## The depth on three drums of a mechanical counter in a brass frame. They roll as the miner
## goes down. It is a label with the plain text of the depth, drawn in its own way.

const DRUMS: int = 3
const DRUM: Vector2 = Vector2(45.0, 72.0)
const RIM: float = 9.0
const GAP: float = 3.0
const FIGURE: int = 66
const CREAM: Color = Color("efe4c8")
const INK: Color = Color("17110f")
const UNIT_WIDTH: float = 40.0

## Metres.
var depth: int = 0:
	set(new_depth):
		if new_depth != depth:
			depth = new_depth
			text = Phrase.metres(depth)

var _shown: float = 0.0
var _windows: Array[DrumWindow] = []
var _box: MaterialBox = MaterialBox.create(MaterialBox.Kind.BRASS, 0.0, 0.0)


func _init() -> void:
	text = "0 m"
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"DepthLabel"
	clip_text = true
	var wide: float = DRUM.x * DRUMS + GAP * (DRUMS - 1) + UNIT_WIDTH
	custom_minimum_size = Vector2(wide + RIM * 2.0, DRUM.y + RIM * 2.0)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for drum: int in DRUMS:
		var window: DrumWindow = DrumWindow.new()
		window.clip_contents = true
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		window.position = Vector2(RIM + float(drum) * (DRUM.x + GAP), RIM)
		window.size = DRUM
		add_child(window)
		_windows.append(window)


## Where the drums stand now, in metres.
func shown() -> float:
	return _shown


func _process(delta: float) -> void:
	var before: float = _shown
	if Juice.reduced_motion or absf(float(depth) - _shown) > 30.0:
		_shown = float(depth)
	else:
		var speed: float = maxf(absf(float(depth) - _shown) * 9.0, 2.5)
		_shown = move_toward(_shown, float(depth), speed * delta)
	if is_equal_approx(before, _shown) and before > 0.0:
		return
	for drum: int in DRUMS:
		_windows[drum].roll(place_of(_shown, DRUMS - 1 - drum), depth, DRUMS - 1 - drum)


## Where a drum stands: the ones roll all the time, the tens only while the ones pass from
## nine to nought.
static func place_of(metres: float, power: int) -> float:
	var step: float = pow(10.0, power)
	var whole: float = floorf(metres / step)
	var rest: float = metres / step - whole
	var from: float = 1.0 - 1.0 / step
	return fposmod(whole, 10.0) + (rest if power == 0 else maxf(rest - from, 0.0) * step)


func _draw() -> void:
	draw_style_box(_box, Rect2(Vector2.ZERO, size))
	var font: Font = get_theme_font(&"font")
	var at: Vector2 = Vector2(size.x - RIM - UNIT_WIDTH, DRUM.y + RIM - 12.0)
	draw_string(font, at, tr("UNIT_METRE_SIGN"), HORIZONTAL_ALIGNMENT_CENTER, UNIT_WIDTH, 46, CREAM)


## One drum behind its window.
class DrumWindow:
	extends Control
	var _place: float = 0.0
	var _quiet: bool = true

	## quiet: a nought in front of the number, shown but not read.
	func roll(place: float, depth: int, power: int) -> void:
		_place = place
		_quiet = power > 0 and depth < int(pow(10.0, power))
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("cbbf9f") if _quiet else CREAM)
		var font: Font = get_theme_font(&"font", &"DepthLabel")
		var low: int = int(_place)
		var part: float = _place - float(low)
		var tone: Color = Color(INK, 0.3) if _quiet else INK
		for step: int in 2:
			var y: float = size.y - 11.0 + (float(step) - part) * size.y
			var figure: String = str((low + step) % 10)
			draw_string(
				font, Vector2(0.0, y), figure, HORIZONTAL_ALIGNMENT_CENTER, size.x, FIGURE, tone
			)
		# The drum turns away from the light above and below.
		for row: int in 6:
			var dark: Color = Color(0.05, 0.03, 0.03, 0.5 - 0.08 * float(row))
			draw_rect(Rect2(0.0, float(row) * 3.0, size.x, 3.0), dark)
			draw_rect(Rect2(0.0, size.y - 3.0 - float(row) * 3.0, size.x, 3.0), dark)
