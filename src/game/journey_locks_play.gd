class_name JourneyLocksPlay
extends RefCounted
## What moves in the tubs of the Drowned mine: the water, wheels, buoys and the barge. Static
## functions that draw on JourneyThings.

const CELL: float = 16.0
const WATER: Color = Color(0.1, 0.5, 0.68, 0.42)
const FOAM: Color = Color(0.72, 0.96, 1.0, 0.85)
const SIGN: Color = Color(1.0, 0.88, 0.55)


static func draw(on: JourneyThings, way: JourneyLocks, number: int) -> void:
	var tint: Color = on.place.light_of(number)
	for tub: int in JourneyLocks.TUBS.size():
		if JourneyLocks.part(tub, JourneyLocks.Part.PLACE) == number:
			_draw_tub(on, way, number, tub, tint)
	for mark: String in ["1", "2"]:
		for cell: Vector2i in way.marked(number, mark):
			_draw_wheel(on, way, cell, mark == "1", tint)
	if way.is_hall(number):
		_draw_locks(on, way, tint)
	else:
		_draw_seats(on, way, number, tint)
	on.draw_door(number, JourneyLocksArt.HATCH, tint)


## Where the water stands, in pixels: between two rows while it moves.
static func water_line(way: JourneyLocks, tub: int) -> float:
	var foot: float = float(
		(
			way.places[JourneyLocks.part(tub, JourneyLocks.Part.PLACE)].y
			+ JourneyLocks.part(tub, JourneyLocks.Part.FOOT)
		)
	)
	return (foot - way.levels[tub] + 0.4) * CELL


static func _draw_tub(
	on: JourneyThings, way: JourneyLocks, number: int, tub: int, tint: Color
) -> void:
	var left: float = (
		float(way.places[number].x + JourneyLocks.part(tub, JourneyLocks.Part.FROM)) * CELL
	)
	var right: float = (
		float(way.places[number].x + JourneyLocks.part(tub, JourneyLocks.Part.TO) + 1) * CELL
	)
	var foot: float = (
		float(way.places[number].y + JourneyLocks.part(tub, JourneyLocks.Part.FOOT) + 1) * CELL
	)
	var line: float = water_line(way, tub)
	if tub < JourneyLocks.LOCKS and not way.is_done(number):
		var at: Vector2 = Vector2((float(way.buoy_at(tub).x) + 0.5) * CELL, line)
		PixelSign.dashes(on, at, Vector2(at.x, foot), HeartLandmarkArt.IRON[4] * tint)
		on.picture(JourneyLocksArt.BUOY, at + Vector2(0.0, 1.0), tint)
	if tub == JourneyLocks.LOCKS + way.barge:
		var middle: float = (float(Journey.SHAFT) + 0.5) * CELL
		on.picture(JourneyLocksArt.BARGE, Vector2(middle, minf(line, foot - 12.0)), tint)
	if line >= foot - 1.0:
		return
	var shade: Color = Color(WATER.r * tint.r, WATER.g * tint.g, WATER.b * tint.b, WATER.a)
	var points: PackedVector2Array = PackedVector2Array()
	var top: PackedVector2Array = PackedVector2Array()
	var steps: int = int((right - left) / 4.0)
	for step: int in steps + 1:
		var x: float = lerpf(left, right, float(step) / float(steps))
		var wave: float = sin(x * 0.12 + on.clock() * 1.6) * 1.1
		top.append(Vector2(x, line + wave))
	points.append_array(top)
	points.append(Vector2(right, foot))
	points.append(Vector2(left, foot))
	on.draw_colored_polygon(points, shade)
	on.draw_polyline(top, Color(FOAM * tint, FOAM.a), 1.6)


static func _draw_wheel(
	on: JourneyThings, way: JourneyLocks, cell: Vector2i, lets_in: bool, tint: Color
) -> void:
	var side: float = -signf(float(cell.x - Journey.SHAFT))
	var spot: Vector2 = on.middle(Vector2(cell)) + Vector2(side * 5.0, 0.0)
	var here: bool = way.place_at(on.place.sim.cell) == way.place_at(cell)
	if here and not way.is_done(way.place_at(cell)):
		LampGlow.draw(on, spot, 26.0, Color(1.0, 0.8, 0.4, 0.4))
	var turned: float = on.turn_of(cell)
	on.draw_set_transform(spot, turned)
	on.picture(JourneyLocksArt.WHEEL, Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)
	# A drop and an arrow over it: in or out.
	var over: Vector2 = spot + Vector2(0.0, -17.0)
	var tip: float = -6.0 if lets_in else 6.0
	if way.place_at(cell) == 2:
		PixelSign.small(on, PixelSign.Kind.PAUSE, over, SIGN)
		_draw_hold(on, way, spot)
		return
	var goes: PixelSign.Way = PixelSign.Way.UP if lets_in else PixelSign.Way.DOWN
	PixelSign.arrow(on, over + Vector2(0.0, tip), goes, 5, SIGN)


## How long the brake still holds the tide.
static func _draw_hold(on: JourneyThings, way: JourneyLocks, spot: Vector2) -> void:
	if way.brake <= 0:
		return
	var share: float = float(way.brake) / float(JourneyLocks.HOLDS)
	PixelSign.ring(on, spot, 14.0, share, Color(FOAM, 1.0))


static func _draw_seats(on: JourneyThings, way: JourneyLocks, number: int, tint: Color) -> void:
	for seat: Vector2i in way.marked(number, "3"):
		var spot: Vector2 = on.middle(Vector2(seat))
		var side: float = -signf(float(seat.x - Journey.SHAFT))
		if way.filled.has(MineWorld.index(seat.x, seat.y)):
			on.picture(JourneyLocksArt.BUOY, spot + Vector2(side * 3.0, 0.0), tint)
			continue
		PixelSign.disc(on, spot + Vector2(side * 2.0, 0.0), 10.0, PixelCanvas.OUTLINE)
		PixelSign.ring(on, spot + Vector2(side * 2.0, 0.0), 10.0, 1.0, SIGN)
		var from: Vector2 = spot + Vector2(side * 14.0, 0.0)
		PixelSign.dashes(on, from, from + Vector2(side * 27.5, 0.0), SIGN)


static func _draw_locks(on: JourneyThings, way: JourneyLocks, tint: Color) -> void:
	for gate: int in 2:
		if way.barge > gate:
			continue
		var cells: Array[Vector2i] = way.marked(3, str(5 + gate))
		on.picture(JourneyLocksArt.GATE, on.middle(Vector2(cells[2])), tint)
