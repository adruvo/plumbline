extends SceneTree
## Reads play logs and prints what is in them. A folder is one player: all of its files together.
## Folders inside it are one player each. Without a folder it reads the logs of this device.
##
##   tools\playtest.cmd [folder]

const OWN: String = "user://playtest"


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() > 0 else OWN
	var found: bool = _tell(folder)
	for inside: String in DirAccess.get_directories_at(folder):
		found = _tell(folder.path_join(inside)) or found
	if not found:
		print("No play logs (*.jsonl) in %s" % ProjectSettings.globalize_path(folder))
	quit(0 if found else 1)


func _tell(folder: String) -> bool:
	var summary: PlaytestSummary = PlaytestSummary.new()
	var names: PackedStringArray = DirAccess.get_files_at(folder)
	names.sort()
	for name: String in names:
		if name.ends_with(".jsonl"):
			summary.add(FileAccess.get_file_as_string(folder.path_join(name)).split("\n"))
	if summary.files == 0:
		return false
	print("\n== %s ==\n%s" % [folder.get_file(), summary.text()])
	return true
