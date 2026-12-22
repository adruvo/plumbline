class_name HandScale
extends Container
## Holds one control and draws it larger on a phone, for things that are read at a glance while
## both thumbs are busy: the instruments, the money, a tip. On a desktop nothing is wrapped.
##
##   HandScale.add(parent, control, 1.5)   adds the control, on a phone inside a HandScale

var zoom: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Adds the control to the parent. The size flags of the control move to what is added.
static func add(parent: Control, control: Control, times: float) -> void:
	if not Mobile.is_phone():
		parent.add_child(control)
		return
	var box: HandScale = HandScale.new()
	box.zoom = times
	box.size_flags_horizontal = control.size_flags_horizontal
	box.size_flags_vertical = control.size_flags_vertical
	box.add_child(control)
	box.visible = control.visible
	control.visibility_changed.connect(box._follow.bind(control))
	parent.add_child(box)


func _get_minimum_size() -> Vector2:
	var need: Vector2 = Vector2.ZERO
	for child: Node in get_children():
		if child is Control and (child as Control).visible:
			need = need.max((child as Control).get_combined_minimum_size() * zoom)
	return need


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	for child: Node in get_children():
		if child is Control:
			var control: Control = child
			fit_child_in_rect(control, Rect2(Vector2.ZERO, size / zoom))
			control.scale = Vector2(zoom, zoom)


## An empty box would still take its place in a column.
func _follow(control: Control) -> void:
	if control.visible != visible and control.get_parent() == self:
		visible = control.visible
