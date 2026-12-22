class_name GaugeBar
extends Control
## Chunky segmented bar for air, cable and cargo. Pulses when alarm is on.

var value: float = 1.0:
	set(new_value):
		var clamped: float = clampf(new_value, 0.0, 1.0)
		if not is_equal_approx(clamped, value):
			value = clamped
			queue_redraw()
var color: Color = Palette.ACCENT:
	set(new_color):
		if new_color != color:
			color = new_color
			queue_redraw()
var segments: int = 12
## Draws a mark at this share of the bar, below zero for none.
var mark: float = -1.0:
	set(new_mark):
		if not is_equal_approx(new_mark, mark):
			mark = new_mark
			queue_redraw()
var alarm: bool = false

var _clock: float = 0.0


static func create(bar_color: Color, bar_segments: int, width: float = 250.0) -> GaugeBar:
	var bar: GaugeBar = GaugeBar.new()
	bar.color = bar_color
	bar.segments = bar_segments
	bar.custom_minimum_size = Vector2(width, 22.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


func _process(delta: float) -> void:
	if alarm:
		_clock += delta
		queue_redraw()


func _draw() -> void:
	# A slot in a brass frame.
	draw_rect(Rect2(Vector2(-3.0, -3.0), size + Vector2(6.0, 6.0)), MaterialBox.BRASS[1])
	draw_rect(Rect2(Vector2(-3.0, -3.0), Vector2(size.x + 6.0, 1.5)), MaterialBox.BRASS[2])
	draw_rect(Rect2(Vector2.ZERO, size), Color("0b0b0c"))
	var gap: float = 3.0
	var count: int = maxi(segments, 1)
	var width: float = (size.x - gap * float(count + 1)) / float(count)
	var lit: float = value * float(count)
	var pulse: float = 0.65 + 0.35 * sin(_clock * 10.0) if alarm else 1.0
	for index: int in count:
		var rect: Rect2 = Rect2(gap + float(index) * (width + gap), gap, width, size.y - gap * 2.0)
		var share: float = clampf(lit - float(index), 0.0, 1.0)
		draw_rect(rect, Color(color, 0.14))
		if share > 0.0:
			var fill: Rect2 = Rect2(rect.position, Vector2(rect.size.x * share, rect.size.y))
			draw_rect(fill, Color(color, pulse))
			var shine: Rect2 = Rect2(fill.position, Vector2(fill.size.x, 3.0))
			draw_rect(shine, Color(1.0, 1.0, 1.0, 0.28 * pulse))
	if mark > 0.0:
		var x: float = roundf(clampf(mark, 0.0, 1.0) * (size.x - 4.0))
		draw_rect(Rect2(x - 1.0, -3.0, 6.0, size.y + 6.0), Color(0.0, 0.0, 0.0, 0.7))
		draw_rect(Rect2(x, -3.0, 4.0, size.y + 6.0), Color.WHITE)
