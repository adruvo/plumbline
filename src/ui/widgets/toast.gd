class_name Toast
extends Control
## Short messages, one after another. Shown through Events.toast_requested.
## A toast never lies over a panel in the group AVOID (the last screen, the shop, the pause
## menu, a question, the big words and the tip of the HUD, the ride up with the heart): it
## stands at the top, else at the bottom, else beside the panels, and when there is no room
## anywhere it waits until the panel is gone.

const VISIBLE_SECONDS: float = 2.6
const TOP_MARGIN: float = 56.0
## Room kept free between a toast and a panel.
const GAP: float = 16.0
const PHONE_FONT: int = 38
const AVOID: StringName = &"toast_avoid"
## More waiting messages than this are dropped: nobody reads a pile of toasts.
const MAX_QUEUED: int = 8

var _panel: PanelContainer
var _label: Label
var _tween: Tween
var _move: Tween
var _queue: PackedStringArray = PackedStringArray()
## Seconds the message on screen still stays; it does not run out while it has to wait.
var _left: float = 0.0
var _rest: Vector2 = Vector2.ZERO


## Where a toast of this size may stand inside area without touching any of the panels.
## Tries the top middle, the bottom middle, then the free strips left and right of the
## panels. Returns a rect of zero size when there is no room.
static func spot(toast: Vector2, area: Rect2, panels: Array[Rect2]) -> Rect2:
	var middle: float = area.get_center().x - toast.x * 0.5
	var top: float = area.position.y + TOP_MARGIN
	var tries: Array[Vector2] = [
		Vector2(middle, top), Vector2(middle, area.end.y - TOP_MARGIN - toast.y)
	]
	if not panels.is_empty():
		var left: float = panels[0].position.x
		var right: float = panels[0].end.x
		for panel: Rect2 in panels:
			left = minf(left, panel.position.x)
			right = maxf(right, panel.end.x)
		tries.append(Vector2((area.position.x + left - toast.x) * 0.5, top))
		tries.append(Vector2((right + area.end.x - toast.x) * 0.5, top))
	for place: Vector2 in tries:
		var rect: Rect2 = Rect2(place.floor(), toast)
		if not area.encloses(rect):
			continue
		var free: bool = true
		for panel: Rect2 in panels:
			if panel.grow(GAP).intersects(rect):
				free = false
				break
		if free:
			return rect
	return Rect2()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"ToastPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if Mobile.is_phone():
		_label.add_theme_font_size_override("font_size", PHONE_FONT)
	_panel.add_child(_label)


func current_text() -> String:
	return _label.text if _panel.visible else ""


## The message on screen or waiting for room, then the ones after it.
func pending() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	if _left > 0.0:
		all.append(_label.text)
	all.append_array(_queue)
	return all


## text is a translation key or plain text. It waits for the ones before it.
func show_message(text: String) -> void:
	if pending().has(text):
		return
	if _queue.size() >= MAX_QUEUED:
		return
	_queue.append(text)
	if _left <= 0.0 and not _panel.visible:
		_next()


func _process(delta: float) -> void:
	if _left <= 0.0:
		# The next one comes when the last one is gone.
		if not _queue.is_empty() and not _panel.visible:
			_next()
		return
	var place: Rect2 = _place()
	if place.size == Vector2.ZERO:
		# No room beside the panel: out of the way until there is.
		if _panel.visible and not _is_leaving():
			_fade_out()
		return
	if not _panel.visible or _is_leaving():
		_enter(place.position)
		return
	if not place.position.is_equal_approx(_rest):
		_slide(place.position)
	_left -= delta
	if _left <= 0.0:
		_fade_out()


func _next() -> void:
	_label.text = _queue[0]
	_queue.remove_at(0)
	_left = VISIBLE_SECONDS
	_panel.reset_size()
	var place: Rect2 = _place()
	if place.size != Vector2.ZERO:
		_enter(place.position)


## Where the current message fits now.
func _place() -> Rect2:
	var insets: Vector4 = SafeArea.insets(self)
	var area: Rect2 = Rect2(
		Vector2(insets.x, insets.y), size - Vector2(insets.x + insets.z, insets.y + insets.w)
	)
	var panels: Array[Rect2] = []
	if is_inside_tree():
		for node: Node in get_tree().get_nodes_in_group(AVOID):
			if node is HudBanner:
				# The big words of the HUD: their dark band reaches past the words.
				var band: Rect2 = (node as HudBanner).covers()
				if band.size.x > 0.0:
					panels.append(band)
			elif node is Control:
				var panel: Control = node
				if panel.is_visible_in_tree() and panel.size.x > 0.0:
					panels.append(panel.get_global_rect())
	return spot(_panel.get_combined_minimum_size(), area, panels)


func _enter(rest: Vector2) -> void:
	_rest = rest
	_panel.visible = true
	_panel.modulate.a = 0.0
	var slide: float = 0.0 if Juice.reduced_motion else 40.0
	var from_below: bool = rest.y > size.y * 0.5
	_panel.position = rest + Vector2(0.0, slide if from_below else -slide)
	_kill(_tween)
	_kill(_move)
	_tween = _tweened()
	_tween.set_parallel(true)
	_tween.tween_property(_panel, "modulate:a", 1.0, 0.18)
	_tween.tween_property(_panel, "position", rest, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)


func _slide(rest: Vector2) -> void:
	_rest = rest
	_kill(_move)
	_move = _tweened()
	var seconds: float = 0.01 if Juice.reduced_motion else 0.22
	_move.tween_property(_panel, "position", rest, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_OUT
	)


func _fade_out() -> void:
	_kill(_tween)
	_tween = _tweened()
	_tween.set_meta(&"leaving", true)
	_tween.tween_property(_panel, "modulate:a", 0.0, 0.2)
	_tween.tween_callback(_panel.hide)


func _is_leaving() -> bool:
	return _tween != null and _tween.is_valid() and _tween.has_meta(&"leaving")


func _tweened() -> Tween:
	var tween: Tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	return tween


static func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
