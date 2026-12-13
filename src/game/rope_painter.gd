class_name RopePainter
extends RefCounted
## Draws a cable along a line, each type in its own way. Used by the mine and by the cards
## on the cable screen. Static, the caller owns the canvas.


static func paint(
	on: CanvasItem,
	cable: int,
	points: PackedVector2Array,
	colors: PackedColorArray,
	strain: float = 0.0
) -> void:
	match cable:
		CableTable.SPRING:
			_coils(on, points, colors, strain)
		CableTable.CHAIN:
			_links(on, points, colors)
		_:
			_twist(on, points, colors)


## Twist marks so it reads as rope, not as a laser.
static func _twist(on: CanvasItem, points: PackedVector2Array, colors: PackedColorArray) -> void:
	on.draw_polyline(points, Color(0.02, 0.02, 0.03, 0.8), 2.3, true)
	on.draw_polyline_colors(points, colors, 1.15, true)
	for at: int in range(1, points.size() - 1, 2):
		var mark: Color = colors[at].lightened(0.35)
		mark.a = 0.55
		on.draw_circle(points[at], 0.55, mark)


## A wound spring: tight waves that flatten as it stretches.
static func _coils(
	on: CanvasItem, points: PackedVector2Array, colors: PackedColorArray, strain: float
) -> void:
	var waves: PackedVector2Array = PackedVector2Array()
	var shades: PackedColorArray = PackedColorArray()
	var swing: float = lerpf(1.6, 0.5, strain)
	for at: int in points.size() - 1:
		var from: Vector2 = points[at]
		var to: Vector2 = points[at + 1]
		var side: Vector2 = (to - from).orthogonal().normalized() * swing
		for half: int in 4:
			waves.append(from.lerp(to, float(half) / 4.0) + side * (1.0 if half % 2 == 0 else -1.0))
			shades.append(colors[at])
	waves.append(points[points.size() - 1])
	shades.append(colors[colors.size() - 1])
	on.draw_polyline(waves, Color(0.02, 0.02, 0.03, 0.8), 2.0, true)
	on.draw_polyline_colors(waves, shades, 1.0, true)


## Links, seen from the front and from the side in turn.
static func _links(on: CanvasItem, points: PackedVector2Array, colors: PackedColorArray) -> void:
	on.draw_polyline(points, Color(0.02, 0.02, 0.03, 0.85), 3.4, true)
	for at: int in points.size() - 1:
		var from: Vector2 = points[at]
		var to: Vector2 = points[at + 1]
		var color: Color = colors[at]
		on.draw_line(from, to, color.darkened(0.45), 1.0, true)
		var count: int = maxi(int(from.distance_to(to) / 3.0), 1)
		for link: int in count:
			var a: Vector2 = from.lerp(to, (float(link) + 0.12) / float(count))
			var b: Vector2 = from.lerp(to, (float(link) + 0.88) / float(count))
			var wide: bool = (at + link) % 2 == 0
			on.draw_line(a, b, color if wide else color.lightened(0.25), 2.3 if wide else 1.1)
