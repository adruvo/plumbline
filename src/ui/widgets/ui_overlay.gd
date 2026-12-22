class_name UiOverlay
extends RefCounted
## Opens a modal overlay above a screen: the content below cannot take focus or clicks
## until the overlay closes, then focus returns to where it was.

const META_FOCUS: StringName = &"overlay_restore_focus"
const META_BLOCKED: StringName = &"overlay_blocked"
## An overlay with this mark is hidden when it closes instead of freed, to open again at once.
const META_KEPT: StringName = &"overlay_kept"


## blocked is the content to lock, overlay is added to parent (a sibling of blocked).
static func open(blocked: Control, overlay: Control, parent: Node) -> void:
	var viewport: Viewport = blocked.get_viewport()
	var focused: Control = viewport.gui_get_focus_owner() if viewport != null else null
	overlay.set_meta(META_FOCUS, focused)
	overlay.set_meta(META_BLOCKED, blocked)
	blocked.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	var began: int = Time.get_ticks_usec()
	if overlay.get_parent() == null:
		parent.add_child(overlay)
	else:
		overlay.move_to_front()
	FrameWatch.span("page %s built" % overlay.name, began)


static func close(overlay: Control) -> void:
	var blocked: Control = overlay.get_meta(META_BLOCKED, null)
	if is_instance_valid(blocked):
		blocked.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	# What had the focus may be gone by now: one overlay can follow another.
	var before: Variant = overlay.get_meta(META_FOCUS, null)
	if overlay.has_meta(META_KEPT):
		overlay.hide()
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
