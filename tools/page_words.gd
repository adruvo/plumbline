class_name PageWords
extends RefCounted
## The words of the game for the checks of the pages: every key of locale/strings.csv, and a
## language that does not exist in which every text is a third longer. German, French or Russian
## need that much more room than English, so what holds these words will hold theirs.

const TABLE: String = "res://locale/strings.csv"
const MORE: float = 1.35
## Locale of the long words. Esperanto: the game will never be sold in it.
const LONG: String = "eo"

static var _rows: Array[PackedStringArray] = []
static var _long: Translation


## Every row of the table: the key, English, Slovak.
static func rows() -> Array[PackedStringArray]:
	if _rows.is_empty():
		var file: FileAccess = FileAccess.open(TABLE, FileAccess.READ)
		file.get_csv_line()
		while not file.eof_reached():
			var row: PackedStringArray = file.get_csv_line()
			if row.size() >= 3 and not row[0].is_empty():
				_rows.append(row)
	return _rows


static func keys(start: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for row: PackedStringArray in rows():
		if row[0].begins_with(start):
			found.append(row[0])
	return found


## Switches the game to words a third longer than the longer of its two languages.
static func use_long() -> void:
	if _long == null:
		_long = Translation.new()
		_long.locale = LONG
		for row: PackedStringArray in rows():
			_long.add_message(
				row[0], stretch(row[1] if row[1].length() > row[2].length() else row[2])
			)
		TranslationServer.add_translation(_long)
	TranslationServer.set_locale(LONG)


static func drop_long() -> void:
	if _long != null:
		TranslationServer.remove_translation(_long)
		_long = null


## The same text a third longer: with more words of its own, or one word that is longer. What is
## filled in later, like {count} or %d, comes only once.
static func stretch(text: String) -> String:
	var want: int = ceili(float(text.length()) * MORE)
	var plain: PackedStringArray = PackedStringArray()
	for word: String in text.replace("\n", " ").split(" ", false):
		if not word.contains("{") and not word.contains("%"):
			plain.append(word)
	if plain.is_empty():
		return text
	if plain.size() == 1:
		var more: int = want - text.length()
		return text + plain[0].to_lower().left(more)
	var made: String = text
	var at: int = 0
	while made.length() < want:
		made += " " + plain[at % plain.size()].to_lower()
		at += 1
	return made
