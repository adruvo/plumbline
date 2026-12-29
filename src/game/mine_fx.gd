class_name MineFx
extends Node2D
## Chunky square particles and floating numbers. Fixed size buffers, no allocation while
## the game runs.

const MAX_PARTICLES: int = 420
const MAX_TEXTS: int = 16
## Art pixels a message needs for itself.
const TEXT_ROOM: Vector2 = Vector2(56.0, 11.0)
const GRAVITY: float = 150.0
## Screen units kept between a rising text and the edge of the safe area.
const TEXT_MARGIN: float = 24.0
## Screen units between two rising texts that would have stood on each other.
const TEXT_GAP: float = 6.0
## Short shapes that mark a hit: a tile that breaks pops, the face the drill bites flashes.
const MAX_POPS: int = 12
const POP_SECONDS: float = 0.22
const CELL: float = 16.0
## Ore that flies from the broken tile into the bag.
const MAX_SEEKERS: int = 32
const SEEK_SECONDS: float = 1.2
## Font size of a rising number; a warning in words is smaller, it is read, not glanced at.
const NUMBER_SIZE: int = 34
const WORDS_SIZE: int = 20
## Words wider than this at their size go on in a second line.
const WORDS_WIDE: float = 300.0
## The dark rim round them, and the letters that are drawn ahead: + - . / 0 to 9, and those
## with the alphabet for words.
const RIM: int = 8
const NUMBERS: Vector2i = Vector2i(43, 57)
const LETTERS: Vector2i = Vector2i(33, 122)

## A part of the screen (a banner) that rising words move below, empty for none.
var keep_out: Rect2 = Rect2()
## The miner, in art pixels: no text lies on him.
var miner: Rect2
## The HUD panels (screen units): a rising word moves off them toward the middle.
var panels: Array[Rect2] = []
## Where ore flies to (the miner's bag), in world units.
var seek_target: Vector2 = Vector2.ZERO

var _position: PackedVector2Array = PackedVector2Array()
var _velocity: PackedVector2Array = PackedVector2Array()
var _color: PackedColorArray = PackedColorArray()
var _life: PackedFloat32Array = PackedFloat32Array()
var _span: PackedFloat32Array = PackedFloat32Array()
var _size: PackedFloat32Array = PackedFloat32Array()
var _weight: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _alive: int = 0

var _text: PackedStringArray = PackedStringArray()
## The same text as it is drawn, line by line.
var _text_lines: Array[PackedStringArray] = []
var _text_position: PackedVector2Array = PackedVector2Array()
var _text_color: PackedColorArray = PackedColorArray()
var _text_life: PackedFloat32Array = PackedFloat32Array()
var _text_size: PackedInt32Array = PackedInt32Array()
var _next_text: int = 0
var _pop_at: PackedVector2Array = PackedVector2Array()
var _pop_color: PackedColorArray = PackedColorArray()
var _pop_life: PackedFloat32Array = PackedFloat32Array()
## 1 for a broken tile (a square that swells and a ring), 0 for a bite (a small spark).
var _pop_size: PackedFloat32Array = PackedFloat32Array()
var _next_pop: int = 0
var _seek_at: PackedVector2Array = PackedVector2Array()
var _seek_velocity: PackedVector2Array = PackedVector2Array()
var _seek_color: PackedColorArray = PackedColorArray()
var _seek_life: PackedFloat32Array = PackedFloat32Array()
var _next_seek: int = 0
## Boxes of the texts drawn so far in this frame, in screen units.
var _placed: Array[Rect2] = []
var _font: Font
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_position.resize(MAX_PARTICLES)
	_velocity.resize(MAX_PARTICLES)
	_color.resize(MAX_PARTICLES)
	_life.resize(MAX_PARTICLES)
	_span.resize(MAX_PARTICLES)
	_size.resize(MAX_PARTICLES)
	_weight.resize(MAX_PARTICLES)
	_text.resize(MAX_TEXTS)
	_text_lines.resize(MAX_TEXTS)
	_text_position.resize(MAX_TEXTS)
	_text_color.resize(MAX_TEXTS)
	_text_life.resize(MAX_TEXTS)
	_text_size.resize(MAX_TEXTS)
	_pop_at.resize(MAX_POPS)
	_pop_color.resize(MAX_POPS)
	_pop_life.resize(MAX_POPS)
	_pop_size.resize(MAX_POPS)
	_seek_at.resize(MAX_SEEKERS)
	_seek_velocity.resize(MAX_SEEKERS)
	_seek_color.resize(MAX_SEEKERS)
	_seek_life.resize(MAX_SEEKERS)
	_rng.seed = 99


func _ready() -> void:
	_font = ThemeDB.get_project_theme().get_font(&"font", &"HeaderLabel")
	_draw_ahead(NUMBER_SIZE, NUMBERS)
	_draw_ahead(WORDS_SIZE, LETTERS)


## The first number over a blast would else draw its letters in the busiest frame of all.
func _draw_ahead(font_size: int, letters: Vector2i) -> void:
	var server: TextServer = TextServerManager.get_primary_interface()
	for face: RID in _font.get_rids():
		for rim: int in [0, RIM]:
			var size: Vector2i = Vector2i(font_size, rim)
			server.font_render_range(face, size, letters.x, letters.y)
			# Asking for its picture sends the sheet of letters to the card.
			for letter: int in range(letters.x, letters.y + 1):
				var glyph: int = server.font_get_glyph_index(face, font_size, letter, 0)
				server.font_get_glyph_texture_rid(face, size, glyph)


func alive_count() -> int:
	return _alive


## A burst of particles at a point in art pixels. weight 1 falls, 0 floats, below 0 rises.
func burst(
	at: Vector2, color: Color, count: int, speed: float, weight: float = 1.0, life: float = 0.6
) -> void:
	for index: int in count:
		var slot: int = _next
		_next = (_next + 1) % MAX_PARTICLES
		var angle: float = _rng.randf() * TAU
		_position[slot] = at + Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-3.0, 3.0))
		_velocity[slot] = Vector2.RIGHT.rotated(angle) * speed * _rng.randf_range(0.3, 1.0)
		var shade: float = _rng.randf_range(-0.25, 0.2)
		_color[slot] = color.lightened(shade) if shade > 0.0 else color.darkened(-shade)
		_span[slot] = life * _rng.randf_range(0.6, 1.2)
		_life[slot] = _span[slot]
		_size[slot] = 1.0 if _rng.randf() < 0.6 else 2.0
		_weight[slot] = weight


## A hit mark at a point in art pixels: a whole tile that breaks (big) or the bite of the drill.
func pop(at: Vector2, color: Color, big: bool) -> void:
	var slot: int = _next_pop
	_next_pop = (_next_pop + 1) % MAX_POPS
	_pop_at[slot] = at
	_pop_color[slot] = color
	_pop_life[slot] = POP_SECONDS if big else POP_SECONDS * 0.5
	_pop_size[slot] = 1.0 if big else 0.0


## Gems of ore that jump out of the rock and fly into the bag at seek_target.
func seek(at: Vector2, color: Color, count: int) -> void:
	for index: int in count:
		var slot: int = _next_seek
		_next_seek = (_next_seek + 1) % MAX_SEEKERS
		var angle: float = -PI * 0.5 + _rng.randf_range(-1.1, 1.1)
		_seek_at[slot] = at + Vector2(_rng.randf_range(-3.0, 3.0), _rng.randf_range(-3.0, 3.0))
		_seek_velocity[slot] = Vector2.RIGHT.rotated(angle) * _rng.randf_range(40.0, 75.0)
		_seek_color[slot] = color
		_seek_life[slot] = SEEK_SECONDS


## Ore gems still on the way, for tests.
func seeker_count() -> int:
	var count: int = 0
	for slot: int in MAX_SEEKERS:
		count += 1 if _seek_life[slot] > 0.0 else 0
	return count


func _move_seekers(delta: float) -> void:
	for slot: int in MAX_SEEKERS:
		if _seek_life[slot] <= 0.0:
			continue
		_seek_life[slot] -= delta
		var age: float = SEEK_SECONDS - _seek_life[slot]
		var to_bag: Vector2 = seek_target - _seek_at[slot]
		# A short hop out of the rock, then pulled home faster and faster.
		var pull: float = clampf((age - 0.12) * 5.0, 0.0, 1.0)
		var wanted: Vector2 = to_bag.normalized() * (90.0 + age * 260.0)
		_seek_velocity[slot] = _seek_velocity[slot].lerp(wanted, pull * minf(delta * 9.0, 1.0))
		_seek_velocity[slot] += Vector2(0.0, GRAVITY * 0.5 * (1.0 - pull) * delta)
		_seek_at[slot] += _seek_velocity[slot] * delta
		if age > 0.15 and to_bag.length() < 3.0:
			_seek_life[slot] = 0.0
			burst(seek_target, _seek_color[slot].lightened(0.4), 2, 25.0, -0.2, 0.25)
		else:
			_alive += 1


func _draw_seekers() -> void:
	for slot: int in MAX_SEEKERS:
		if _seek_life[slot] <= 0.0:
			continue
		var at: Vector2 = _seek_at[slot].floor()
		var color: Color = _seek_color[slot]
		var trail: Vector2 = (at - _seek_velocity[slot].normalized() * 2.0).floor()
		draw_rect(Rect2(trail, Vector2.ONE), Color(color, 0.45))
		draw_rect(Rect2(at - Vector2.ONE, Vector2(2.0, 2.0)), color.darkened(0.2))
		draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE), color.lightened(0.6))


## Hit marks on screen, for tests.
func pop_count() -> int:
	var count: int = 0
	for slot: int in MAX_POPS:
		count += 1 if _pop_life[slot] > 0.0 else 0
	return count


## A number or word that pops up and drifts away. at is in art pixels. A message (once) that
## is still on screen is not said twice: the first one moves here and starts again. Messages
## that come together stand above each other.
## once: a warning in words, said one at a time and smaller than a number.
func float_text(at: Vector2, text: String, color: Color, once: bool = false) -> void:
	var slot: int = text_slot(text) if once else -1
	if slot < 0:
		slot = _next_text
		_next_text = (_next_text + 1) % MAX_TEXTS
	_text[slot] = text
	_text_size[slot] = WORDS_SIZE if once else NUMBER_SIZE
	_text_lines[slot] = (
		FoldedWords.of(text, _font, WORDS_SIZE, WORDS_WIDE) if once else PackedStringArray([text])
	)
	_text_position[slot] = _free_line(at, slot) if once else at
	_text_color[slot] = color
	_text_life[slot] = 1.0


## The first line from here upwards that no other text stands on.
func _free_line(at: Vector2, own: int) -> Vector2:
	var line: Vector2 = at
	for attempt: int in MAX_TEXTS:
		var taken: bool = false
		for slot: int in MAX_TEXTS:
			if slot == own or _text_life[slot] <= 0.0:
				continue
			var apart: Vector2 = (_text_position[slot] - line).abs()
			taken = taken or (apart.x < TEXT_ROOM.x and apart.y < TEXT_ROOM.y)
		if not taken:
			break
		line.y -= TEXT_ROOM.y
	return line


## Where a text stands that can still be seen, -1 when it is not on screen.
func text_slot(text: String) -> int:
	for slot: int in MAX_TEXTS:
		if _text_life[slot] > 0.0 and _text[slot] == text:
			return slot
	return -1


## Font size of a text on screen, 0 when it is not there. For tests.
func text_size_of(text: String) -> int:
	var slot: int = text_slot(text)
	return _text_size[slot] if slot >= 0 else 0


## Where the texts of the last picture stand on the screen, for tests.
func text_boxes() -> Array[Rect2]:
	return _placed.slice(1)


## Texts on screen, for tests.
func texts() -> PackedStringArray:
	var shown: PackedStringArray = PackedStringArray()
	for slot: int in MAX_TEXTS:
		if _text_life[slot] > 0.0:
			shown.append(_text[slot])
	return shown


func _draw_pops() -> void:
	var strength: float = 0.35 if Juice.fewer_flashes else 1.0
	for slot: int in MAX_POPS:
		var life: float = _pop_life[slot]
		if life <= 0.0:
			continue
		var big: bool = _pop_size[slot] > 0.5
		var span: float = POP_SECONDS if big else POP_SECONDS * 0.5
		var gone: float = 1.0 - life / span
		var color: Color = _pop_color[slot]
		var at: Vector2 = _pop_at[slot]
		if big:
			# The broken tile falls in on itself, in its own color: a white square at every tile
			# was a flicker. The pieces that fly are in MineDebris.
			var half: float = CELL * 0.5 * (1.0 - 0.55 * gone)
			draw_rect(
				Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0),
				Color(color, 0.5 * maxf(1.0 - gone * 1.5, 0.0))
			)
		else:
			# A bite: a small bright cross on the face of the rock.
			var arm: float = 2.0 + gone * 2.5
			var bite: Color = Color(1.0, 0.96, 0.85, 0.85 * (1.0 - gone) * strength)
			draw_line(at - Vector2(arm, 0.0), at + Vector2(arm, 0.0), bite, 1.0)
			draw_line(at - Vector2(0.0, arm), at + Vector2(0.0, arm), bite, 1.0)


## A text place moved so the whole text (size in art pixels) stays inside the safe part of
## the screen: a word said at the top or side of the view is never cut by the edge.
func on_screen(at: Vector2, text_size: Vector2) -> Vector2:
	if not is_inside_tree():
		return at
	var to_screen: Transform2D = get_global_transform_with_canvas()
	var screen: Rect2 = get_viewport_rect()
	var edge: Vector4 = SafeArea.insets(self)
	var scale_by: Vector2 = to_screen.get_scale()
	var half: Vector2 = Vector2(text_size.x * 0.5, text_size.y) * scale_by.abs()
	var low: Vector2 = Vector2(edge.x + TEXT_MARGIN + half.x, edge.y + TEXT_MARGIN + half.y)
	var high: Vector2 = Vector2(
		screen.size.x - edge.z - TEXT_MARGIN - half.x, screen.size.y - edge.w - TEXT_MARGIN
	)
	if high.x < low.x or high.y < low.y:
		return at
	var point: Vector2 = (to_screen * at).clamp(low, high)
	var room: Rect2 = Rect2(point - half, Vector2(half.x * 2.0, half.y))
	if keep_out.has_area() and room.intersects(keep_out):
		# A banner is up: the word stands under it instead of across it.
		point.y = minf(keep_out.end.y + TEXT_MARGIN + half.y, high.y)
	point.x = off_panels(Rect2(point - half, Vector2(half.x * 2.0, half.y)), panels, screen).x
	point.x = clampf(point.x, low.x, high.x)
	return to_screen.affine_inverse() * point


## Where a text box (screen units) goes so it lies on no panel: past the side of the panel
## that faces the middle of the screen. Returns the middle of the box, x only moved.
static func off_panels(room: Rect2, covered: Array[Rect2], screen: Rect2) -> Vector2:
	var box: Rect2 = room
	for panel: Rect2 in covered:
		if not box.intersects(panel.grow(TEXT_GAP)):
			continue
		if panel.get_center().x < screen.get_center().x:
			box.position.x = panel.end.x + TEXT_MARGIN
		else:
			box.position.x = panel.position.x - TEXT_MARGIN - box.size.x
	return box.get_center()


## A text place (local, baseline in the middle) moved so its box does not lie on a text drawn
## before it in this frame.
func _apart(at: Vector2, text_size: Vector2, to_screen: Transform2D, bottom: float) -> Vector2:
	var point: Vector2 = to_screen * at
	var half: Vector2 = Vector2(text_size.x * 0.5, text_size.y) * to_screen.get_scale().abs()
	var room: Rect2 = stacked(Rect2(point - half, Vector2(half.x * 2.0, half.y)), _placed, bottom)
	_placed.append(room)
	return to_screen.affine_inverse() * Vector2(point.x, room.end.y)


## The place for a text box (screen units) that overlaps none of the boxes placed before it:
## the same place when it is free, else just under the boxes it meets, else above them all
## when there is no room under them before bottom.
static func stacked(wanted: Rect2, placed: Array[Rect2], bottom: float) -> Rect2:
	var room: Rect2 = wanted
	for attempt: int in placed.size() + 1:
		var hit: Rect2 = Rect2()
		for other: Rect2 in placed:
			if room.intersects(other) and (not hit.has_area() or other.end.y > hit.end.y):
				hit = other
		if not hit.has_area():
			if room.end.y <= bottom or room == wanted:
				return room
			break
		room.position.y = hit.end.y + TEXT_GAP
	var top: float = wanted.position.y
	for other: Rect2 in placed:
		var apart: float = absf(other.get_center().x - wanted.get_center().x)
		if apart < (other.size.x + wanted.size.x) * 0.5:
			top = minf(top, other.position.y)
	room.position.y = top - TEXT_GAP - wanted.size.y
	return room


func _process(delta: float) -> void:
	var before: int = _alive
	_alive = 0
	for slot: int in MAX_PARTICLES:
		if _life[slot] <= 0.0:
			continue
		_life[slot] -= delta
		_velocity[slot] = (
			_velocity[slot] * (1.0 - 1.8 * delta) + Vector2(0.0, GRAVITY * _weight[slot] * delta)
		)
		_position[slot] += _velocity[slot] * delta
		_alive += 1
	for slot: int in MAX_POPS:
		if _pop_life[slot] > 0.0:
			_pop_life[slot] -= delta
			_alive += 1
	_move_seekers(delta)
	for slot: int in MAX_TEXTS:
		if _text_life[slot] > 0.0:
			_text_life[slot] -= delta * 0.9
			_text_position[slot] += Vector2(0.0, -14.0 * delta)
			_alive += 1
	if _alive + before > 0:
		queue_redraw()


func _draw() -> void:
	for slot: int in MAX_PARTICLES:
		if _life[slot] <= 0.0:
			continue
		var color: Color = _color[slot]
		color.a *= clampf(_life[slot] / _span[slot] * 2.0, 0.0, 1.0)
		var size: float = _size[slot]
		draw_rect(Rect2(_position[slot].floor(), Vector2(size, size)), color)
	_draw_pops()
	_draw_seekers()
	# He is the first box: every text finds its place beside him.
	_placed.assign([get_global_transform_with_canvas() * miner])
	var to_screen: Transform2D = get_global_transform_with_canvas()
	var bottom: float = get_viewport_rect().size.y - SafeArea.insets(self).w - TEXT_MARGIN
	for slot: int in MAX_TEXTS:
		var life: float = _text_life[slot]
		if life <= 0.0:
			continue
		var color: Color = _text_color[slot]
		color.a = clampf(life * 2.5, 0.0, 1.0)
		var pop: float = 1.0 + maxf(life - 0.85, 0.0) * 4.0
		var font_size: int = _text_size[slot]
		var lines: PackedStringArray = _text_lines[slot]
		var widths: PackedFloat32Array = PackedFloat32Array()
		var width: float = 0.0
		for line: String in lines:
			var wide: float = _font.get_string_size(line, 0, -1, font_size).x
			widths.append(wide)
			width = maxf(width, wide)
		# The node is scaled by the world zoom, so text is drawn small and crisp via transform.
		var text_size: Vector2 = Vector2(width, float(font_size * lines.size())) * 0.25 * pop
		var at: Vector2 = on_screen(_text_position[slot], text_size)
		at = _apart(at, text_size, to_screen, bottom)
		draw_set_transform(at, 0.0, Vector2(0.25, 0.25) * pop)
		var rim: Color = Color(0, 0, 0, color.a)
		for row: int in lines.size():
			var up: float = float(font_size * (lines.size() - 1 - row))
			var origin: Vector2 = Vector2(-widths[row] * 0.5, -up)
			draw_string_outline(_font, origin, lines[row], 0, -1, font_size, RIM, rim)
			draw_string(_font, origin, lines[row], 0, -1, font_size, color)
	draw_set_transform(Vector2.ZERO)
