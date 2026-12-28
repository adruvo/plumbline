class_name UiOverlay
extends RefCounted
## Opens a modal overlay above a screen: the content below cannot take focus or clicks
## until the overlay closes, then focus returns to where it was. What is below also goes out of
## sight: words of the HUD or of the page before could be read between those of a page over them.

const META_FOCUS: StringName = &"overlay_restore_focus"
const META_BLOCKED: StringName = &"overlay_blocked"
## An overlay with this mark is hidden when it closes instead of freed, to open again at once.
const META_KEPT: StringName = &"overlay_kept"
## No viewport looks at this layer. What is on it is not drawn, whatever else is done to its color
## in the meantime, for the lamp that goes out or a title that still slides in.
const NOT_SEEN: int = 0
const SEEN: int = 1


## blocked is the content to lock, overlay is added to parent (a sibling of blocked).
static func open(blocked: Control, overlay: Control, parent: Node) -> void:
	var viewport: Viewport = blocked.get_viewport()
	var focused: Control = viewport.gui_get_focus_owner() if viewport != null else null
	overlay.set_meta(META_FOCUS, focused)
	overlay.set_meta(META_BLOCKED, blocked)
	blocked.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	blocked.visibility_layer = NOT_SEEN
	var began: int = Time.get_ticks_usec()
	if overlay.get_parent() == null:
		parent.add_child(overlay)
	else:
		overlay.move_to_front()
	FrameWatch.span("page %s built" % overlay.name, began)


## linger: seconds it stays in sight, deaf, for the overlay that slides in over it at once.
static func close(overlay: Control, linger: float = 0.0) -> void:
	var blocked: Control = overlay.get_meta(META_BLOCKED, null)
	if is_instance_valid(blocked):
		blocked.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		blocked.visibility_layer = SEEN
	# What had the focus may be gone by now: one overlay can follow another.
	var before: Variant = overlay.get_meta(META_FOCUS, null)
	if overlay.has_meta(META_KEPT):
		overlay.hide()
	elif linger > 0.0 and overlay.is_inside_tree():
		overlay.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		overlay.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		var timer: SceneTreeTimer = overlay.get_tree().create_timer(linger, true, false, true)
		timer.timeout.connect(overlay.queue_free)
	else:
		overlay.queue_free()
	if not is_instance_valid(before):
		return
	var focused: Control = before
	if focused.is_inside_tree():
		Audio.quiet_ui()
		focused.grab_focus(InputHints.device == InputGlyphs.Device.TOUCH)


## Moves focus without the hover sound, for focus a screen sets by itself.
static func focus(control: Control) -> void:
	Audio.quiet_ui()
	control.grab_focus(InputHints.device == InputGlyphs.Device.TOUCH)
