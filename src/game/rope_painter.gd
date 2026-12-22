class_name RopePainter
extends RefCounted
## Draws a cable along a line, each type in its own way. Used by the mine and by the cards
## on the cable screen. Static, the caller owns the canvas. state is how far a spring line
## is stretched, or how worn a hemp rope is. flow: how far the rope has run off the drum, in
## steps of the line, so its marks travel with it.


static func paint(
	on: CanvasItem,
	cable: int,
	points: PackedVector2Array,
	colors: PackedColorArray,
	state: float = 0.0,
	flow: float = 0.0
) -> void:
	match cable:
		CableTable.SPRING:
			_coils(on, points, colors, state)
		CableTable.CHAIN:
			_links(on, points, colors)
		CableTable.HEMP:
			_strands(on, points, colors, state)
		CableTable.ROOT:
			_vine(on, points, colors)
		CableTable.GLASS:
			_glass(on, points, colors, state)
		_:
			_twist(on, points, colors, flow)


## A living root: two stems that cross each other, with a leaf here and there.
static func _vine(on: CanvasItem, points: PackedVector2Array, colors: PackedColorArray) -> void:
	on.draw_polyline(points, Color(0.03, 0.03, 0.02, 0.85), 3.0, true)
	var left: PackedVector2Array = PackedVector2Array()
	var right: PackedVector2Array = PackedVector2Array()
	for at: int in points.size() - 1:
		var along: Vector2 = points[at + 1] - points[at]
		var side: Vector2 = along.orthogonal().normalized() * 0.85
		var flip: float = 1.0 if at % 2 == 0 else -1.0
		left.append(points[at] + side * flip)
		right.append(points[at] - side * flip)
	left.append(points[points.size() - 1])
	right.append(points[points.size() - 1])
	if left.size() < 2:
		return
	on.draw_polyline(right, colors[0].darkened(0.5).lerp(Color("6b4a26"), 0.5), 1.1, true)
	on.draw_polyline(left, colors[0], 1.1, true)
	for at: int in range(1, points.size() - 1, 3):
		var side: Vector2 = (points[at + 1] - points[at]).orthogonal().normalized()
		var lean: float = 1.0 if at % 2 == 0 else -1.0
		var tip: Vector2 = points[at] + side * lean * 3.0
		on.draw_line(points[at], tip, colors[at].darkened(0.2), 0.6)
		on.draw_rect(Rect2(tip - Vector2(0.8, 0.8), Vector2(1.6, 1.6)), colors[at].lightened(0.2))


## Roots that hold a bend in the rock, grown as far as share says. way is the side the
## rock lies on.
static func roots(on: CanvasItem, at: Vector2, share: float, way: int) -> void:
	for root: int in 5:
		var angle: float = (float(root) - 2.0) * 0.42 + (0.8 if way > 0 else PI - 0.8)
		var joint: Vector2 = at + Vector2.from_angle(angle) * 3.4 * share
		var end: Vector2 = joint + Vector2.from_angle(angle + sin(float(root) * 2.1)) * 3.6 * share
		on.draw_line(at, joint, Color("8a6a3a"), 1.2)
		on.draw_line(joint, end, Color("6b4a26"), 0.8)
	on.draw_circle(at, 1.6, Color("b7d977", share))


## A lit rod of glass: a wide glow, a clear body and a white core. Cracks run along it when
## it is bent too often.
static func _glass(
	on: CanvasItem, points: PackedVector2Array, colors: PackedColorArray, stress: float
) -> void:
	on.draw_polyline(points, Color(colors[0], 0.16), 7.0, true)
	on.draw_polyline(points, Color(0.03, 0.06, 0.1, 0.75), 2.7, true)
	on.draw_polyline_colors(points, colors, 1.7, true)
	on.draw_polyline(points, Color(1.0, 1.0, 1.0, 0.75), 0.5, true)
	if stress <= 0.05:
		return
	for at: int in range(1, points.size() - 1):
		if float((at * 37) % 10) / 10.0 >= stress:
			continue
		var side: Vector2 = (points[at + 1] - points[at]).normalized().rotated(0.9) * 2.2
		on.draw_line(points[at] - side, points[at] + side, Color("ff6a5a"), 0.6)


## Twist marks so it reads as rope, not as a laser.
static func _twist(
	on: CanvasItem, points: PackedVector2Array, colors: PackedColorArray, flow: float
) -> void:
	on.draw_polyline(points, Color(0.02, 0.02, 0.03, 0.8), 2.3, true)
	on.draw_polyline_colors(points, colors, 1.15, true)
	var shift: float = fposmod(flow, 1.0)
	var lay: PackedVector2Array = PackedVector2Array()
	var tones: PackedColorArray = PackedColorArray()
	for at: int in points.size() - 1:
		# Slanted strands of the lay: a dark and a light one, square on the pixel grid.
		var along: Vector2 = points[at + 1] - points[at]
		var spot: Vector2 = points[at] + along * shift
		var lean: Vector2 = (along.normalized() + along.orthogonal().normalized()) * 0.6
		lay.append(spot - lean)
		lay.append(spot + lean)
		tones.append(colors[at].lightened(0.45))
		var dark: Vector2 = points[at] + along * fposmod(shift + 0.5, 1.0)
		lay.append(dark - lean)
		lay.append(dark + lean)
		tones.append(colors[at].darkened(0.45))
	if not tones.is_empty():
		on.draw_multiline_colors(lay, tones, 0.6)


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


## Thick laid rope: slanted strands all along, loose threads where it wears out.
static func _strands(
	on: CanvasItem, points: PackedVector2Array, colors: PackedColorArray, wear: float
) -> void:
	on.draw_polyline(points, Color(0.04, 0.025, 0.02, 0.85), 3.3, true)
	on.draw_polyline_colors(points, colors, lerpf(2.1, 1.3, wear), true)
	for at: int in points.size() - 1:
		var from: Vector2 = points[at]
		var to: Vector2 = points[at + 1]
		var along: Vector2 = (to - from).normalized()
		var side: Vector2 = along.orthogonal()
		var count: int = maxi(int(from.distance_to(to) / 2.6), 1)
		var groove: Color = colors[at].darkened(0.5)
		for strand: int in count:
			var middle: Vector2 = from.lerp(to, (float(strand) + 0.5) / float(count))
			on.draw_line(middle - side - along * 0.7, middle + side + along * 0.7, groove, 0.5)
		if wear > 0.25 and (at * 7) % 5 < int(wear * 5.0):
			var lean: float = 1.0 if at % 2 == 0 else -1.0
			on.draw_line(to, to + side * lean * 3.2 + along * 1.6, colors[at].lightened(0.2), 0.5)
