class_name UiArt
extends RefCounted
## Paints the pictures of the menus in the background when the game starts, so that no page
## has to wait for them when it opens. Whoever needs a picture earlier waits in finish().

static var _task: int = -1
static var _is_painted: bool = false


## Runs the painter once. It is given from outside, so this class knows no picture.
static func prepare(painter: Callable) -> void:
	if not _is_painted:
		_is_painted = true
		_task = WorkerThreadPool.add_task(painter)


## Waits for the painter. The painter itself passes through.
static func finish() -> void:
	if _task < 0 or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return
	var running: int = _task
	_task = -1
	WorkerThreadPool.wait_for_task_completion(running)
