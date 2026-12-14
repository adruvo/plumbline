class_name FrameWatch
extends Node
## Finds hitches: measures the real time between two frames and keeps every frame over the
## budget together with what was going on in it. Code that may take long leaves a note. The
## autoplay adds this node and fails when a frame of play goes over the budget.
##
## A note that starts with "~" excuses the frame: taking a screenshot is not the game. A
## change of scene happens behind a black screen and has its own budget.

const BUDGET_MSEC: float = 50.0
const SCENE_MSEC: float = 350.0
const SCENE: String = "scene change"
const EXCUSE: String = "~"
## Spans shorter than this are not worth a note.
const SPAN_MSEC: float = 3.0

## Where the tour is, for the report: the last screenshot or part.
static var place: String = ""

static var _active: FrameWatch

var hitches: PackedStringArray = PackedStringArray()
var excused: int = 0
var frames: int = 0
var total_msec: float = 0.0
var slowest_msec: float = 0.0
var over_vsync: int = 0
var slowest_scene_msec: float = 0.0

var _notes: PackedStringArray = PackedStringArray()
var _last_usec: int = 0
var _excluded: int = 0
var _last_pipelines: int = 0


## Says what happens in this frame. Free when nobody watches.
static func note(what: String) -> void:
	if _active != null:
		_active._notes.append(what)


## A note with its duration, for work that began at since_usec and took noticeably long.
static func span(what: String, since_usec: int) -> void:
	if _active == null:
		return
	var msec: float = float(Time.get_ticks_usec() - since_usec) / 1000.0
	if msec >= SPAN_MSEC:
		_active._notes.append("%s %.1f ms" % [what, msec])


## Time the tool itself spent in this frame, like the thinking of the bot: not the game's.
static func exclude(since_usec: int) -> void:
	if _active != null:
		_active._excluded += Time.get_ticks_usec() - since_usec


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000
	_active = self


func _exit_tree() -> void:
	if _active == self:
		_active = null


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var pipelines: int = _pipelines()
	if _last_usec > 0:
		if pipelines > _last_pipelines:
			_notes.append("%d shader pipelines compiled" % (pipelines - _last_pipelines))
		take(float(now - _last_usec - _excluded) / 1000.0, _notes)
	_last_pipelines = pipelines
	_last_usec = now
	_excluded = 0
	_notes.clear()


## One measured frame with the notes left in it.
func take(msec: float, notes: PackedStringArray) -> void:
	for text: String in notes:
		if text.begins_with(EXCUSE):
			excused += 1
			return
	for text: String in notes:
		if text.begins_with(SCENE):
			slowest_scene_msec = maxf(slowest_scene_msec, msec)
			if msec > SCENE_MSEC:
				_remember(msec, notes)
			return
	frames += 1
	total_msec += msec
	slowest_msec = maxf(slowest_msec, msec)
	if msec > 17.5:
		over_vsync += 1
	# On a machine that is slow all the time, like software rendering, a hitch is a frame
	# far over its own average.
	if msec > maxf(BUDGET_MSEC, total_msec / float(frames) * 5.0):
		_remember(msec, notes)


func _remember(msec: float, notes: PackedStringArray) -> void:
	var why: String = ", ".join(notes) if not notes.is_empty() else "no note"
	if not place.is_empty():
		why += ", after %s" % place
	hitches.append("%.0f ms at %.1f s: %s" % [msec, float(_last_usec) / 1000000.0, why])


func report() -> String:
	return (
		(
			"%d frames, average %.2f ms, slowest %.1f ms, %d over one refresh, "
			+ "scene change %.0f ms, %d hitches"
		)
		% [
			frames,
			total_msec / float(maxi(frames, 1)),
			slowest_msec,
			over_vsync,
			slowest_scene_msec,
			hitches.size()
		]
	)


static func _pipelines() -> int:
	var total: int = 0
	for source: Performance.Monitor in [
		Performance.PIPELINE_COMPILATIONS_CANVAS,
		Performance.PIPELINE_COMPILATIONS_MESH,
		Performance.PIPELINE_COMPILATIONS_SURFACE,
		Performance.PIPELINE_COMPILATIONS_DRAW,
		Performance.PIPELINE_COMPILATIONS_SPECIALIZATION,
	]:
		total += int(Performance.get_monitor(source))
	return total
