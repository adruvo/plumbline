class_name HudBanner
extends VBoxContainer
## Big words across the top of the HUD for a moment: a new layer, a cut cable, a room.

const SECONDS: float = 2.8

var _title: Label
var _sub: Label
var _tween: Tween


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
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	_tween.tween_interval(SECONDS)
	# A short fade: a half-seen ghost of the words over the rock reads as a mistake.
	_tween.tween_property(self, "modulate:a", 0.0, 0.3)
	_tween.tween_callback(hide)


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
	var area: Rect2 = Rect2(Vector2.ZERO, size).grow_individual(260.0, 14.0, 260.0, 6.0)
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
