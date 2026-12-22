class_name HudBanner
extends VBoxContainer
## Big words across the top of the HUD for a moment: a new layer, a cut cable, a room.

const SECONDS: float = 2.8
## How far the dark band reaches past the words.
const BAND_SIDE: float = 260.0
const BAND_TOP: float = 14.0
const BAND_BOTTOM: float = 6.0

var _title: Label
var _sub: Label
var _tween: Tween
## How far the brass lines over and under the words have run out, 0 to 1.
var _drawn: float = 1.0:
	set(value):
		_drawn = value
		queue_redraw()


func _init() -> void:
	add_theme_constant_override("separation", -10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_sub = _line(&"AccentLabel")
	_title = _line(&"BannerLabel")


func announce(title_text: String, sub: String, color: Color) -> void:
	_title.text = title_text
	_title.add_theme_color_override("font_color", color)
	_sub.text = sub
	visible = true
	modulate.a = 0.0
	scale = Vector2.ONE
	pivot_offset = size * 0.5
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_drawn = 1.0 if Juice.reduced_motion else 0.0
	_tween.tween_property(self, "modulate:a", 1.0, 0.15)
	(
		_tween
		. parallel()
		. tween_property(self, "_drawn", 1.0, 0.7)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)
	_tween.tween_interval(SECONDS)
	# It folds shut instead of fading: a see-through ghost of the words would look as if it
	# lay behind the cable and the rock.
	_tween.tween_property(self, "scale:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD)
	_tween.tween_callback(hide)


## Shut before its time.
func fold() -> void:
	if not visible:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale:y", 0.0, 0.18).set_trans(Tween.TRANS_QUAD)
	_tween.tween_callback(hide)


## The part of the screen the banner and its band cover, empty while it is hidden.
func covers() -> Rect2:
	if not visible:
		return Rect2()
	return get_global_rect().grow_individual(BAND_SIDE, BAND_TOP, BAND_SIDE, BAND_BOTTOM)


## The words on the screen right now.
func title() -> String:
	return _title.text if visible else ""


func _line(variation: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.uppercase = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A dark rim keeps the words whole where a cable or a bright seam runs behind them.
	label.add_theme_constant_override("outline_size", 10)
	label.add_theme_color_override("font_outline_color", Color(Palette.BACKGROUND_DEEP, 0.9))
	add_child(label)
	return label


## A soft dark band behind the big words, so they read on any rock.
func _draw() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, size).grow_individual(
		BAND_SIDE, BAND_TOP, BAND_SIDE, BAND_BOTTOM
	)
	var clear: Color = Color(Palette.BACKGROUND_DEEP, 0.0)
	var dark: Color = Color(Palette.BACKGROUND_DEEP, 0.86)
	var left: float = area.position.x + 300.0
	var right: float = area.end.x - 300.0
	for part: Vector4 in [
		Vector4(area.position.x, left, 0.0, 1.0),
		Vector4(left, right, 1.0, 1.0),
		Vector4(right, area.end.x, 1.0, 0.0)
	]:
		var from: Color = clear.lerp(dark, part.z)
		var to: Color = clear.lerp(dark, part.w)
		draw_polygon(
			[
				Vector2(part.x, area.position.y),
				Vector2(part.y, area.position.y),
				Vector2(part.y, area.end.y),
				Vector2(part.x, area.end.y)
			],
			[from, to, to, from]
		)
	# Two brass lines run out from the middle, with a rivet at each end.
	var half: float = (size.x * 0.5 + 90.0) * _drawn
	var middle: float = size.x * 0.5
	for y: float in [area.position.y, area.end.y - 3.0]:
		draw_rect(Rect2(middle - half, y, half * 2.0, 3.0), MaterialBox.BRASS[1])
		draw_rect(Rect2(middle - half, y, half * 2.0, 1.0), MaterialBox.BRASS[2])
		for side: float in [-1.0, 1.0]:
			draw_rect(Rect2(middle + half * side - 6.0, y - 4.0, 12.0, 11.0), MaterialBox.BRASS[0])
			draw_rect(Rect2(middle + half * side - 4.0, y - 2.0, 8.0, 7.0), MaterialBox.BRASS[2])
