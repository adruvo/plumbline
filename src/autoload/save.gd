extends Node
## Holds the loaded save data for the whole run. All file handling is in SaveStore.

const DEFAULT_PATH: String = "user://save.json"

var data: Dictionary = SaveMigrations.defaults()
var store: SaveStore = SaveStore.new(DEFAULT_PATH)

var _task: int = -1
var _task_error: Error = OK
var _once_more: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	load_game()


func _process(_delta: float) -> void:
	if _task >= 0 and not WorkerThreadPool.is_task_completed(_task):
		return
	finish_writing()
	if _once_more:
		save_soon()


func _exit_tree() -> void:
	finish_writing()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()


## Switches the save file (tests use a throwaway path) and reloads from it.
func use_path(file_path: String) -> void:
	finish_writing()
	store = SaveStore.new(file_path)
	load_game()


func load_game() -> void:
	data = store.load_data()
	match store.last_status:
		SaveStore.Status.RECOVERED_FROM_BACKUP:
			Events.toast_requested.emit.call_deferred("TOAST_SAVE_RECOVERED")
		SaveStore.Status.RESET_CORRUPT, SaveStore.Status.RESET_NEWER_VERSION:
			Events.toast_requested.emit.call_deferred("TOAST_SAVE_RESET")


## Writes the file now and waits for it: for leaving and quitting.
func save_game() -> Error:
	finish_writing()
	_once_more = false
	var began: int = Time.get_ticks_usec()
	var error: Error = store.save_data(data)
	FrameWatch.span("save file", began)
	_report(error)
	return error


## Writes a copy of the data in the background. For saves in the middle of play: turning it
## into text, writing it and reading it back takes longer than a frame.
func save_soon() -> void:
	if _task >= 0:
		_once_more = true
		return
	_once_more = false
	var copy: Dictionary = data.duplicate(true)
	var target: SaveStore = store
	_task = WorkerThreadPool.add_task(func() -> void: _task_error = target.save_data(copy))
	set_process(true)


## Waits for a save that is still being written.
func finish_writing() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	set_process(false)
	_report(_task_error)


func _report(error: Error) -> void:
	if error != OK:
		push_error("Save failed: %s" % error_string(error))
		Events.toast_requested.emit("TOAST_SAVE_FAILED")
