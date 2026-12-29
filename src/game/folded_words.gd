class_name FoldedWords
extends RefCounted
## Words that are drawn by hand and not by a label, in as many lines as they need. The line breaks
## are those of the language, also where it writes without spaces.


## The text in lines not wider than this, all about as long.
static func of(text: String, font: Font, font_size: int, most: float) -> PackedStringArray:
	var wide: float = width(PackedStringArray([text]), font, font_size)
	if wide <= most:
		return PackedStringArray([text])
	var page: TextParagraph = TextParagraph.new()
	page.add_string(text, font, font_size)
	page.width = minf(wide / ceilf(wide / most) * 1.2, most)
	if page.get_line_count() > ceili(wide / most):
		page.width = most
	var lines: PackedStringArray = PackedStringArray()
	for line: int in page.get_line_count():
		var part: Vector2i = page.get_line_range(line)
		lines.append(text.substr(part.x, part.y - part.x).strip_edges())
	return lines


## Width of the widest of them.
static func width(lines: PackedStringArray, font: Font, font_size: int) -> float:
	var most: float = 0.0
	for line: String in lines:
		var size: Vector2 = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		most = maxf(most, size.x)
	return most
