class_name HeartEnding
extends Control
## The end of a mine: the heart rides the whole way to the surface on one straight cable,
## the lights of the layers pass by and go out, and the words depend on how the cable bore
## it. Any confirm, back or tap skips it.

signal finished

const STAGE_SECONDS: float = 3.6
const STAGES: int = 4
## The last words stay while the ground around the shaft comes into flower.
const BLOOM_SECONDS: float = 3.4
const GUARD_SECONDS: float = 0.6
const BEAT_SECONDS: float = 1.05
const BAR: float = 120.0
const TOP_ROW: float = -1.35

var sim: MineSim
var view: MineView

var _clock: float = 0.0
var _beat_left: float = 0.0
var _stage: int = -1
var _caption: Label
var _from_row: float = 0.0
var _is_up: bool = false


func _ready() -> void:
	name = "HeartEnding"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# The ride up is a scene of its own: toasts (an achievement, a record) wait for its end.
	add_to_group(Toast.AVOID)
	_from_row = float(sim.anchor.y) - 1.0
	for side: int in 2:
		var bar: ColorRect = ColorRect.new()
		bar.color = Palette.BACKGROUND_DEEP
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var edge: Control.LayoutPreset = Control.PRESET_TOP_WIDE
		if side == 1:
			edge = Control.PRESET_BOTTOM_WIDE
		add_child(bar)
		bar.set_anchors_and_offsets_preset(edge)
		if side == 0:
			bar.offset_bottom = BAR
		else:
			bar.offset_top = -BAR
	_caption = Label.new()
	_caption.add_theme_font_size_override("font_size", 40)
	_caption.add_theme_color_override("font_color", Palette.TEXT)
	_caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caption)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_caption.offset_top = -BAR
	_caption.offset_left = 220.0
	_caption.offset_right = -220.0
	MineMusic.rest(MusicBook.ENDING, 0.0, 1.5)
	view.open_lift(true)
	# It is night up there until the heart arrives.
	view.surface.set_hour(float(YardPlan.NIGHT))
	view.surface.set_weather(YardPlan.Weather.CLEAR)
	_place(0.0)
	_next_stage()
	Juice.fade_in(self, 0.5)


func _process(delta: float) -> void:
	_clock += delta
	_beat_left -= delta
	if _beat_left <= 0.0:
		_beat_left = BEAT_SECONDS
		view.living.beat = 1.0
		Audio.play_sfx_pitched(&"heartbeat", 1.0, -3.0)
	var length: float = STAGE_SECONDS * float(STAGES)
	if _clock >= length + BLOOM_SECONDS:
		finish()
		return
	if int(_clock / STAGE_SECONDS) > _stage:
		_next_stage()
	var share: float = clampf(_clock / (length - STAGE_SECONDS * 0.8), 0.0, 1.0)
	if Juice.reduced_motion:
		# No ride: one still picture per stage.
		share = float(_stage) / float(STAGES - 1)
	_place(smoothstep(0.0, 1.0, share))
	if share < 1.0:
		return
	if not _is_up:
		_is_up = true
		Audio.play_sfx(&"morning")
		view.surface.folk.cheer()
	var since: float = _clock - (length - STAGE_SECONDS * 0.8)
	view.show_bloom(1.0 if Juice.reduced_motion else clampf(since / 5.0, 0.0, 1.0))


func _input(event: InputEvent) -> void:
	if _clock < GUARD_SECONDS:
		return
	var tapped: bool = event is InputEventMouseButton or event is InputEventScreenTouch
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		tapped = true
	if tapped and event.is_pressed():
		get_viewport().set_input_as_handled()
		finish()


func finish() -> void:
	if is_queued_for_deletion():
		return
	view.ride = MineView.NO_RIDE
	view.surface.dawn = 0.0
	view.show_bloom(0.0)
	view.open_lift(false)
	queue_free()
	finished.emit()


func caption() -> String:
	return _caption.text


## The cable tells how it went: lost before, at its last strand, humming, or at ease.
static func verdict_key(mine: MineSim) -> String:
	var strain: int = mine.tally.get("tension_peak", 0)
	if mine.tally.get("heart_lost", 0) > 0:
		return "ENDING_AGAIN"
	if strain >= 88:
		return "ENDING_STRAND"
	return "ENDING_HELD" if strain >= 65 else "ENDING_STRAIGHT"


func _place(share: float) -> void:
	view.ride = Vector2(float(MineWorld.SHAFT_X) + 0.5, lerpf(_from_row, TOP_ROW, share))
	# The night is over when it comes up.
	view.surface.dawn = smoothstep(0.75, 1.0, share)


func _next_stage() -> void:
	_stage = mini(_stage + 1, STAGES - 1)
	var keys: PackedStringArray = ["ENDING_1", "ENDING_2", verdict_key(sim), "ENDING_LAST"]
	var cable: String = tr("ENDING_CABLE_%s" % CableTable.IDS[sim.cable].to_upper())
	_caption.text = tr(keys[_stage]).format({"cable": cable})
	Juice.fade_in(_caption, 0.6)
