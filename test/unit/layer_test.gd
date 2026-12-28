extends GdUnitTestSuite
## The layers of docs/architecture.md, read from the code itself: a folder of src may only name
## classes and autoloads of the folders it is allowed to use. Whoever needs another one has to
## move the class or hand the thing in.

const USES: Dictionary[String, Array] = {
	"data": [],
	"sim": ["data"],
	"core": ["data"],
	"music": ["core", "data"],
	"platform": ["core", "data"],
	"store": ["core", "data", "platform"],
	"autoload": ["core", "data", "platform", "store", "music"],
	"playtest": ["autoload", "core", "data"],
	"ui": ["*"],
	"game": ["*"],
}
## Lines a file may have, see hundred.md. The longer ones are from before and may only shrink.
const MOST_LINES: int = 500
const LONGER: Dictionary[String, int] = {
	"contract_table.gd": 534,
	"game.gd": 596,
	"mine_actors.gd": 531,
	"mine_moments.gd": 512,
	"miner_frames.gd": 547,
	"part_demo.gd": 547,
	"shop_screen.gd": 540,
	"tile_atlas.gd": 558,
}


func test_every_folder_uses_only_what_it_may() -> void:
	var homes: Dictionary[String, String] = _homes()
	var word: RegEx = RegEx.create_from_string("(?<![\\w.&])[A-Z]\\w+")
	var broken: PackedStringArray = PackedStringArray()
	for path: String in _scripts("res://src"):
		var folder: String = _folder(path)
		assert_bool(USES.has(folder)).override_failure_message("new folder " + path).is_true()
		if USES[folder].has("*"):
			continue
		for found: RegExMatch in word.search_all(_code(path)):
			var home: String = homes.get(found.get_string(), folder)
			if home != folder and not USES[folder].has(home):
				var line: String = "%s uses %s of %s" % [path, found.get_string(), home]
				if not broken.has(line):
					broken.append(line)
	assert_str("\n".join(broken)).is_empty()


func test_the_sim_knows_no_engine() -> void:
	var names: PackedStringArray = [
		"Input",
		"Time",
		"OS",
		"Engine",
		"DisplayServer",
		"get_tree",
		"randi",
		"randf",
		"randi_range"
	]
	var engine: RegEx = RegEx.create_from_string("(?<![.\\w])(%s)\\b[.(]" % "|".join(names))
	for path: String in _scripts("res://src/sim"):
		var text: String = _code(path)
		assert_object(engine.search(text)).override_failure_message(path).is_null()
		assert_bool(text.contains("extends Node")).override_failure_message(path).is_false()


func test_no_file_grows_beyond_its_measure() -> void:
	for path: String in _scripts("res://src"):
		var most: int = LONGER.get(path.get_file(), MOST_LINES)
		var lines: int = FileAccess.get_file_as_string(path).count("\n")
		assert_int(lines).override_failure_message("%s has %d lines" % [path, lines]).is_less_equal(
			most
		)


## The folder of every class and every autoload.
## The owner wants no shake in any game: no code for one, and no slider.
func test_there_is_no_shake_in_the_code() -> void:
	for path: String in _scripts("res://src"):
		var code: String = _code(path).to_lower()
		for word: String in ["screenshake", "screen_shake", "shake_offset"]:
			assert_bool(code.contains(word)).override_failure_message(path).is_false()


## Tips, nameplates and rising words have one director: nobody else reaches the screen.
func test_only_the_voice_speaks() -> void:
	for path: String in _scripts("res://src"):
		if path.ends_with("mine_voice.gd"):
			continue
		var code: String = _code(path)
		for call_of: String in [".show_tip(", ".show_banner(", ".float_text(", ".claim_hint("]:
			var talks: bool = code.contains(call_of)
			# The gauges and the keeper keep their own list of what was explained.
			if call_of == ".claim_hint(" and (path.contains("game_hud") or path.contains("keeper")):
				continue
			assert_bool(talks).override_failure_message(path + " " + call_of).is_false()


func _homes() -> Dictionary[String, String]:
	var homes: Dictionary[String, String] = {}
	for path: String in _scripts("res://src"):
		var named: PackedStringArray = _code(path).split("class_name ")
		if named.size() > 1:
			homes[named[1].split("\n")[0].strip_edges()] = _folder(path)
	for setting: Dictionary in ProjectSettings.get_property_list():
		var key: String = setting["name"]
		if key.begins_with("autoload/"):
			var target: String = str(ProjectSettings.get_setting(key)).trim_prefix("*")
			if target.begins_with("res://src/"):
				homes[key.trim_prefix("autoload/")] = _folder(target)
	return homes


func _folder(path: String) -> String:
	return path.trim_prefix("res://src/").split("/")[0]


## A script without its strings and comments.
func _code(path: String) -> String:
	var text: String = FileAccess.get_file_as_string(path)
	text = RegEx.create_from_string('"(\\\\.|[^"\\\\])*"').sub(text, '""', true)
	return RegEx.create_from_string("#[^\n]*").sub(text, "", true)


func _scripts(folder: String) -> PackedStringArray:
	var paths: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			paths.append(folder + "/" + file)
	for below: String in DirAccess.get_directories_at(folder):
		paths.append_array(_scripts(folder + "/" + below))
	return paths
