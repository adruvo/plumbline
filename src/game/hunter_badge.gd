class_name HunterBadge
extends RefCounted
## A beast that is at the cable where the camera does not look has a small plate at the edge of the
## screen: its head in it, its light round it and a tip that points to it. Static functions.

const ART: float = MinerPainter.ART
const HALF: float = 11.0
## Units of the mine between its middle and that of anything else that can be read there.
const APART: float = 34.0
## Art pixels the plate takes, for the place it gets beside the panels.
const ROOM: Vector2 = Vector2(32.0, 32.0)
## Pixels of the screen that its middle has to be inside to count as seen.
const SEEN: float = 14.0
## The part of its picture that is shown: the head, by kind.
const SIDE: Vector2 = Vector2(36.0, 30.0)
const HEADS: PackedVector2Array = [
	Vector2(26, 10), Vector2(24, 4), Vector2(26, 6), Vector2(13, 0), Vector2(23, 6)
]
const PLATE: Color = Color("14202a")
const HOLDS: Color = Color("ffe38a")


## Nothing hides this place: it is on the screen and under no panel.
static func is_seen(screen: Rect2, panels: Array[Rect2], point: Vector2) -> bool:
	for panel: Rect2 in panels:
		if panel.has_point(point):
			return false
	return screen.grow(-SEEN).has_point(point)


## Where the plate of something at this place stands, or the place itself while it is in view. It
## keeps clear of the panels and of others: whoever else is in the picture, and other plates.
static func stand(fx: MineFx, place: Vector2, others: PackedVector2Array) -> Vector2:
	var point: Vector2 = fx.get_global_transform_with_canvas() * place
	if is_seen(fx.get_viewport_rect(), fx.panels, point):
		return place
	var at: Vector2 = fx.on_screen(place + Vector2(0.0, HALF), ROOM) - Vector2(0.0, HALF)
	var middle: Vector2 = (
		fx.get_global_transform_with_canvas().affine_inverse()
		* (fx.get_viewport_rect().get_center())
	)
	for turn: int in others.size():
		for other: Vector2 in others:
			if at.distance_to(other) < APART:
				# Past it along the edge, on the side that is nearer to the middle.
				var way: float = signf(middle.x - other.x)
				at.x = other.x + (1.0 if way == 0.0 else way) * APART
	return at


static func draw(on: CanvasItem, at: Vector2, beast: MineHunter, place: Vector2) -> void:
	var glow: Color = HunterArt.GLOW[beast.kind - 1]
	var holds: bool = beast.mood == MineHunter.Mood.HOLD
	var way: Vector2 = (place - at).normalized()
	var side: Vector2 = way.orthogonal()
	LampGlow.draw(on, at, HALF * 2.4, Color(glow, 0.5))
	var tip: PackedVector2Array = [
		at + way * (HALF + 6.0),
		at + way * HALF * 0.7 + side * 6.0,
		at + way * HALF * 0.7 - side * 6.0
	]
	on.draw_colored_polygon(tip, glow)
	on.draw_circle(at, HALF + 1.5, PixelCanvas.OUTLINE)
	on.draw_circle(at, HALF, PLATE)
	var frame: int = HunterArt.STRIKE if holds else 0
	var box: Rect2 = Rect2(at - SIDE * ART * 0.5, SIDE * ART)
	var head: Rect2 = Rect2(HEADS[beast.kind - 1], SIDE)
	on.draw_texture_rect_region(HunterArt.picture(beast.kind, frame), box, head)
	on.draw_arc(at, HALF - 0.25, 0.0, TAU, 40, HOLDS if holds else glow, 1.5)
