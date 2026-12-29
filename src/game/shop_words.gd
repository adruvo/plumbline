class_name ShopWords
extends Label
## What is told about a part. On a phone there are two lines and room for both from the start, so
## no card moves when the words change. A language that needs more goes without the reason, which
## the plate on the card says too, then with smaller letters, and at last without the missing
## coins: the price and the purse are on the page.

const LINES: int = 2
const ROOM: float = 78.0
const TALL: int = 28
const TALL_LEAST: int = 24
const TALL_WINDOW: int = 30

var _reason: String = ""
var _fact: String = ""
var _missing: String = ""
var _is_short: bool = false


static func create(is_short: bool) -> ShopWords:
	var words: ShopWords = ShopWords.new()
	words._is_short = is_short
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_size_override("font_size", TALL if is_short else TALL_WINDOW)
	if is_short:
		words.max_lines_visible = LINES
		words.custom_minimum_size.y = ROOM
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.resized.connect(words._fit)
	return words


## reason and missing may be empty.
func tell(reason: String, fact: String, missing: String) -> void:
	_reason = reason
	_fact = fact
	_missing = missing
	text = _joined([reason, fact, missing])
	if _is_short:
		_fit()


func _fit() -> void:
	if _fact.is_empty() or size.x < 1.0:
		return
	var tall: int = TALL
	var told: String = _joined([_reason, _fact, _missing])
	if _lines(told, tall) > LINES:
		told = _joined([_fact, _missing])
		if _lines(told, TALL_LEAST) > LINES:
			told = _fact
		while tall > TALL_LEAST and _lines(told, tall) > LINES:
			tall -= 1
	text = told
	add_theme_font_size_override("font_size", tall)


static func _joined(sentences: Array[String]) -> String:
	var all: String = ""
	for one: String in sentences:
		if not one.is_empty():
			all = one if all.is_empty() else Phrase.next(all, one)
	return all


func _lines(words: String, tall: int) -> int:
	var lines: TextParagraph = TextParagraph.new()
	lines.width = size.x
	lines.break_flags = (
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	)
	lines.add_string(words, get_theme_font(&"font"), tall, TranslationServer.get_locale())
	return lines.get_line_count()
