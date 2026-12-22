class_name LiftDoors
extends Control
## The change of a scene: the two halves of the cage door meet, the scene is swapped behind
## them and they open again. With reduced motion it is a plain fade.

const RAIL: float = 14.0

## 0 open, 1 shut.
var closed: float = 0.0:
	set(value):
		closed = value
		visible = value > 0.0
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _draw() -> void:
	if Juice.reduced_motion:
		draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.BACKGROUND_DEEP, closed))
		return
	var half: float = ceilf(size.y * 0.5)
	var gone: float = (1.0 - closed) * (half + RAIL)
	_draw_half(Rect2(0.0, -gone, size.x, half), true)
	_draw_half(Rect2(0.0, size.y - half + gone, size.x, half), false)


## Boards behind an iron rail with warning stripes where the halves meet.
func _draw_half(box: Rect2, upper: bool) -> void:
	draw_rect(box, Palette.BACKGROUND_DEEP)
	draw_style_box(MaterialBox.create(MaterialBox.Kind.PLATE, 0.0, 0.0), box)
	var y: float = box.end.y - RAIL if upper else box.position.y
	draw_rect(Rect2(0.0, y, size.x, RAIL), Color("17120f"))
	var x: float = -RAIL
	while x < size.x:
		var stripe: PackedVector2Array = [
			Vector2(x, y + RAIL),
			Vector2(x + RAIL, y),
			Vector2(x + RAIL * 2.2, y),
			Vector2(x + RAIL * 1.2, y + RAIL)
		]
		draw_colored_polygon(stripe, Color("b87a1e"))
		x += RAIL * 2.6
