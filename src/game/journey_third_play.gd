class_name JourneyThirdPlay
extends RefCounted
## What moves where a place wants a third thing: dripping water and sacks, and the ball that rolls.
## Static functions that draw on JourneyThings.

const CELL: float = 16.0
const LINE: Color = JourneySecondPlay.LINE
const DANGER: Color = JourneySecondPlay.DANGER
const WATER: Color = JourneyHallPlay.WATER


static func draw_drip(on: JourneyThings, second: SecondDrip, way: Journey, tint: Color) -> void:
	var corner: Vector2 = Vector2(way.places[second.number])
	for rack: int in SecondDrip.RACKS.size():
		var spot: Vector2 = on.middle(corner + Vector2(SecondDrip.RACKS[rack]))
		on.draw_line(spot - Vector2(0, 28), spot - Vector2(0, 8), PixelCanvas.OUTLINE, 2.8)
		on.draw_line(spot - Vector2(0, 28), spot - Vector2(0, 8), HeartLandmarkArt.IRON[3], 1.4)
		if second.held < 0:
			LampGlow.draw(on, spot, 20.0, Color(LINE, 0.35))
		var large: float = 0.62 + 0.13 * float(rack)
		_sack(on, spot, large, SecondDrip.WEIGHTS[rack], tint)
	if second.held >= 0:
		var hand: Vector2 = on.place.view.miner_position() * CELL + Vector2(0.0, 15.0)
		var weight: int = SecondDrip.WEIGHTS[second.held]
		_sack(on, hand, 0.62 + 0.13 * float(second.held), weight, Color.WHITE)
	var x: float = (float(Journey.SHAFT - 6) + 0.5) * CELL
	var top: float = (corner.y + 1.0) * CELL
	var foot: float = (float(way.area(second.number).end.y) - 1.4) * CELL
	var wild: bool = second.is_gushing()
	for drop: int in 16 if wild else 5:
		var share: float = fposmod(on.clock() * 1.3 + float(drop) * 0.231, 1.0)
		var off: float = sin(float(drop) * 4.1) * (3.0 if wild else 0.6)
		var spot: Vector2 = Vector2(x + off, lerpf(top, foot, share * share))
		PixelSign.disc(on, spot, 1.8 if wild else 1.2, Color(WATER, 0.9))
	if wild:
		LampGlow.draw(on, Vector2(x, foot), 30.0, Color(DANGER, 0.4))


static func _sack(on: JourneyThings, spot: Vector2, large: float, dots: int, tint: Color) -> void:
	on.draw_set_transform(spot, 0.0, Vector2.ONE * large)
	JourneySecondPlay.thing(on, JourneySecondArt.Piece.SACK, Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)
	# As many marks as it weighs.
	for dot: int in dots:
		var at: Vector2 = Vector2(float(dot % 4) * 3.0 - 4.5, 3.0 + float(dot / 4) * 3.0)
		on.draw_rect(Rect2(spot + at, Vector2(1.8, 1.8)), PixelCanvas.OUTLINE)


static func draw_roller(
	on: JourneyThings, second: SecondRolling, way: JourneyPoles, tint: Color
) -> void:
	var corner: Vector2 = Vector2(way.places[second.number])
	var light: Vector2 = on.middle(corner + Vector2(float(second.light), 15.0))
	var share: float = float(second.lies) / float(SecondRolling.STAYS)
	LampGlow.draw(on, light, 34.0, Color(LINE, 0.45 + 0.4 * share))
	PixelSign.bar(on, light + Vector2(-15.0, 6.0), 30.0, 3, LINE)
	var spot: Vector2 = on.middle(corner + Vector2(second.at, 14.7))
	var turn: float = second.at * CELL / 12.0
	on.draw_set_transform(spot, turn, Vector2.ONE)
	JourneySecondPlay.thing(on, JourneySecondArt.Piece.ROLLER, Vector2.ZERO, tint)
	on.draw_set_transform(spot, 0.0, Vector2.ONE * 0.62)
	var sign: int = JourneySecondArt.Piece.BALL_RED
	if second.pole > 0:
		sign = JourneySecondArt.Piece.BALL_BLUE
	JourneySecondPlay.thing(on, sign, Vector2.ZERO, Color.WHITE)
	on.draw_set_transform(Vector2.ZERO)
	if share > 0.0:
		JourneySecondPlay.ring(on, spot, 17.0, share, LINE)
	if not second.is_near(on.place.sim, way):
		return
	var miner: Vector2 = on.place.view.miner_position() * CELL
	var push: float = second.gains(miner.x / CELL - 0.5 - corner.x - second.at, way.pole)
	if absf(push) < 0.5:
		return
	# The harder it is pushed, the longer the arrow, by whole pixels.
	var long: int = 6 + roundi(absf(push) * 2.8)
	var reach: float = 20.0 + float(long + PixelSign.HEAD) * PixelSign.ART
	var way_out: PixelSign.Way = PixelSign.Way.RIGHT if push > 0.0 else PixelSign.Way.LEFT
	PixelSign.arrow(on, spot + Vector2(signf(push) * reach, 0.0), way_out, long, LINE)
