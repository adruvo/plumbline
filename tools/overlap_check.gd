class_name OverlapCheck
extends RefCounted
## Looks for words and panels of the screen that lie over each other. The tours ask it at every
## picture: an eye on hundreds of pictures misses a label that runs four pixels into another.

## Pixels two things may share: rims and shadows touch.
const TOUCH: float = 4.0
## Fainter than this a thing is on its way in or out.
const FAINT: float = 0.35

var _told: Dictionary[String, bool] = {}


## What lies over what in this tree now, each pair told once in a tour.
func look(root: Node) -> PackedStringArray:
	var parts: Array[Control] = []
	_collect(root, 1.0, parts)
	var found: PackedStringArray = PackedStringArray()
	for first: int in parts.size():
		for second: int in range(first + 1, parts.size()):
			var one: Control = parts[first]
			var other: Control = parts[second]
			if one.is_ancestor_of(other) or other.is_ancestor_of(one):
				continue
			if one.get_parent() == other.get_parent():
				continue
			var shared: Rect2 = room_of(one).intersection(room_of(other))
			if shared.size.x <= TOUCH or shared.size.y <= TOUCH:
				continue
			var pair: String = "%s over %s" % [_name(other), _name(one)]
			if not _told.has(pair):
				_told[pair] = true
				found.append("%s, %s" % [pair, shared])
	return found


## Everything that is read, on the topmost layer with something on it that fills the screen.
func _collect(node: Node, alpha: float, parts: Array[Control]) -> void:
	var seen: float = alpha
	if node is CanvasLayer and not (node as CanvasLayer).visible:
		return
	if node is CanvasItem:
		var item: CanvasItem = node
		if not item.visible:
			return
		seen *= item.modulate.a * item.self_modulate.a
		if seen < FAINT:
			return
	if node is ScrollContainer:
		# What is scrolled away is cut off, not over something.
		return
	if node is ColorRect:
		var cover: ColorRect = node
		if cover.color.a > 0.3 and cover.size.x >= cover.get_viewport_rect().size.x:
			parts.clear()
	if node is Label and not (node as Label).text.is_empty():
		parts.append(node as Control)
	elif node is PanelContainer or node is HudDial or node is BaseButton:
		parts.append(node as Control)
	for child: Node in node.get_children():
		_collect(child, seen, parts)


## Where a thing is: of a label only its words.
static func room_of(part: Control) -> Rect2:
	var room: Rect2 = part.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, part.size)
	if not part is Label:
		return room
	var label: Label = part
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF or label.clip_text:
		return room
	var wide: float = minf(
		label.get_minimum_size().x * room.size.x / maxf(part.size.x, 1.0), room.size.x
	)
	match label.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			room.position.x += (room.size.x - wide) * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			room.position.x += room.size.x - wide
	room.size.x = wide
	return room


func _name(part: Control) -> String:
	if part is Label:
		return '"%s"' % (part as Label).text.left(28)
	var script: Script = part.get_script()
	var kind: String = part.get_class() if script == null else str(script.get_global_name())
	for label: Node in part.find_children("*", "Label", true, false):
		if not (label as Label).text.is_empty():
			return "%s(%s)" % [kind, (label as Label).text.left(20)]
	return "%s %s" % [kind, part.name]
