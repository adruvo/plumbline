class_name Languages
extends RefCounted
## The fourteen languages of 1.0 and which of them a player can choose. A language is offered once
## its column in locale/strings.csv is full: then it moves into READY. See docs/languages.md.

## Code of the engine and name in the language itself, in the order of the settings.
const NAMES: Dictionary[String, String] = {
	"en": "English",
	"sk": "Slovenčina",
	"cs": "Čeština",
	"pl": "Polski",
	"de": "Deutsch",
	"fr": "Français",
	"es": "Español",
	"pt_BR": "Português (Brasil)",
	"it": "Italiano",
	"ru": "Русский",
	"tr": "Türkçe",
	"zh_CN": "简体中文",
	"ja": "日本語",
	"ko": "한국어",
}
const READY: PackedStringArray = ["en", "sk"]
## What Steam calls them. Slovak is missing: Steam has no name for it. Players of a language that
## is close get that one: Latin America Spanish, Portugal Portuguese, Taiwan the simplified signs.
const STEAM: Dictionary[String, String] = {
	"english": "en",
	"czech": "cs",
	"polish": "pl",
	"german": "de",
	"french": "fr",
	"spanish": "es",
	"latam": "es",
	"brazilian": "pt_BR",
	"portuguese": "pt_BR",
	"italian": "it",
	"russian": "ru",
	"turkish": "tr",
	"schinese": "zh_CN",
	"tchinese": "zh_CN",
	"japanese": "ja",
	"koreana": "ko",
}


## Everything but English and Slovak is translated by a machine: the credits say so.
static func has_machine_work() -> bool:
	return READY.size() > 2


## The one of these languages that a locale like "pt_PT", "zh-Hant-TW" or "de_AT" means, or "".
static func matching(locale: String, supported: PackedStringArray) -> String:
	if supported.has(locale):
		return locale
	var short: String = locale.replace("-", "_").get_slice("_", 0).to_lower()
	for code: String in supported:
		if not short.is_empty() and code.get_slice("_", 0) == short:
			return code
	return ""


## What a new player reads: the language Steam runs the game in, else the one of the system, else
## the first. Steam cannot say Slovak, so there a Slovak system is heard first.
static func first_choice(steam: String, system: String, supported: PackedStringArray) -> String:
	var here: String = matching(system, supported)
	var said: String = STEAM.get(steam, "")
	var there: String = matching(said, supported)
	if here == "sk" or there.is_empty():
		there = here
	if there.is_empty():
		return supported[0] if not supported.is_empty() else "en"
	return there
