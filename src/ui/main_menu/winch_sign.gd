class_name WinchSign
extends Button
## The Great Winch in the sky of the main menu: the wheel of the yard on a chain, with the hearts
## that hang in it. It is always there; before the first heart it hangs with seven empty hooks.
## Pressing it opens its page.

const UNIT: float = 5.0
const UNIT_PHONE: float = 4.0
const SIDE: float = 66.0
const LINK: float = 18.0

var gifts: PackedInt32Array = PackedInt32Array()

var _count: Label


static func create(profile: Profile) -> WinchSign:
	var sign_board: WinchSign = WinchSign.new()
	sign_board.name = "GreatWinch"
	sign_board.gifts = GreatWinch.hooks(profile)
	var side: float = SIDE * sign_board._unit()
	sign_board.custom_minimum_size = Vector2(side, side + 4.0)
	sign_board.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	return sign_board


func _ready() -> void:
	tooltip_text = "WINCH_TITLE"
	for style: StringName in [&"normal", &"hover", &"pressed", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_count = Parts.label(self, &"DialWord", "")
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_count.text = "%d / %d" % [mini(gifts.size(), HeartTable.COUNT), HeartTable.COUNT]
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.add_theme_font_size_override("font_size", 34)
	_count.add_theme_color_override("font_color", Palette.lamp())
	_count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_count.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for change: Signal in [focus_entered, focus_exited, mouse_entered, mouse_exited]:
		change.connect(queue_redraw)


func _unit() -> float:
	return UNIT_PHONE if PhonePage.active() else UNIT


func _draw() -> void:
	var side: float = SIDE * _unit()
	var middle: Vector2 = Vector2(size.x * 0.5, side * 0.5)
	var y: float = middle.y - 6.0
	var flat: bool = false
	while y > -global_position.y - LINK:
		if flat:
			draw_rect(Rect2(middle.x - 2.0, y - LINK, 4.0, LINK), Color("7d8791"))
		else:
			var link: Rect2 = Rect2(middle.x - 7.0, y - LINK - 3.0, 14.0, LINK + 6.0)
			draw_rect(link, Color("14161a"), false, 8.0)
			draw_rect(link, Color("5b6570"), false, 4.0)
		flat = not flat
		y -= LINK
	if has_focus() or is_hovered():
		draw_circle(middle, side * 0.5, Color(Palette.lamp(), 0.16))
		draw_arc(middle, side * 0.5, 0.0, TAU, 72, Color.WHITE, 5.0, true)
	GreatWinchArt.draw(self, middle, _unit(), gifts)
