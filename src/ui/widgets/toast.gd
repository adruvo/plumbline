class_name Toast
extends Control
## Short messages, one after another. Shown through Events.toast_requested; an achievement
## (Events.feat_earned) comes on a plate with a medal.
## A toast never lies over a panel in the group AVOID (the last screen, the shop, the pause
## menu, a question, the nameplate and the tip of the HUD, the ride up with the heart) nor over
## anything in a page of the group PARTS: it stands at the top, else in the nearest gap of the
## top row, else at the bottom, else in any gap, and when there is no room anywhere it waits
## until the panel is gone.

const VISIBLE_SECONDS: float = 2.6
const TOP_MARGIN: float = 26.0
## Room kept free between a toast and a panel.
const GAP: float = 16.0
const PHONE_FONT: int = 38
const AVOID: StringName = &"toast_avoid"
## Pages whose single parts are to be kept clear, so a gap in their head may be used.
const PARTS: StringName = &"toast_parts"
## How far from the middle the top row is looked through before the bottom is tried.
const NEAR: float = 420.0
## A new place nearer than this is slid to, any other is gone to at once.
const HOP: float = 160.0
const MEDAL: String = "l7,1,11,10,4r l17,1,13,10,4u o12,15,7b o12,15,6g o12,15,4y r11,12,2,6b"
const MEDAL_SIDE: float = 78.0
## More waiting messages than this are dropped: nobody reads a pile of toasts.
const MAX_QUEUED: int = 8

## Messages that wait until may_praise allows them, like the medals. All others come at once.
const PRAISE: Array[String] = ["TOAST_NEW_BEST"]

## Asked before a medal or a record comes up. Empty: they come like all others.
var may_praise: Callable

var _panel: PanelContainer
var _label: Label
## The row of an achievement: medal, a small line and the name.
var _plate: HBoxContainer
var _name: Label
## Achievements among the messages: message to key.
var _feats: Dictionary[String, String] = {}
var _tween: Tween
var _move: Tween
var _queue: PackedStringArray = PackedStringArray()
## Seconds the message on screen still stays; it does not run out while it has to wait.
var _left: float = 0.0
var _rest: Vector2 = Vector2.ZERO


## Where a toast of this size may stand inside area without touching any of the panels.
## Returns a rect of zero size when there is no room.
static func spot(toast: Vector2, area: Rect2, panels: Array[Rect2]) -> Rect2:
	var top: float = area.position.y + TOP_MARGIN
	var bottom: float = area.end.y - TOP_MARGIN - toast.y
	if bottom < area.position.y:
		return Rect2()
	for attempt: Vector2 in [
		Vector2(top, NEAR), Vector2(bottom, 0.0), Vector2(top, INF), Vector2(bottom, INF)
	]:
		var x: float = _gap(toast, attempt.x, area, panels)
		var middle: float = area.get_center().x - toast.x * 0.5
		if is_finite(x) and absf(x - middle) <= attempt.y + 0.5:
			return Rect2(Vector2(x, attempt.x).floor(), toast)
	return Rect2()


## The left end nearest to the middle at which a toast has room at this height, else INF.
static func _gap(toast: Vector2, y: float, area: Rect2, panels: Array[Rect2]) -> float:
	var middle: float = area.get_center().x - toast.x * 0.5
	var ends: Vector2 = Vector2(area.position.x, area.end.x - toast.x)
	if ends.y < ends.x:
		return INF
	var tries: PackedFloat32Array = [middle]
	var blocked: Array[Rect2] = []
	for panel: Rect2 in panels:
		var wide: Rect2 = panel.grow(GAP)
		if wide.position.y < y + toast.y and wide.end.y > y:
			blocked.append(wide)
			tries.append(wide.position.x - toast.x)
			tries.append(wide.end.x)
	var best: float = INF
	for x: float in tries:
		if x < ends.x or x > ends.y or absf(x - middle) >= absf(best - middle):
			continue
		var rect: Rect2 = Rect2(x, y, toast.x, toast.y).grow(-0.5)
		if not blocked.any(func(wide: Rect2) -> bool: return wide.intersects(rect)):
			best = x
	return best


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
	_build_plate()


func _build_plate() -> void:
	_plate = HBoxContainer.new()
	_plate.add_theme_constant_override("separation", 20)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_plate)
	_plate.add_child(Emblem.create(Emblem.painted(MEDAL), MEDAL_SIDE))
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", -6)
	lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_plate.add_child(lines)
	var head: Label = Label.new()
	head.theme_type_variation = &"DialWord"
	head.text = "TOAST_FEAT"
	head.uppercase = true
	lines.add_child(head)
	_name = Label.new()
	_name.theme_type_variation = &"GoldLabel"
	lines.add_child(_name)
	_plate.visible = false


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


## An achievement: the same queue, on a plate of its own.
func show_feat(id: String) -> void:
	var text: String = TranslationServer.translate("TOAST_ACHIEVEMENT") % tr(id)
	_feats[text] = id
	show_message(text)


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
	if place.position.distance_to(_rest) > HOP:
		# Too far to slide: on the way it would cross the miner.
		_enter(place.position)
	elif not place.position.is_equal_approx(_rest):
		_slide(place.position)
	_left -= delta
	if _left <= 0.0:
		_fade_out()


func _next() -> void:
	var at: int = _turn()
	if at < 0:
		return
	_label.text = _queue[at]
	_queue.remove_at(at)
	var feat: String = _feats.get(_label.text, "")
	_feats.erase(_label.text)
	_plate.visible = not feat.is_empty()
	_label.visible = feat.is_empty()
	_name.text = feat
	_left = VISIBLE_SECONDS
	_panel.reset_size()
	var place: Rect2 = _place()
	if place.size != Vector2.ZERO:
		_enter(place.position)


## The first message that may come up now, -1 for none.
func _turn() -> int:
	for at: int in _queue.size():
		var praise: bool = _feats.has(_queue[at]) or PRAISE.has(_queue[at])
		if not praise or not may_praise.is_valid() or may_praise.call():
			return at
	return -1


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
				var plate: Rect2 = (node as HudBanner).covers()
				if plate.size.x > 0.0:
					panels.append(plate)
			elif node is Control:
				var panel: Control = node
				if panel.is_visible_in_tree() and panel.size.x > 0.0:
					panels.append(panel.get_global_rect())
		for node: Node in get_tree().get_nodes_in_group(PARTS):
			_add_parts(node as Control, panels)
	return spot(_panel.get_combined_minimum_size(), area, panels)


## Everything that is to be read or pressed in a page. Rows and columns themselves are air.
static func _add_parts(control: Control, panels: Array[Rect2]) -> void:
	if control == null or not control.is_visible_in_tree():
		return
	var is_air: bool = (
		control is BoxContainer or control is MarginContainer or control is CenterContainer
	)
	if is_air:
		for child: Node in control.get_children():
			_add_parts(child as Control, panels)
		return
	var rect: Rect2 = control.get_global_rect()
	if control is Label and (control as Label).autowrap_mode == TextServer.AUTOWRAP_OFF:
		# The words, not the empty rest of the line.
		var label: Label = control
		if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT:
			rect.size.x = minf(
				rect.size.x, label.get_minimum_size().x * label.get_global_transform().get_scale().x
			)
	if rect.size.x > 1.0 and rect.size.y > 1.0:
		panels.append(rect)


func _enter(rest: Vector2) -> void:
	_rest = rest
	if _plate.visible and not _panel.visible:
		Audio.play_ui(&"ui_confirm")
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
