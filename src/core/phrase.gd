class_name Phrase
extends RefCounted
## What differs from language to language besides the words: capitals, plural forms, units, how two
## texts are joined, and where a line may break. Nothing a player reads is put together elsewhere.

## Words of a script without spaces take longer to read, letter by letter.
const DENSE: float = 2.4
## Not seen, and no line breaks beside it. tools/fonts/build_fonts.py puts it between the syllables
## of Korean words: the engine would break its lines inside them.
const JOINER: String = "\u2060"


## Capitals as the language writes them: Turkish has two kinds of i. A Label with uppercase does
## the same by itself; this is for measuring and drawing by hand.
static func upper(text: String) -> String:
	var letters: TextServer = TextServerManager.get_primary_interface()
	return letters.string_to_upper(text, TranslationServer.get_locale())


## The form of a text that goes with a number. Its key has "?plural" filled in locale/strings.csv
## and a row for every form. The number itself goes into {count}.
static func count(key: String, number: int) -> String:
	var form: String = TranslationServer.translate_plural(key, key, absi(number))
	return form.format({"count": number})


static func metres(number: int) -> String:
	return _with_unit("UNIT_METRES", number)


static func seconds(number: int) -> String:
	return _with_unit("UNIT_SECONDS", number)


## share: 0.5 is fifty percent.
static func percent(share: float) -> String:
	return _with_unit("UNIT_PERCENT", roundi(share * 100.0))


## The number of an upgrade in its unit: key is one of UNIT_*.
static func amount(key: String, number: float) -> String:
	if key == "UNIT_METRES_FINE":
		var point: String = TranslationServer.translate("NUMBER_POINT")
		# Rounded here: with two places 3.25 is 3.3 on Windows and 3.2 on Linux.
		var tenths: int = roundi(number * 10.0)
		@warning_ignore("integer_division")
		return _tr(key) % ("%d%s%d" % [tenths / 10, point, tenths % 10])
	return _with_unit(key, roundi(number))


## "Order: go deep"
static func named(what: String, text: String) -> String:
	return _tr("JOIN_NAMED").format({"a": what, "b": text})


## Two whole sentences, one after the other.
static func next(first: String, second: String) -> String:
	return _tr("JOIN_NEXT").format({"a": first, "b": second})


## A name without a full stop, then a sentence.
static func stop(name: String, sentence: String) -> String:
	return _tr("JOIN_STOP").format({"a": name, "b": sentence})


## "Hemp, first shift"
static func list(first: String, second: String) -> String:
	return _tr("JOIN_LIST").format({"a": first, "b": second})


## Ends with a full stop in one of the languages: written like a sentence and not like a sign.
static func is_sentence(text: String) -> bool:
	return not text.is_empty() and ".!?\u3002\uff01\uff1f".contains(text.right(1))


## How many letters a text counts for, when time to read it is given by the letter.
static func reading_length(text: String) -> float:
	var length: float = 0.0
	for at: int in text.length():
		if text[at] != JOINER:
			length += DENSE if is_dense(text.unicode_at(at)) else 1.0
	return length


static func is_hangul(code: int) -> bool:
	return code >= 0xac00 and code <= 0xd7a3


## Chinese, Japanese and Korean signs.
static func is_dense(code: int) -> bool:
	return (code >= 0x3040 and code <= 0x9fff) or is_hangul(code)


## The pieces of a text no line may break in: words, and single signs in Chinese and Japanese.
static func pieces(text: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for word: String in text.replace("\n", " ").split(" ", false):
		var piece: String = ""
		for at: int in word.length():
			if word.unicode_at(at) >= 0x3040 and word.unicode_at(at) <= 0x9fff:
				if not piece.is_empty():
					found.append(piece)
				piece = ""
				found.append(word[at])
			else:
				piece += word[at]
		if not piece.is_empty():
			found.append(piece)
	return found


static func _with_unit(key: String, number: int) -> String:
	return _tr(key) % number


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
