class_name UiArt
extends RefCounted
## Paints the pictures of the menus in the background when the game starts, so that no page
## has to wait for them when it opens. Whoever needs a picture earlier waits in finish().

## The letters every page writes with.
const LETTERS: String = (
	"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,:;!?%+-/()'"
	+ "áäčďéíĺľňóôŕšťúýžÁÄČĎÉÍĹĽŇÓÔŔŠŤÚÝŽ"
)
## Where they are written: the kind of label and the size, 0 for its own.
const WORDS: Array[Array] = [
	["HeaderLabel", 0],
	["HeaderLabel", 50],
	["AccentLabel", 0],
	["SectionLabel", 0],
	["DimLabel", 0],
	["GoldLabel", 36],
	["Label", 0],
	["Label", 25],
	["Label", 24],
	["SmallButton", 0],
	["Button", 0],
]

static var _warmed: int = 0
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


## Draws the letters of one kind of label ahead, one kind per call, so that the first page does
## not have to draw all of them in the frame in which it opens. False when all are there.
static func warm_words(on: Control) -> bool:
	if _warmed >= WORDS.size():
		return false
	var kind: StringName = StringName(str(WORDS[_warmed][0]))
	var given: int = WORDS[_warmed][1]
	_warmed += 1
	var size: int = given if given > 0 else on.get_theme_font_size(&"font_size", kind)
	var font: Font = on.get_theme_font(&"font", kind)
	font.get_string_size(LETTERS, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	return true
