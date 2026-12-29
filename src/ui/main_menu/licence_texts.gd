class_name LicenceTexts
extends RefCounted
## The full licence of everything in the game that somebody else made. The licences ask for
## their whole text, not only for a name, so the exports carry the files named here.

const FILES: Dictionary[String, String] = {
	"Outfit": "res://assets/fonts/OFL.txt",
	"Big Shoulders": "res://assets/fonts/OFL-BigShoulders.txt",
	"Sofia Sans Extra Condensed": "res://assets/fonts/world/OFL-SofiaSans.txt",
	"Onest": "res://assets/fonts/world/OFL-Onest.txt",
	"Noto Sans SC, Noto Sans JP, Noto Sans KR": "res://assets/fonts/world/OFL-NotoSans.txt",
	"Rounded M+": "res://assets/fonts/world/OFL-RoundedMplus.txt",
	"Gothic A1": "res://assets/fonts/world/OFL-GothicA1.txt",
	"GodotSteam": "res://addons/godotsteam/license.md",
	"Godot Google Play Billing": "res://addons/google_play_billing/LICENSE",
}


## Title and text, one pair after the other: the engine, the fonts and the Steam library, then
## every part of the engine with its authors, then the licences those parts name.
static func chapters() -> Array[PackedStringArray]:
	var found: Array[PackedStringArray] = []
	found.append(PackedStringArray(["Godot Engine, MIT", Engine.get_license_text()]))
	for title: String in FILES:
		# The one for Google Play is only in the phone build.
		if FileAccess.file_exists(FILES[title]):
			found.append(PackedStringArray([title, FileAccess.get_file_as_string(FILES[title])]))
	for entry: Dictionary in Engine.get_copyright_info():
		var lines: PackedStringArray = PackedStringArray()
		for raw: Variant in _list(entry.get("parts")):
			var part: Dictionary = Loose.dict(raw)
			for owner: Variant in _list(part.get("copyright")):
				lines.append("(c) %s" % str(owner))
			lines.append(str(part.get("license", "")))
		found.append(PackedStringArray([str(entry.get("name", "")), "\n".join(lines)]))
	var texts: Dictionary = Engine.get_license_info()
	for title: Variant in texts:
		found.append(PackedStringArray([str(title), str(texts[title])]))
	return found


static func _list(value: Variant) -> Array:
	if value is Array:
		return value
	return []
