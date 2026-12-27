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
const REFRESH_MSEC: float = 17.5
const LATE_KEPT: int = 60
## The engine hands out what it spent on a frame only some frames later.
const LAG: int = 4

## Where the tour is, for the report: the last screenshot or part.
static var place: String = ""

static var _active: FrameWatch

var hitches: PackedStringArray = PackedStringArray()
## Every frame of play that missed one refresh of a 60 Hz screen, up to LATE_KEPT of them.
var late: PackedStringArray = PackedStringArray()
var excused: int = 0
var frames: int = 0
var total_msec: float = 0.0
## Where the last frame went, in microseconds: scripts, up to the drawing, drawing, after it.
var last_parts: Vector4 = Vector4.ZERO
var slowest_msec: float = 0.0
var over_vsync: int = 0
var slowest_scene_msec: float = 0.0
## What was going on in it.
var slowest_scene: String = ""
## Notes and place of the slowest frame that was not a change of scene.
var slowest_frame: String = ""

## Frames since the last change of scene: the first ones are still behind the black screen.
var _settled: int = 0
var _notes: PackedStringArray = PackedStringArray()
var _last_usec: int = 0
var _excluded: int = 0
var _last_pipelines: int = 0
## What the engine itself spent on the pictures of a frame, in milliseconds: on the processor
## and on the graphics card. It comes LAG frames late, so a hitch waits for the most of these. A
## drawing that took much longer than both waited for a card or a screen that something else on the
## machine had.
var _own_msec: Vector2 = Vector2.ZERO
var _most_msec: Vector2 = Vector2.ZERO
var _owed: int = 0
var _screen: RID
## Time the scripts of the frame took, and the moments drawing began and ended. The rest of a
## late frame went to the driver or to whatever else runs on the machine.
var _scripts_usec: int = 0
var _draw_from: int = 0
var _draw_to: int = 0
var _tail: Node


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
	_tail = Tail.new(self)
	add_child(_tail)
	RenderingServer.frame_pre_draw.connect(_on_draw_begins)
	RenderingServer.frame_post_draw.connect(_on_draw_ends)
	_screen = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_screen, true)


func _exit_tree() -> void:
	if _active == self:
		_active = null
	RenderingServer.frame_pre_draw.disconnect(_on_draw_begins)
	RenderingServer.frame_post_draw.disconnect(_on_draw_ends)
	RenderingServer.viewport_set_measure_render_time(_screen, false)


func _on_draw_begins() -> void:
	_draw_from = Time.get_ticks_usec()


func _on_draw_ends() -> void:
	_draw_to = Time.get_ticks_usec()
	_own_msec = Vector2(
		(
			RenderingServer.viewport_get_measured_render_time_cpu(_screen)
			+ RenderingServer.get_frame_setup_time_cpu()
		),
		RenderingServer.viewport_get_measured_render_time_gpu(_screen)
	)
	if _owed > 0:
		_most_msec = _most_msec.max(_own_msec)
		_owed -= 1
		if _owed == 0 and not hitches.is_empty():
			hitches[-1] += (
				", most within %d frames own %.0f, card %.0f ms" % [LAG, _most_msec.x, _most_msec.y]
			)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	last_parts = Vector4(
		_scripts_usec - _excluded,
		_draw_from - _last_usec - _scripts_usec,
		_draw_to - _draw_from,
		now - _draw_to
	)
	var pipelines: int = _pipelines()
	if _last_usec > 0:
		if pipelines > _last_pipelines:
			_notes.append("%d shader pipelines compiled" % (pipelines - _last_pipelines))
		take(float(now - _last_usec - _excluded) / 1000.0, _notes)
	_last_pipelines = pipelines
	_last_usec = now
	_scripts_usec = 0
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
			_settled = 0
			if msec > slowest_scene_msec:
				slowest_scene_msec = msec
				slowest_scene = ", ".join(notes) + _parts()
			if msec > SCENE_MSEC:
				_remember(msec, notes)
			return
	frames += 1
	_settled += 1
	total_msec += msec
	if msec > slowest_msec:
		slowest_msec = msec
		slowest_frame = ", ".join(notes) + _parts()
	if msec > REFRESH_MSEC:
		over_vsync += 1
		if late.size() < LATE_KEPT:
			late.append(_told(msec, notes))
	# On a machine that is slow all the time, like software rendering, a hitch is a frame
	# far over its own average.
	if msec > maxf(BUDGET_MSEC, total_msec / float(frames) * 5.0):
		_remember(msec, notes)


func _remember(msec: float, notes: PackedStringArray) -> void:
	hitches.append(_told(msec, notes))
	_owed = LAG
	_most_msec = Vector2.ZERO


func _told(msec: float, notes: PackedStringArray) -> String:
	var why: String = ", ".join(notes) if not notes.is_empty() else "no note"
	return (
		"%.0f ms at %.1f s, frame %d of the scene: %s"
		% [msec, float(_last_usec) / 1000000.0, _settled, why + _parts()]
	)


## Where the time of the last frame went and where the tour was.
func _parts() -> String:
	var parts: String = ""
	if _scripts_usec > 0:
		parts = (
			", scripts %.0f ms, to draw %.0f ms, draw %.0f ms (own %.0f, card %.0f), after %.0f ms"
			% [
				float(_scripts_usec) / 1000.0,
				float(_draw_from - _last_usec - _scripts_usec) / 1000.0,
				float(_draw_to - _draw_from) / 1000.0,
				_own_msec.x,
				_own_msec.y,
				float(Time.get_ticks_usec() - _draw_to) / 1000.0
			]
		)
	return parts if place.is_empty() else "%s, after %s" % [parts, place]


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


## Runs after every other node and so knows how long the scripts of the frame took.
class Tail:
	extends Node
	var _watch: FrameWatch

	func _init(watch: FrameWatch) -> void:
		_watch = watch
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = 1000

	func _process(_delta: float) -> void:
		_watch._scripts_usec = Time.get_ticks_usec() - _watch._last_usec
