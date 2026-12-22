class_name ThemeBuilder
extends RefCounted
## Builds the UI theme in code. tools/build_theme.gd saves the result to main_theme.tres,
## which the project uses as its default theme. Edit here, rebuild, commit both.

const FONT_PATH: String = "res://assets/fonts/Outfit-Variable.ttf"
## Display face for titles, buttons and numbers: tall, condensed, industrial.
const DISPLAY_FONT_PATH: String = "res://assets/fonts/BigShoulders-Variable.ttf"
const FONT_SIZE: int = 30
const FONT_SIZE_SMALL: int = 26
const FONT_SIZE_BUTTON: int = 38
const FONT_SIZE_HEADER: int = 72
const FONT_SIZE_TITLE: int = 210
const RADIUS: int = 6
## How the lamp changes a material: under the pointer, on the main action, and switched off.
const GLOW: Color = Color(1.32, 1.28, 1.2)
const BRIGHT: Color = Color(1.12, 1.1, 1.08)
const DULL: Color = Color(0.62, 0.62, 0.64)


static func build() -> Theme:
	var theme: Theme = Theme.new()
	var regular: Font = _font(400)
	var medium: Font = _font(550)
	var display: Font = _font(700, DISPLAY_FONT_PATH)
	var display_heavy: Font = _font(900, DISPLAY_FONT_PATH)
	theme.default_font = regular
	theme.default_font_size = FONT_SIZE
	_labels(theme, medium, display, display_heavy)
	_buttons(theme, display)
	_panels(theme)
	_sliders(theme)
	_switches(theme)
	_scrolling(theme)
	return theme


static func _font(weight: int, path: String = FONT_PATH) -> FontVariation:
	var font: FontVariation = FontVariation.new()
	var base: Font = load(path)
	font.base_font = base
	var tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	font.variation_opentype = {tag: weight}
	return font


static func _labels(theme: Theme, medium: Font, display: Font, heavy: Font) -> void:
	theme.set_color("font_color", "Label", Palette.TEXT)
	_label_variation(theme, "TitleLabel", heavy, FONT_SIZE_TITLE, Palette.TEXT)
	_label_variation(theme, "HeaderLabel", heavy, FONT_SIZE_HEADER, Palette.TEXT)
	_label_variation(theme, "SectionLabel", display, 28, Palette.ACCENT)
	_label_variation(theme, "DimLabel", theme.default_font, FONT_SIZE_SMALL, Palette.TEXT_DIM)
	_label_variation(theme, "AccentLabel", display, 36, Palette.ACCENT)
	_label_variation(theme, "KeycapLabel", medium, 24, Palette.TEXT)
	_label_variation(theme, "ScoreLabel", heavy, 84, Palette.TEXT)
	_label_variation(theme, "NumberLabel", display, 40, Palette.TEXT)
	_label_variation(theme, "GoldLabel", display, 44, Palette.gold())
	_label_variation(theme, "BannerLabel", heavy, 96, Palette.TEXT)
	_label_variation(theme, "TipLabel", medium, 30, Palette.TEXT)
	_label_variation(theme, "DepthLabel", heavy, 66, Color(0.0, 0.0, 0.0, 0.0))
	_label_variation(theme, "DialNumber", display, 32, Palette.TEXT)
	_label_variation(theme, "DialWord", display, 24, Color("e9c98a"))
	theme.set_color("font_outline_color", "DialWord", Color(0.03, 0.02, 0.02, 0.92))
	theme.set_constant("outline_size", "DialWord", 9)
	for outlined: String in ["ScoreLabel", "NumberLabel", "GoldLabel", "BannerLabel", "TipLabel"]:
		theme.set_color("font_outline_color", outlined, Color(0.0, 0.0, 0.0, 0.85))
		theme.set_constant("outline_size", outlined, 10)


static func _label_variation(
	theme: Theme, type: String, font: Font, size: int, color: Color
) -> void:
	theme.set_type_variation(type, "Label")
	theme.set_font("font", type, font)
	theme.set_font_size("font_size", type, size)
	theme.set_color("font_color", type, color)


static func _buttons(theme: Theme, font: Font) -> void:
	theme.set_font("font", "Button", font)
	theme.set_font_size("font_size", "Button", FONT_SIZE_BUTTON)
	theme.set_color("font_color", "Button", Palette.TEXT)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_focus_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Palette.ACCENT_TEXT)
	theme.set_color("font_hover_pressed_color", "Button", Palette.ACCENT_TEXT)
	theme.set_color("font_disabled_color", "Button", Palette.TEXT_DIM.darkened(0.3))
	var plank: MaterialBox.Kind = MaterialBox.Kind.PLANK
	var enamel: MaterialBox.Kind = MaterialBox.Kind.ENAMEL
	theme.set_stylebox("normal", "Button", MaterialBox.create(plank, 36.0, 16.0))
	theme.set_stylebox("hover", "Button", MaterialBox.create(plank, 36.0, 16.0, GLOW))
	theme.set_stylebox("pressed", "Button", MaterialBox.create(enamel, 36.0, 16.0))
	theme.set_stylebox("disabled", "Button", MaterialBox.create(plank, 36.0, 16.0, DULL))
	theme.set_stylebox("focus", "Button", _focus_ring(Palette.ACCENT))

	theme.set_type_variation("PrimaryButton", "Button")
	theme.set_color("font_color", "PrimaryButton", Palette.ACCENT_TEXT)
	theme.set_color("font_hover_color", "PrimaryButton", Palette.ACCENT_TEXT)
	theme.set_color("font_focus_color", "PrimaryButton", Palette.ACCENT_TEXT)
	theme.set_color("font_pressed_color", "PrimaryButton", Palette.ACCENT_TEXT)
	theme.set_stylebox("normal", "PrimaryButton", MaterialBox.create(enamel, 36.0, 16.0))
	theme.set_stylebox("hover", "PrimaryButton", MaterialBox.create(enamel, 36.0, 16.0, BRIGHT))
	theme.set_stylebox("pressed", "PrimaryButton", MaterialBox.create(enamel, 36.0, 16.0, DULL))
	theme.set_stylebox("disabled", "PrimaryButton", MaterialBox.create(plank, 36.0, 16.0, DULL))
	theme.set_stylebox("focus", "PrimaryButton", _focus_ring(Color.WHITE))

	theme.set_type_variation("SmallButton", "Button")
	theme.set_font_size("font_size", "SmallButton", FONT_SIZE_SMALL)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var small: MaterialBox = theme.get_stylebox(state, "Button").duplicate()
		small.content_margin_left = 20.0
		small.content_margin_right = 20.0
		small.content_margin_top = 8.0
		small.content_margin_bottom = 8.0
		theme.set_stylebox(state, "SmallButton", small)
	var small_focus: StyleBoxFlat = _focus_ring(Palette.ACCENT)
	small_focus.set_corner_radius_all(10)
	theme.set_stylebox("focus", "SmallButton", small_focus)


static func _panels(theme: Theme) -> void:
	theme.set_stylebox(
		"panel", "PanelContainer", MaterialBox.create(MaterialBox.Kind.PLATE, 46.0, 42.0)
	)
	theme.set_type_variation("NotePanel", "PanelContainer")
	theme.set_stylebox("panel", "NotePanel", MaterialBox.create(MaterialBox.Kind.NOTE, 20.0, 16.0))

	var row: StyleBoxFlat = _box(Color(Palette.BACKGROUND_DEEP, 0.62), Color(0.0, 0.0, 0.0, 0.5), 0)
	row.border_width_top = 3
	row.set_corner_radius_all(6)
	row.content_margin_left = 28.0
	row.content_margin_right = 20.0
	row.content_margin_top = 10.0
	row.content_margin_bottom = 10.0
	theme.set_type_variation("RowPanel", "PanelContainer")
	theme.set_stylebox("panel", "RowPanel", row)

	var keycap: StyleBoxFlat = _box(Palette.SURFACE_RAISED, Palette.OUTLINE_BRIGHT, 2)
	keycap.set_corner_radius_all(6)
	keycap.border_width_bottom = 5
	keycap.content_margin_left = 14.0
	keycap.content_margin_right = 14.0
	keycap.content_margin_top = 3.0
	keycap.content_margin_bottom = 4.0
	theme.set_type_variation("KeycapPanel", "PanelContainer")
	theme.set_stylebox("panel", "KeycapPanel", keycap)

	theme.set_type_variation("ToastPanel", "PanelContainer")
	theme.set_stylebox(
		"panel", "ToastPanel", MaterialBox.create(MaterialBox.Kind.BRASS, 34.0, 16.0)
	)

	var badge: StyleBoxFlat = _box(Color(Palette.ACCENT, 0.16), Palette.ACCENT, 2)
	badge.set_corner_radius_all(4)
	badge.content_margin_left = 16.0
	badge.content_margin_right = 16.0
	badge.content_margin_top = 2.0
	badge.content_margin_bottom = 2.0
	theme.set_type_variation("BadgePanel", "PanelContainer")
	theme.set_stylebox("panel", "BadgePanel", badge)

	var brass: MaterialBox.Kind = MaterialBox.Kind.BRASS
	theme.set_type_variation("HudPanel", "PanelContainer")
	theme.set_stylebox("panel", "HudPanel", MaterialBox.create(brass, 22.0, 12.0))
	theme.set_type_variation("DialPlate", "Panel")
	theme.set_stylebox("panel", "DialPlate", MaterialBox.create(brass, 6.0, 0.0))

	theme.set_type_variation("CardButton", "Button")
	theme.set_type_variation("PaperButton", "Button")
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var lit: bool = state == "pressed"
		var tone: Color = GLOW if state == "hover" else Color.WHITE
		var board: MaterialBox.Kind = MaterialBox.Kind.BOARD_LIT if lit else MaterialBox.Kind.BOARD
		var paper: MaterialBox.Kind = MaterialBox.Kind.PAPER_LIT if lit else MaterialBox.Kind.PAPER
		theme.set_stylebox(state, "CardButton", MaterialBox.create(board, 20.0, 12.0, tone))
		tone = Color(1.06, 1.05, 1.02) if state == "hover" else Color.WHITE
		theme.set_stylebox(state, "PaperButton", MaterialBox.create(paper, 20.0, 12.0, tone))
	theme.set_stylebox("focus", "PaperButton", _focus_ring(Palette.ACCENT))
	theme.set_stylebox("focus", "CardButton", _focus_ring(Palette.ACCENT))

	var line: StyleBoxLine = StyleBoxLine.new()
	line.color = Palette.OUTLINE
	line.thickness = 2
	theme.set_stylebox("separator", "HSeparator", line)
	theme.set_constant("separation", "HSeparator", 24)
	theme.set_constant("separation", "VBoxContainer", 14)
	theme.set_constant("separation", "HBoxContainer", 16)


static func _sliders(theme: Theme) -> void:
	var track: StyleBoxFlat = _bar(Palette.OUTLINE, 10)
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", _bar(Palette.TEXT_DIM, 10))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _bar(Palette.ACCENT, 10))
	theme.set_icon("grabber", "HSlider", ThemeIcons.knob(34, Palette.TEXT, Palette.SURFACE))
	var hot: Texture2D = ThemeIcons.knob(40, Palette.ACCENT, Color.WHITE)
	theme.set_icon("grabber_highlight", "HSlider", hot)
	theme.set_icon(
		"grabber_disabled", "HSlider", ThemeIcons.knob(34, Palette.OUTLINE, Palette.SURFACE)
	)


static func _switches(theme: Theme) -> void:
	var on: Texture2D = ThemeIcons.switch(true, Palette.ACCENT, Palette.ACCENT_TEXT)
	var off: Texture2D = ThemeIcons.switch(false, Palette.OUTLINE, Palette.TEXT_DIM)
	for name: String in ["checked", "checked_mirrored", "checked_disabled"]:
		theme.set_icon(name, "CheckButton", on)
	for name: String in ["unchecked", "unchecked_mirrored", "unchecked_disabled"]:
		theme.set_icon(name, "CheckButton", off)
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	empty.set_content_margin_all(6.0)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, "CheckButton", empty)
	var ring: StyleBoxFlat = _focus_ring(Palette.ACCENT)
	ring.set_corner_radius_all(24)
	ring.set_expand_margin_all(2.0)
	theme.set_stylebox("focus", "CheckButton", ring)
	theme.set_color("font_pressed_color", "CheckButton", Palette.TEXT)
	theme.set_color("font_hover_pressed_color", "CheckButton", Palette.TEXT)


static func _scrolling(theme: Theme) -> void:
	var back: StyleBoxFlat = _bar(Color(Palette.OUTLINE, 0.35), 8)
	back.content_margin_left = 4.0
	back.content_margin_right = 4.0
	theme.set_stylebox("scroll", "VScrollBar", back)
	theme.set_stylebox("grabber", "VScrollBar", _bar(Palette.OUTLINE_BRIGHT, 8))
	theme.set_stylebox("grabber_highlight", "VScrollBar", _bar(Palette.TEXT_DIM, 8))
	theme.set_stylebox("grabber_pressed", "VScrollBar", _bar(Palette.ACCENT, 8))


static func _box(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(border_width)
	box.border_width_bottom = border_width * 3
	box.set_corner_radius_all(RADIUS)
	box.content_margin_left = 36.0
	box.content_margin_right = 36.0
	box.content_margin_top = 16.0
	box.content_margin_bottom = 16.0
	box.anti_aliasing_size = 1.5
	return box


static func _focus_ring(color: Color) -> StyleBoxFlat:
	var ring: StyleBoxFlat = StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = color
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(RADIUS + 5)
	ring.set_expand_margin_all(7.0)
	ring.anti_aliasing_size = 1.5
	return ring


static func _bar(color: Color, height: int) -> StyleBoxFlat:
	var bar: StyleBoxFlat = StyleBoxFlat.new()
	bar.bg_color = color
	bar.set_corner_radius_all(height / 2)
	bar.content_margin_top = float(height) * 0.5
	bar.content_margin_bottom = float(height) * 0.5
	return bar
