class_name JourneyFifthPlay
extends RefCounted
## What the gulfs and the Clock ask for once they are broken open: lamps to turn round at, a lantern
## to swing in step with, the iron ball to bring to rest, and gongs that count on one side only.
## Static functions that draw on JourneyThings.

const CELL: float = 16.0
const LINE: Color = JourneySecondPlay.LINE
const DANGER: Color = JourneySecondPlay.DANGER
## Rows over his feet at which a lamp hangs beside his own.
const HEAD: float = 0.2


static func draw(on: JourneyThings, second: JourneySecond, tint: Color) -> void:
	var way: JourneySwing = on.place.sim.journey as JourneySwing
	match second.kind():
		JourneySecond.Kind.LAMPS:
			_draw_lamps(on, second as SecondLamps, way, tint)
		JourneySecond.Kind.IN_STEP:
			_draw_lantern(on, second as SecondInStep, way, tint)
		JourneySecond.Kind.CALM:
			_draw_calm(on, second as SecondCalm, way)
		JourneySecond.Kind.ONE_SIDE:
			_draw_sides(on, second as SecondOneSide, way)


static func _spot(way: JourneySwing, number: int, aside: float, row: float) -> Vector2:
	return Vector2(float(Journey.SHAFT) + 0.5 + aside, float(way.places[number].y) + row) * CELL


static func _hang(on: JourneyThings, from: Vector2, spot: Vector2, lit: bool, tint: Color) -> void:
	on.draw_line(from, spot, PixelCanvas.OUTLINE, 3.0)
	on.draw_line(from, spot, Color(HeartLandmarkArt.IRON[4] * tint, 1.0), 1.2)
	var piece: int = JourneySecondArt.Piece.LAMP_LIT if lit else JourneySecondArt.Piece.LAMP
	JourneySecondPlay.thing(on, piece, spot + Vector2(0.0, 7.0), Color.WHITE if lit else tint)


## All of them hang there; the one he has to turn round at has a ring, and those that burn stand
## in a row under the mouth of the gulf.
static func _draw_lamps(
	on: JourneyThings, second: SecondLamps, way: JourneySwing, tint: Color
) -> void:
	for side: int in [-1, 1]:
		for place: int in SecondLamps.PLACES.size():
			var aside: float = SecondLamps.PLACES[place] * float(side)
			var next: bool = side == second.side and place == second.place
			var spot: Vector2 = _spot(
				way, second.number, aside, float(SecondLamps.ROW) + HEAD - 1.0
			)
			if next:
				LampGlow.draw(on, spot + Vector2(0.0, 7.0), 34.0, Color(LINE, 0.7))
				var foot: Vector2 = spot + Vector2(0.0, CELL * 1.9)
				PixelSign.dashes(on, spot + Vector2(0.0, 18.0), foot, LINE)
				PixelSign.ring(on, spot + Vector2(0.0, 7.0), 13.0, 1.0, LINE)
			var top: Vector2 = Vector2(spot.x, (float(way.places[second.number].y) + 1.0) * CELL)
			_hang(on, top, spot, next, tint)


## The lantern on its chain, and round it how long he is in step with it.
static func _draw_lantern(
	on: JourneyThings, second: SecondInStep, way: JourneySwing, tint: Color
) -> void:
	var aside: float = second.lantern_at()
	var long: float = float(second.length())
	var row: float = sqrt(long * long - aside * aside) + HEAD
	var hook: Vector2 = _spot(way, second.number, 0.0, 0.0)
	var spot: Vector2 = _spot(way, second.number, aside, row)
	var near: bool = second.held > 0
	LampGlow.draw(on, spot + Vector2(0.0, 7.0), 46.0 if near else 34.0, Color(LINE, 0.6))
	_hang(on, hook, spot, true, tint)
	var share: float = float(second.held) / float(SecondInStep.HOLDS)
	PixelSign.ring(on, spot + Vector2(0.0, 7.0), 15.0, share, LINE)


## The ball glows red as long as it swings, and a ring fills up while it is at rest.
static func _draw_calm(on: JourneyThings, second: SecondCalm, way: JourneySwing) -> void:
	var spot: Vector2 = _spot(way, second.number, way.bob.at, way.bob.row + 0.5)
	var wild: float = clampf((SecondCalm.wide(way.bob) - SecondCalm.RESTS) / 2.5, 0.0, 1.0)
	LampGlow.draw(on, spot, 44.0, Color(LINE.lerp(DANGER, wild), 0.5))
	var share: float = float(second.rests) / float(SecondCalm.STAYS)
	PixelSign.ring(on, spot, 24.0, share, LINE)
	for side: float in [-1.0, 1.0]:
		var mark: Vector2 = _spot(
			way, second.number, side * (SecondCalm.RESTS + JourneyBob.RADIUS), way.bob.row - 0.7
		)
		PixelSign.dashes(on, mark, mark + Vector2(0.0, CELL * 2.4), LINE)


## The gongs of the side that counts are bright, those under the pendulum are red.
static func _draw_sides(on: JourneyThings, second: SecondOneSide, way: JourneySwing) -> void:
	var counts: int = second.side(way)
	var row: float = float(SecondOneSide.ROW) + 1.0
	for side: int in [-1, 1]:
		var spot: Vector2 = _spot(way, second.number, float(side) * SecondOneSide.WALL, row)
		if counts == 0:
			LampGlow.draw(on, spot, 30.0, Color(LINE, 0.25))
		elif side == counts:
			LampGlow.draw(on, spot, 54.0, Color(LINE, 0.8))
			PixelSign.ring(on, spot, 18.0, 1.0, LINE)
		else:
			LampGlow.draw(on, spot, 40.0, Color(DANGER, 0.7))
			PixelSign.ring(on, spot, 18.0, 1.0, DANGER)
