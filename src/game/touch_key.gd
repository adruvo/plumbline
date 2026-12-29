class_name TouchKey
extends Control
## One round control under a thumb: the steering wheel on the left, or a button that holds
## an input action. It only knows how it looks and where it can be touched; TouchControls
## follows the fingers.

enum Look { PAD, DRUM, LID }

const LABEL_SIZE: int = 26
const SMALL_LABEL: int = 19
## The plate of a word may be so much wider than its button.
const PLATE_WIDE: float = 1.2
## Fingers are wider than they look: this much around a button still counts.
const REACH: float = 1.16
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var look: Look = Look.LID
var action: StringName = &""
var icon: HudIcon.Kind = HudIcon.Kind.PITON
## Translation key of the word on it, empty for none.
var caption: String = ""
## Number in its corner, below zero for none.
var count: int = -1
var cable: int = 0
var held: bool = false
## Where the wheel points.
var direction: Vector2i = Vector2i.ZERO

var _turn: float = 0.0
var _knob: Vector2 = Vector2.ZERO


static func create(kind: Look, side: float, wanted: StringName = &"") -> TouchKey:
	var key: TouchKey = TouchKey.new()
	key.look = kind
	key.action = wanted
	key.size = Vector2(side, side)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return key


func _process(delta: float) -> void:
	if not visible:
		return
	if look == Look.DRUM and held:
		_turn -= delta * 7.0
	if look == Look.PAD:
		var goal: Vector2 = Vector2(direction) * size.x * 0.17
		_knob = _knob.lerp(goal, minf(delta * 22.0, 1.0))
	queue_redraw()


## Center in canvas units.
func center() -> Vector2:
	return get_global_rect().get_center()


func is_touched_by(at: Vector2) -> bool:
	return is_visible_in_tree() and at.distance_to(center()) <= size.x * 0.5 * REACH


func _draw() -> void:
	var side: int = int(size.x / TouchArt.ART)
	var tint: Color = Color(1.18, 1.14, 1.06) if held else Color(1.0, 1.0, 1.0, 0.92)
	var box: Rect2 = Rect2(Vector2.ZERO, size)
	if held and look != Look.PAD:
		box = box.grow(-TouchArt.ART)
	match look:
		Look.PAD:
			draw_texture_rect(TouchArt.pad(side), box, false, Color(1.0, 1.0, 1.0, 0.92))
			_draw_ways()
			_draw_knob()
		Look.DRUM:
			draw_texture_rect(TouchArt.drum(side), box, false, tint)
			_draw_cable(tint)
			_draw_caption()
		Look.LID:
			draw_texture_rect(TouchArt.lid(side), box, false, tint)
			_draw_icon()
			_draw_caption()
			_draw_count()


## Four arrow heads in steps of one painted pixel. The one that is pushed is lit.
func _draw_ways() -> void:
	var step: float = TouchArt.ART
	var bars: Array[Rect2] = []
	var colors: Array[Color] = []
	for way: Vector2i in DIRECTIONS:
		var lit: bool = held and way == direction
		var color: Color = Palette.lamp() if lit else Color("cdb892")
		var tip: Vector2 = size * 0.5 + Vector2(way) * size.x * 0.405
		var side: Vector2 = Vector2(way.y, way.x)
		for row: int in 8:
			var middle: Vector2 = tip - Vector2(way) * float(row) * step
			var half: Vector2 = side * (float(row) + 0.5) * step
			var from: Vector2 = middle - half
			var to: Vector2 = middle + half + Vector2(way.abs()) * step
			var bar: Rect2 = Rect2(from, Vector2.ZERO).expand(to).abs()
			bars.append(bar)
			colors.append(color)
			draw_rect(Rect2(bar.position + Vector2(0.0, step), bar.size), Color(0, 0, 0, 0.35))
	for at: int in bars.size():
		draw_rect(bars[at], colors[at])


func _draw_knob() -> void:
	var across: float = snappedf(size.x * 0.34, TouchArt.ART)
	var at: Vector2 = (size - Vector2(across, across)) * 0.5 + _knob
	at = at.snapped(Vector2.ONE)
	var shadow: Vector2 = Vector2(0.0, TouchArt.ART * 2.0)
	var texture: Texture2D = TouchArt.knob(int(across / TouchArt.ART))
	var box: Vector2 = Vector2(across, across)
	draw_texture_rect(texture, Rect2(at + shadow, box), false, Color(0.0, 0.0, 0.0, 0.4))
	var tint: Color = Color(1.25, 1.2, 1.1) if held else Color.WHITE
	draw_texture_rect(texture, Rect2(at, box), false, tint)


## The cable wound on the drum, and the spokes that turn while it is pulled in.
func _draw_cable(tint: Color) -> void:
	var hub: Vector2 = size * 0.5
	var color: Color = MineActors.cable_color(cable)
	for turn: int in 5:
		var radius: float = size.x * (0.245 + 0.032 * float(turn))
		var shade: Color = color.darkened(0.5 - 0.08 * float(turn)) * tint
		draw_arc(hub, radius, 0.0, TAU, 40, shade, TouchArt.ART * 1.5)
		# The lay of the rope, so that one can see it turn.
		for mark: int in 8:
			var angle: float = _turn + float(mark) * TAU / 8.0 + float(turn) * 0.3
			var place: Vector2 = hub + Vector2.from_angle(angle) * radius
			draw_rect(Rect2(place - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), color.darkened(0.12))
	draw_circle(hub, size.x * 0.21, TouchArt.IRON[1])
	for spoke: int in 3:
		var arm: Vector2 = Vector2.from_angle(_turn + float(spoke) * PI / 3.0) * size.x * 0.2
		draw_line(hub - arm, hub + arm, TouchArt.BRASS[1], TouchArt.ART * 2.0)
	draw_circle(hub, size.x * 0.06, TouchArt.BRASS[2])


func _draw_icon() -> void:
	var rows: Array = HudIcon.ROWS[icon]
	var colors: Array = HudIcon.COLORS[icon]
	var step: float = TouchArt.ART * 2.0
	var corner: Vector2 = (size - Vector2(7.0, 7.0) * step) * 0.5 - Vector2(0.0, step * 1.4)
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != ".":
				var color: Color = Color(str(colors[0 if row[x] == "a" else 1]))
				var at: Vector2 = corner + Vector2(x, y) * step
				draw_rect(Rect2(at, Vector2(step, step)), color)


## The word on a plate along the lower edge, so that a tip can name the button.
func _draw_caption() -> void:
	if caption.is_empty():
		return
	var text: String = tr(caption)
	var font: Font = get_theme_font(&"font", &"Button")
	var tall: int = label_size(font, text, size.x)
	var lines: PackedStringArray = FoldedWords.of(text, font, tall, plate_room(size.x))
	var wide: float = FoldedWords.width(lines, font, tall)
	var line: float = float(tall) + 3.0
	var plate: Vector2 = Vector2(wide + 24.0, 38.0 + line * float(lines.size() - 1))
	var at: Vector2 = Vector2((size.x - plate.x) * 0.5, size.y - plate.y - size.y * 0.02)
	draw_rect(Rect2(at, plate), Color(0.04, 0.03, 0.03, 0.88))
	draw_rect(Rect2(at, Vector2(plate.x, 2.0)), TouchArt.BRASS[1])
	var color: Color = Palette.lamp() if held else Palette.TEXT
	for row: int in lines.size():
		var base: Vector2 = at + Vector2(12.0, 28.0 + line * float(row))
		draw_string(font, base, lines[row], HORIZONTAL_ALIGNMENT_CENTER, wide, tall, color)


## What the words of a button may take on their plate.
static func plate_room(side: float) -> float:
	return side * PLATE_WIDE - 24.0


## A long word is written smaller, so that its plate stays on its button. What is still too long
## goes on in a second line.
static func label_size(font: Font, text: String, side: float) -> int:
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE).x
	return clampi(
		floori(float(LABEL_SIZE) * plate_room(side) / maxf(wide, 1.0)), SMALL_LABEL, LABEL_SIZE
	)


func _draw_count() -> void:
	if count < 0:
		return
	var font: Font = get_theme_font(&"font", &"Button")
	var at: Vector2 = Vector2(size.x * 0.84, size.y * 0.17)
	draw_circle(at, 25.0, PixelCanvas.OUTLINE)
	draw_circle(at, 22.0, TouchArt.BRASS[1] if count > 0 else TouchArt.IRON[2])
	var text: String = str(count)
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	var base: Vector2 = at + Vector2(-wide * 0.5, 11.0)
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("1a0f08"))
