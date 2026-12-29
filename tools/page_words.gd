class_name PageWords
extends RefCounted
## The words of the game for the checks of the pages: every key of locale/strings.csv, and a
## language that does not exist in which every text is two fifths longer. German, French or Russian
## need that much more room than English, so what holds these words will hold theirs.

const TABLE: String = "res://locale/strings.csv"
## Some texts of every length in the languages that are not translated yet.
const TRIAL: String = "res://tools/fonts/trial.csv"
const MORE: float = 1.4
## Locale of the long words. Esperanto: the game will never be sold in it.
const LONG: String = "eo"

static var _rows: Array[PackedStringArray] = []
static var _long: Translation
static var _trials: Dictionary[String, Translation] = {}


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


## Switches the game to words two fifths longer than the longer of its two languages.
static func use_long() -> void:
	if _long == null:
		_long = Translation.new()
		_long.locale = LONG
		for row: PackedStringArray in rows():
			var words: String = stretch(row[1] if row[1].length() > row[2].length() else row[2])
			if row.size() > 3 and not row[3].is_empty():
				_long.add_plural_message(row[0], PackedStringArray([words, words]))
			else:
				_long.add_message(row[0], words)
		TranslationServer.add_translation(_long)
	TranslationServer.set_locale(LONG)


static func drop_long() -> void:
	if _long != null:
		TranslationServer.remove_translation(_long)
		_long = null


## The languages of the trial, without English and Slovak.
static func trial_languages() -> PackedStringArray:
	var file: FileAccess = FileAccess.open(TRIAL, FileAccess.READ)
	return file.get_csv_line().slice(1)


## Switches the game to a language of the trial. What is not in it stays English.
static func use_trial(locale: String) -> void:
	if not _trials.has(locale):
		_trials[locale] = _read_trial(locale)
		TranslationServer.add_translation(_trials[locale])
	WorldFonts.apply(locale)
	TranslationServer.set_locale(locale)


static func drop_trials() -> void:
	for locale: String in _trials:
		TranslationServer.remove_translation(_trials[locale])
	_trials.clear()


static func _read_trial(locale: String) -> Translation:
	var made: Translation = Translation.new()
	made.locale = locale
	var file: FileAccess = FileAccess.open(TRIAL, FileAccess.READ)
	var column: int = file.get_csv_line().find(locale)
	var forms: Dictionary[String, PackedStringArray] = {}
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() <= column or row[column].is_empty():
			continue
		# "KEY#1" is the second form of a text with a number.
		var key: String = row[0].get_slice("#", 0)
		if key == row[0]:
			made.add_message(key, row[column])
		else:
			var so_far: PackedStringArray = forms.get(key, PackedStringArray())
			so_far.append(row[column])
			forms[key] = so_far
	for key: String in forms:
		made.add_plural_message(key, forms[key])
	return made


## The same text two fifths longer: with more words of its own, or one word that is longer. What is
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
