class_name PageLook
extends RefCounted
## Looks at one page the way a player does: is a word or a picture outside its card, its panel or
## the screen, is a text cut, does one text lie over another, can something be read through an open
## page. page_look_test asks it about every page of PageBook, tools/page_tour.gd at every size.

## Pixels a rim may be crossed without anybody seeing it.
const RIM: float = 3.0
## Fainter than this nothing can be read any more.
const FAINT: float = 0.1
## Part of the height of a line that its letters leave free at the top and at the foot.
const AIR: float = 0.2


## A card, a panel, a list or the screen, and whether only its sides count: what is scrolled
## away is not outside.
class Frame:
	extends RefCounted
	var name: String = ""
	var area: Rect2
	var sides_only: bool = false


## A word on the page: where it is and how well it can still be seen.
class Word:
	extends RefCounted
	var text: String = ""
	var area: Rect2
	var light: float = 1.0
	var part: Control


var _found: PackedStringArray = PackedStringArray()
var _words: Array[Word] = []
## A key nobody translated, or a place in a sentence nobody filled.
var _raw: RegEx = RegEx.create_from_string("^[A-Z]+(_[A-Z0-9]+)+$|\\{[a-z_]+\\}")


## Everything that is wrong on this page, one line each, empty when it is right.
static func look(page: Node, screen: Vector2) -> PackedStringArray:
	var eye: PageLook = PageLook.new()
	var frame: Frame = Frame.new()
	frame.name = "the screen"
	frame.area = Rect2(Vector2.ZERO, screen)
	eye._walk(page, [frame], 1.0)
	eye._compare()
	return eye._found


func _walk(node: Node, frames: Array[Frame], light: float) -> void:
	if node is CanvasLayer and not (node as CanvasLayer).visible:
		return
	if node is LettersAhead:
		return
	var inside: Array[Frame] = frames
	var seen: float = light
	if node is CanvasItem:
		var item: CanvasItem = node
		if not item.visible or item.visibility_layer == UiOverlay.NOT_SEEN:
			return
		# A page or a card on its way in counts as there: only what is meant to be faint is.
		seen *= item.self_modulate.a
	if node is Control:
		var part: Control = node
		_cover(part, frames[0].area)
		_check(part, frames, seen * part.modulate.a)
		inside = _frames_for(part, frames)
	for child: Node in node.get_children():
		_walk(child, inside, seen)


## A shade over the whole screen takes the light from all that was there before it.
func _cover(part: Control, screen: Rect2) -> void:
	var shade: float = 0.0
	if part is ColorRect:
		shade = (part as ColorRect).color.a
	elif part is WorkshopView:
		shade = 1.0
	if shade < 0.3 or not _area_of(part).grow(1.0).encloses(screen):
		return
	for word: Word in _words:
		if word.light * (1.0 - shade) > FAINT:
			_found.append('"%s" can be read through the page' % word.text)
	_words.clear()


func _frames_for(part: Control, frames: Array[Frame]) -> Array[Frame]:
	var is_list: bool = part is ScrollContainer
	if not (is_list or part is PanelContainer or part is BaseButton):
		return frames
	var inside: Array[Frame] = []
	for frame: Frame in frames:
		var kept: Frame = frame
		if is_list and not frame.sides_only:
			kept = Frame.new()
			kept.name = frame.name
			kept.area = frame.area
			kept.sides_only = true
		inside.append(kept)
	var own: Frame = Frame.new()
	own.name = String(part.name)
	own.area = _area_of(part)
	own.sides_only = is_list
	inside.append(own)
	return inside


func _check(part: Control, frames: Array[Frame], light: float) -> void:
	var text: String = ""
	var area: Rect2 = _area_of(part)
	if part is Label:
		var label: Label = part
		text = label.atr(label.text)
		if text.strip_edges().is_empty():
			return
		area = _area_of_words(label)
		# The counter of the depth draws drums, its text itself is never seen.
		if not label is DepthCounter:
			_check_cut(label, text)
		_check_signs(label.get_theme_font(&"font"), text)
	elif part is Button and not (part as Button).text.is_empty():
		var button: Button = part
		text = button.atr(button.text)
		var need: Vector2 = button.get_minimum_size()
		if need.x > button.size.x + 1.0 or need.y > button.size.y + 1.0:
			_found.append('"%s" is cut on its button' % text)
		_check_signs(button.get_theme_font(&"font"), text)
		area = area.grow_individual(-8.0, -area.size.y * 0.25, -8.0, -area.size.y * 0.25)
	elif not (part is TextureRect or part is PanelContainer or part is BaseButton):
		return
	if _raw.search(text) != null:
		_found.append('"%s" is not a sentence yet' % text)
	if light > FAINT and area.has_area():
		_check_inside(part, text, area, frames)
	if part is PanelContainer and light > FAINT:
		_check_covered(part, area)
	if text.is_empty() or light <= FAINT:
		return
	var word: Word = Word.new()
	word.text = text
	word.area = area
	word.light = light
	word.part = part
	for frame: Frame in frames:
		if frame.sides_only and frame.name != frames[0].name:
			# Only what the list shows of it can lie over something.
			word.area = word.area.intersection(frame.area)
	if word.area.has_area():
		_words.append(word)


func _check_inside(part: Control, text: String, area: Rect2, frames: Array[Frame]) -> void:
	var what: String = '"%s"' % text if not text.is_empty() else "%s" % _name_of(part)
	for frame: Frame in frames:
		var room: Rect2 = frame.area.grow(RIM)
		var over: PackedStringArray = PackedStringArray()
		if area.position.x < room.position.x:
			over.append("left %d" % roundi(frame.area.position.x - area.position.x))
		if area.end.x > room.end.x:
			over.append("right %d" % roundi(area.end.x - frame.area.end.x))
		if not frame.sides_only:
			if area.position.y < room.position.y:
				over.append("top %d" % roundi(frame.area.position.y - area.position.y))
			if area.end.y > room.end.y:
				over.append("foot %d" % roundi(area.end.y - frame.area.end.y))
		if not over.is_empty():
			_found.append("%s is outside %s: %s" % [what, frame.name, ", ".join(over)])
			return


## A panel that comes later lies over the words that were there before.
func _check_covered(panel: Control, area: Rect2) -> void:
	for word: Word in _words:
		var shared: Rect2 = word.area.intersection(area)
		if shared.size.x > RIM and shared.size.y > RIM:
			_found.append('"%s" is covered by %s' % [word.text, _name_of(panel)])


## Letters that are not shown: an ellipsis, a line too many, a word broken in two.
func _check_cut(label: Label, text: String) -> void:
	if label.get_visible_line_count() < label.get_line_count():
		_found.append('"%s" has lines that are not shown' % text)
		return
	var wraps: bool = label.autowrap_mode != TextServer.AUTOWRAP_OFF
	var pieces: PackedStringArray = Phrase.pieces(text) if wraps else text.split("\n")
	var font: Font = label.get_theme_font(&"font")
	var size: int = label.get_theme_font_size(&"font_size")
	for piece: String in pieces:
		var shown: String = Phrase.upper(piece) if label.uppercase else piece
		var wide: float = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		if wide > label.size.x + 1.5:
			_found.append('"%s" is cut, %d of %d' % [piece, roundi(label.size.x), roundi(wide)])
			return


## A sign in none of our fonts: here the system lends one of its own, on another machine it
## is a box.
func _check_signs(font: Font, text: String) -> void:
	for at: int in text.length():
		var code: int = text.unicode_at(at)
		if code > 32 and not font.has_char(code):
			_found.append('"%s" has %s (%x), which is in no font' % [text, text[at], code])
			return


func _compare() -> void:
	for first: int in _words.size():
		for second: int in range(first + 1, _words.size()):
			var one: Word = _words[first]
			var other: Word = _words[second]
			var shared: Rect2 = one.area.intersection(other.area)
			if shared.size.x > RIM and shared.size.y > RIM:
				_found.append('"%s" lies over "%s"' % [other.text, one.text])


static func _area_of(part: Control) -> Rect2:
	return part.get_global_transform() * Rect2(Vector2.ZERO, part.size)


## Only where the letters are: a label is mostly larger than its words.
static func _area_of_words(label: Label) -> Rect2:
	var lines: int = maxi(label.get_line_count(), 1)
	var high: float = float(label.get_line_height()) * float(lines)
	high += float(label.get_theme_constant(&"line_spacing")) * float(lines - 1)
	var wide: float = label.size.x
	if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
		wide = minf(label.get_minimum_size().x, wide)
		if label.clip_text or label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
			wide = label.size.x
	var at: Vector2 = Vector2.ZERO
	match label.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			at.x = (label.size.x - wide) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			at.x = label.size.x - wide
	match label.vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER:
			at.y = (label.size.y - high) * 0.5
		VERTICAL_ALIGNMENT_BOTTOM:
			at.y = label.size.y - high
	var air: float = float(label.get_line_height()) * AIR
	var words: Rect2 = Rect2(at, Vector2(wide, high)).grow_individual(0.0, -air, 0.0, -air)
	return label.get_global_transform() * words


static func _name_of(part: Control) -> String:
	var script: Script = part.get_script()
	var kind: String = part.get_class() if script == null else String(script.get_global_name())
	return "%s %s" % [kind, part.name]
