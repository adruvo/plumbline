extends Node
## The play log for testers: a switch in the settings, off by default. While it is on, what
## PlaytestLog notes goes line by line into a file of its own on this device. There is no
## network in it, and nothing in the file says who played. The scene of the game says every
## frame what happens in it (follow); while nobody does, the player is in the menu.

const FOLDER: String = "user://playtest"
const KEPT_FILES: int = 40

var _source: Callable = Callable()
var _log: PlaytestLog
var _file: FileAccess


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.setting_changed.connect(_on_setting_changed)
	_follow_the_switch()


func _process(delta: float) -> void:
	if _log == null:
		return
	if _source.is_valid():
		_source.call(_log, delta)
	else:
		_log.tick(delta, "menu")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		stop("closed the game")


func is_on() -> bool:
	return _log != null


## source: takes the log and the seconds of the frame. It is called every frame while the log
## is on, also in a pause, for as long as its object lives.
func follow(source: Callable) -> void:
	_source = source


## Where the files are, as the player finds them.
func folder() -> String:
	return ProjectSettings.globalize_path(FOLDER)


func show_folder() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	OS.shell_show_in_file_manager(folder(), true)


func start() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_drop_old_files()
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")
	_file = FileAccess.open(
		"%s/%s_%s.jsonl" % [FOLDER, GameConfig.GAME_ID, stamp], FileAccess.WRITE
	)
	if _file == null:
		return
	_log = PlaytestLog.new()
	_log.sink = _write
	(
		_log
		. open(
			{
				"round": GameConfig.PLAYTEST_ROUND,
				"unit": GameConfig.PLAYTEST_UNIT,
				"game": str(ProjectSettings.get_setting("application/config/version")),
				"system": OS.get_name(),
				"language": Settings.current_language(),
				"input": InputGlyphs.Device.keys()[InputHints.device],
			}
		)
	)


func stop(how: String) -> void:
	if _log == null:
		return
	_log.close(how)
	_log = null
	_file.close()
	_file = null


## At once on the disk: a tester who kills the game loses nothing.
func _write(line: String) -> void:
	_file.store_line(line)
	_file.flush()


func _on_setting_changed(key: StringName) -> void:
	if key == &"playtest_log" or key == &"":
		_follow_the_switch()


func _follow_the_switch() -> void:
	if Settings.data.playtest_log == is_on():
		return
	if Settings.data.playtest_log:
		start()
	else:
		stop("switched the log off")


func _drop_old_files() -> void:
	var names: PackedStringArray = DirAccess.get_files_at(FOLDER)
	names.sort()
	for at: int in names.size() - KEPT_FILES + 1:
		if names[at].ends_with(".jsonl"):
			DirAccess.remove_absolute(FOLDER.path_join(names[at]))
