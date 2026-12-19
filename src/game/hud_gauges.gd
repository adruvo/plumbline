class_name HudGauges
extends RefCounted
## The rows of the gauge panel and the help under it, built for GameHud.


## A small word over the bar, then an icon, the bar and a number with its unit. The word
## sits above the bar so the panel stays as narrow as before, see GameHud.blockers().
## Gives [bar, number, word, the whole row].
static func row(
	parent: Control, icon: HudIcon.Kind, color: Color, segments: int, word: String
) -> Array:
	var block: VBoxContainer = _box(parent, true, -7)
	# In line with the bar, not the icon.
	var indent: MarginContainer = MarginContainer.new()
	indent.add_theme_constant_override("margin_left", 45)
	indent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(indent)
	var caption: Label = _label(indent, &"SectionLabel", word)
	caption.uppercase = true
	caption.add_theme_font_size_override("font_size", 24)
	caption.add_theme_color_override("font_color", Color(color, 0.8))
	var line: BoxContainer = _box(block, false, 10)
	line.add_child(HudIcon.create(icon, 35.0))
	var bar: GaugeBar = GaugeBar.create(color, segments, 130.0)
	line.add_child(bar)
	var number: Label = _label(line, &"NumberLabel", "")
	number.add_theme_font_size_override("font_size", 32)
	number.custom_minimum_size = Vector2(92.0, 0.0)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return [bar, number, caption, block]


## The first look at the gauges: one line for each of the three that are always there.
static func help_panel(parent: Control) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "GaugeHelp"
	panel.theme_type_variation = &"HudPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.visible = false
	parent.add_child(panel)
	var lines: BoxContainer = _box(panel, true, 2)
	var rows: Dictionary[HudIcon.Kind, String] = {
		HudIcon.Kind.AIR: "HELP_GAUGE_AIR",
		HudIcon.Kind.CABLE: "HELP_GAUGE_CABLE",
		HudIcon.Kind.BAG: "HELP_GAUGE_BAG",
	}
	for kind: HudIcon.Kind in rows:
		var line: BoxContainer = _box(lines, false, 10)
		line.add_child(HudIcon.create(kind, 28.0))
		var text: Label = _label(line, &"DimLabel", rows[kind])
		text.add_theme_color_override("font_color", Palette.TEXT)
	return panel


static func _box(parent: Control, vertical: bool, separation: int) -> BoxContainer:
	var box: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


static func _label(parent: Control, variation: StringName, text: String) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if text.is_empty():
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	parent.add_child(label)
	return label
