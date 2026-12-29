class_name WorldFonts
extends RefCounted
## The letters Big Shoulders and Outfit do not have, in fonts that stand beside them. All are cut
## down to what the texts use by tools/fonts/build_fonts.py. Chinese and Japanese draw the same
## sign in two ways, so the font of the language in use is asked first.

## The house fonts: titles, and everything that is read.
const TITLES: String = "res://assets/fonts/BigShoulders-Variable.ttf"
const WORDS: String = "res://assets/fonts/Outfit-Variable.ttf"
const FOLDER: String = "res://assets/fonts/world/"
## Tips are set in a heavier cut of the house font. The others have one cut, so theirs is drawn on.
const HEAVIER: float = 0.35
const SCRIPTS: PackedStringArray = ["ru", "zh", "ja", "ko"]


## Puts them behind the two house fonts, and so behind every font of the theme.
static func apply(locale: String) -> void:
	var titles: Font = load(TITLES)
	var words: Font = load(WORDS)
	titles.fallbacks = _in_order("titles", locale)
	words.fallbacks = _in_order("words", locale)
	var tips: FontVariation = ThemeDB.get_project_theme().get_font(&"font", &"TipLabel")
	var heavier: Array[Font] = []
	for font: Font in words.fallbacks:
		var drawn: FontVariation = FontVariation.new()
		drawn.base_font = font
		drawn.variation_embolden = HEAVIER
		heavier.append(drawn)
	tips.fallbacks = heavier


## The same font for a text in another language than the one in use: its name in the settings.
static func speaking(font: Font, locale: String) -> Font:
	var variation: FontVariation = font as FontVariation
	if variation == null:
		return font
	var is_title: bool = variation.base_font.resource_path == TITLES
	var copy: FontVariation = variation.duplicate()
	copy.fallbacks = _in_order("titles" if is_title else "words", locale)
	return copy


static func _in_order(kind: String, locale: String) -> Array[Font]:
	var first: String = locale.left(2)
	var found: Array[Font] = []
	for script: String in SCRIPTS:
		var font: Font = load("%s%s_%s.ttf" % [FOLDER, script, kind])
		if script == first:
			found.push_front(font)
		else:
			found.append(font)
	return found
