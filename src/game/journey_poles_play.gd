class_name JourneyPolesPlay
extends RefCounted
## What moves in the lanes and in the crane hall of the Iron mine. Static functions that draw on
## JourneyThings.

const CELL: float = 16.0
const BLUE: Color = Color(0.45, 0.75, 1.0)
const RED: Color = Color(1.0, 0.45, 0.38)
const LINE: Color = Color(1.0, 0.88, 0.55)
## Rows from the roof of the hall to the rail, and to the magnet when it is up and when it is down.
const RAIL: float = 1.2
const UP: float = 3.6
const DOWN: float = 9.6


static func draw(on: JourneyThings, way: JourneyPoles, number: int) -> void:
	var tint: Color = on.place.light_of(number)
	if way.is_hall(number):
		_draw_hall(on, way, tint)
		return
	for lane: int in JourneyPoles.PLATES[number].size():
		_draw_lane(on, way, number, lane, tint)
	for cell: Vector2i in way.clamps(number):
		_draw_clamp(on, way, cell, tint)
	for cell: Vector2i in way.marked(number, "k"):
		var over: bool = JourneyLanes.is_over(way, cell, number)
		var spot: Vector2 = on.middle(Vector2(cell)) + Vector2(0.0, -3.0 if over else 3.0)
		LampGlow.draw(on, spot, 28.0, Color(LINE, 0.35))
		on.draw_set_transform(spot, 0.0 if over else PI)
		on.picture(JourneyPolesArt.ANVIL, Vector2.ZERO, tint)
		on.draw_set_transform(Vector2.ZERO)
	on.draw_door(number, JourneyPolesArt.HATCH, tint)
	if way.place_at(on.place.sim.cell) == number and not way.is_done(number):
		_draw_pole(on, way)


static func _draw_lane(
	on: JourneyThings, way: JourneyPoles, number: int, lane: int, tint: Color
) -> void:
	var cells: Array[Vector2i] = way.marked(number, JourneyPoles.LANES[lane])
	var first: Vector2i = cells[0]
	var rows: int = cells.size() / 3
	var blue: bool = way.plate(number, lane) > 0
	var piece: int = JourneyPolesArt.BLUE if blue else JourneyPolesArt.RED
	var color: Color = BLUE if blue else RED
	for row: int in rows:
		for side: int in [-1, 3]:
			var spot: Vector2 = on.middle(Vector2(first) + Vector2(float(side), float(row)))
			on.picture(piece, spot, tint)
	if way.is_done(number):
		return
	# Where it would take him with the pole he has.
	var down: float = float(way.way_of(number, lane))
	var middle: float = (float(first.x) + 1.5) * CELL
	var goes: PixelSign.Way = PixelSign.Way.DOWN if down > 0.0 else PixelSign.Way.UP
	for mark: int in 4:
		var share: float = fposmod(float(mark) * 0.25 + on.clock() * 0.22 * down, 1.0)
		var y: float = (float(first.y) + share * float(rows)) * CELL
		PixelSign.wings(on, Vector2(middle, y), goes, Color(color, sin(share * PI) * 0.9))


static func _draw_clamp(on: JourneyThings, way: JourneyPoles, cell: Vector2i, tint: Color) -> void:
	var open: bool = way.struck.has(MineWorld.index(cell.x, cell.y))
	var spot: Vector2 = on.middle(Vector2(cell))
	if not open:
		LampGlow.draw(on, spot, 22.0, Color(LINE, 0.5))
	on.draw_set_transform(spot, PI * 0.5 if open else 0.0)
	on.picture(JourneyPolesArt.CLAMP, Vector2.ZERO, tint.darkened(0.5) if open else tint)
	on.draw_set_transform(Vector2.ZERO)


## The sign of his own pole, round him.
static func _draw_pole(on: JourneyThings, way: JourneyPoles) -> void:
	var spot: Vector2 = on.place.view.miner_position() * CELL
	var color: Color = BLUE if way.pole > 0 else RED
	LampGlow.draw(on, spot, 30.0, Color(color, 0.55))
	var over: Vector2 = spot + Vector2(0.0, -17.0)
	PixelSign.disc(on, over, 5.6, PixelCanvas.OUTLINE)
	if way.pole > 0:
		PixelSign.ring(on, over, 3.4, 1.0, color)
	else:
		PixelSign.small(on, PixelSign.Kind.PLUS, over, color)


static func _draw_hall(on: JourneyThings, way: JourneyPoles, tint: Color) -> void:
	var area: Rect2i = way.area(way.count() - 1)
	var crane: JourneyCrane = way.crane
	var middle: float = (float(Journey.SHAFT) + 0.5) * CELL
	var top: float = float(area.position.y) * CELL
	var foot: float = float(area.end.y - 1) * CELL
	var rail: float = top + RAIL * CELL
	on.draw_rect(Rect2(middle - 10.6 * CELL, rail - 5.0, 21.2 * CELL, 6.0), PixelCanvas.OUTLINE)
	on.draw_rect(
		Rect2(middle - 10.6 * CELL, rail - 4.0, 21.2 * CELL, 3.0), HeartLandmarkArt.IRON[3] * tint
	)
	on.draw_door(way.count() - 1, JourneyPolesArt.HATCH, tint)
	for plate: int in crane.left:
		var at: Vector2 = Vector2(middle, foot - 7.0 - 14.0 * float(plate))
		on.picture(JourneyPolesArt.PLATE, at, tint)
	var gone: int = (
		JourneyCrane.PLATES - crane.left - (1 if crane.load == JourneyCrane.Load.PLATE else 0)
	)
	for plate: int in gone:
		var side: float = 1.0 if plate % 2 == 0 else -1.0
		var x: float = middle + side * JourneyCrane.BAY * CELL
		on.picture(JourneyPolesArt.PLATE, Vector2(x, foot - 7.0 - 14.0 * float(plate / 2)), tint)
	var cabin: Vector2 = on.middle(Vector2(way.marked(way.count() - 1, "q")[0]))
	if not way.is_done(way.count() - 1) or crane.load == JourneyCrane.Load.HEART:
		LampGlow.draw(on, cabin, 34.0, Color(LINE, 0.45))
	on.picture(JourneyPolesArt.CABIN, cabin, tint)
	_draw_crane(on, crane, Vector2(middle + crane.at * CELL, rail), top, tint)


static func _draw_crane(
	on: JourneyThings, crane: JourneyCrane, from: Vector2, top: float, tint: Color
) -> void:
	var half: float = float(JourneyCrane.LOWERS) * 0.5
	var low: float = 1.0 - absf(float(crane.lowers) - half) / half if crane.lowers > 0 else 0.0
	var magnet: Vector2 = Vector2(from.x, top + lerpf(UP, DOWN, smoothstep(0.0, 1.0, low)) * CELL)
	for side: float in [-1.0, 1.0]:
		var line: Vector2 = Vector2(side * 9.0, 0.0)
		on.draw_line(from + line, magnet + line, PixelCanvas.OUTLINE, 2.8)
		on.draw_line(from + line, magnet + line, HeartLandmarkArt.IRON[3] * tint, 1.3)
	on.picture(JourneyPolesArt.TROLLEY, from, tint)
	if absf(crane.at) < JourneyCrane.NEAR and crane.lowers == 0:
		LampGlow.draw(on, magnet, 30.0, Color(LINE, 0.4))
	match crane.load:
		JourneyCrane.Load.PLATE:
			on.picture(JourneyPolesArt.PLATE, magnet + Vector2(0.0, 23.0), tint)
		JourneyCrane.Load.HEART:
			HeartPlay.draw_loose(on, magnet + Vector2(0.0, 26.0))
	on.picture(JourneyPolesArt.MAGNET, magnet, tint)
