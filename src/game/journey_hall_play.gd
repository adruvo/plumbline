class_name JourneyHallPlay
extends RefCounted
## What moves in the second half of the last halls: weights and small scales, water that breaks in,
## and iron that comes down. Static functions that draw on JourneyThings.

const CELL: float = 16.0
const LINE: Color = JourneySecondPlay.LINE
const DANGER: Color = JourneySecondPlay.DANGER
const WATER: Color = Color(0.6, 0.92, 1.0)


static func draw(on: JourneyThings, second: JourneySecond, tint: Color) -> void:
	var way: Journey = on.place.sim.journey
	match second.kind():
		JourneySecond.Kind.ODD_ONE:
			_draw_weights(on, second as SecondOddOne, way, tint)
		JourneySecond.Kind.FLOOD:
			_draw_flood(on, second as SecondFlood, way as JourneyLocks)
		JourneySecond.Kind.INGOTS:
			_draw_ingot(on, second as SecondIngots, way, tint)


static func _draw_weights(
	on: JourneyThings, second: SecondOddOne, way: Journey, tint: Color
) -> void:
	var corner: Vector2 = Vector2(way.places[second.number])
	var piece: int = JourneySecondArt.Piece.WEIGHT
	for one: int in SecondOddOne.MANY:
		var hook: Vector2 = on.middle(corner + Vector2(SecondOddOne.SPOTS[one], SecondOddOne.ROW))
		on.draw_line(hook - Vector2(0, 26), hook - Vector2(0, 6), PixelCanvas.OUTLINE, 2.8)
		on.draw_line(hook - Vector2(0, 26), hook - Vector2(0, 6), HeartLandmarkArt.IRON[3], 1.4)
		if second.lies[one] == SecondOddOne.HANGS:
			JourneySecondPlay.thing(on, piece, hook, tint)
	var lean: float = clampf(float(second.apart()) * 0.14, -0.3, 0.3)
	var pin: Vector2 = on.middle(corner + Vector2(13.0, 3.0))
	var arm: Vector2 = Vector2(32.0, 0.0).rotated(-lean)
	on.draw_line(Vector2(pin.x, corner.y * CELL + CELL), pin, PixelCanvas.OUTLINE, 5.0)
	on.draw_line(pin - arm, pin + arm, PixelCanvas.OUTLINE, 6.0)
	on.draw_line(pin - arm, pin + arm, HeartLandmarkArt.BRASS[3] * tint, 3.4)
	on.draw_circle(pin, 4.0, HeartLandmarkArt.BRASS[4] * tint)
	for pan: int in 2:
		var end: Vector2 = pin - arm if pan == 0 else pin + arm
		var spot: Vector2 = Vector2(on.middle(corner + Vector2(SecondOddOne.PANS[pan])).x, end.y)
		JourneySecondPlay.thing(
			on, JourneySecondArt.Piece.SMALL_PAN, spot + Vector2(0.0, 17.0), tint
		)
		var many: int = second.lies.count(pan)
		for at: int in many:
			var off: float = (float(at) - float(many - 1) * 0.5) * 9.0
			JourneySecondPlay.thing(on, piece, spot + Vector2(off, 18.0), tint)
	if second.held < 0:
		return
	var hand: Vector2 = on.place.view.miner_position() * CELL + Vector2(0.0, 14.0)
	JourneySecondPlay.thing(on, piece, hand, Color.WHITE)
	var hatch: Vector2 = on.middle(corner + Vector2(SecondOddOne.SHAFT_AT))
	LampGlow.draw(on, hatch, 34.0, Color(DANGER, 0.4))
	JourneySecondPlay.ring(on, hatch, 13.0, 1.0, Color(DANGER, 0.7))


static func _draw_flood(on: JourneyThings, second: SecondFlood, way: JourneyLocks) -> void:
	var corner: Vector2 = Vector2(way.places[second.number])
	for lock: int in SecondFlood.LOCKS:
		var tub: int = JourneyLocks.LOCKS + lock
		var share: float = way.levels[tub] / JourneyLocks.full(tub)
		var wild: bool = lock == second.burst()
		var from: Vector2 = (corner + Vector2(16.6, float(lock) * 6.0 + 3.4)) * CELL
		var foot: float = JourneyLocksPlay.water_line(way, tub)
		for drop: int in 14 if wild else 7:
			var at: float = fposmod(on.clock() * 1.5 + float(drop) * 0.137, 1.0)
			var spot: Vector2 = from + Vector2(-at * (44.0 if wild else 24.0), 0.0)
			spot.y = lerpf(from.y, maxf(foot, from.y), at * at)
			PixelSign.disc(on, spot, 1.8 if wild else 1.2, Color(WATER, 0.9 - 0.4 * at))
		var wheel: Vector2 = on.middle(Vector2(SecondFlood.wheel_of(way, lock)))
		var tone: Color = LINE.lerp(DANGER, smoothstep(0.45, 0.9, share))
		LampGlow.draw(on, wheel, 26.0 + 14.0 * share, Color(tone, 0.25 + 0.5 * share))
		JourneySecondPlay.ring(on, wheel, 15.0, share, tone)


static func _draw_ingot(on: JourneyThings, second: SecondIngots, way: Journey, tint: Color) -> void:
	if second.clock < 0:
		return
	var share: float = float(second.clock) / float(second.falls())
	var spot: Vector2 = on.middle(Vector2(second.cell_of(way)))
	var top: Vector2 = spot - Vector2(0.0, CELL * 2.6)
	var shiver: float = sin(on.clock() * 30.0) * 0.8 * share
	JourneySecondPlay.ring(on, spot, 15.0, 1.0 - share, LINE.lerp(DANGER, share))
	LampGlow.draw(on, spot, 30.0, Color(LINE, 0.4))
	var falls: float = CELL * 2.6 * smoothstep(0.93, 1.0, share)
	JourneySecondPlay.thing(on, JourneySecondArt.Piece.INGOT, top + Vector2(shiver, falls), tint)
