class_name JourneySecondPlay
extends RefCounted
## What moves in the second half of a place, see JourneySecond. Static functions that draw on
## JourneyThings.

const CELL: float = 16.0
const LINE: Color = Color(1.0, 0.88, 0.55)
const DANGER: Color = Color(1.0, 0.42, 0.32)
const SAND: Color = Color(0.93, 0.76, 0.44)
const AIR: Color = Color(0.75, 0.97, 1.0)


static func draw(on: JourneyThings, second: JourneySecond, tint: Color) -> void:
	var way: Journey = on.place.sim.journey
	if way is JourneyForge:
		JourneyBurningPlay.draw(on, second, tint)
		return
	if way is JourneyEar:
		JourneyLivingPlay.draw(on, second, tint)
		return
	match second.kind():
		JourneySecond.Kind.THIEVES:
			_draw_rats(on, second as SecondThieves, way, tint)
		JourneySecond.Kind.HOLES:
			_draw_sand(on, second as SecondHoles, way)
		JourneySecond.Kind.SMALL_PANS:
			_draw_small_pans(on, second as SecondSmallPans, way as JourneyScales, tint)
		JourneySecond.Kind.DIVE:
			_draw_stoppers(on, second as SecondDive, way, tint)
		JourneySecond.Kind.EEL:
			_draw_eel(on, second as SecondEel, way as JourneyLocks, tint)
		JourneySecond.Kind.TIDE_BELLS:
			_draw_bells(on, second as SecondTideBells, way as JourneyLocks, tint)
		JourneySecond.Kind.CANNON:
			_draw_cannon(on, second as SecondCannon, way, tint)
		JourneySecond.Kind.LURE:
			_draw_crab(on, second as SecondLure, way, tint)
		JourneySecond.Kind.PULSE:
			_draw_spark(on, second as SecondPulse, way as JourneyPoles)
		JourneySecond.Kind.DRIP:
			JourneyThirdPlay.draw_drip(on, second as SecondDrip, way, tint)
		JourneySecond.Kind.ROLLING:
			JourneyThirdPlay.draw_roller(on, second as SecondRolling, way as JourneyPoles, tint)
		JourneySecond.Kind.ODD_ONE, JourneySecond.Kind.FLOOD, JourneySecond.Kind.INGOTS:
			JourneyHallPlay.draw(on, second, tint)
		JourneySecond.Kind.LAMPS, JourneySecond.Kind.IN_STEP:
			JourneyFifthPlay.draw(on, second, tint)
		JourneySecond.Kind.CALM, JourneySecond.Kind.ONE_SIDE:
			JourneyFifthPlay.draw(on, second, tint)
		_:
			JourneyFourthPlay.draw(on, second, tint)


static func thing(on: JourneyThings, piece: int, spot: Vector2, tint: Color) -> void:
	on.picture(JourneyArt.second_piece(piece), spot, tint)


## A ring that fills up or runs out round something.
static func ring(on: JourneyThings, spot: Vector2, wide: float, share: float, color: Color) -> void:
	PixelSign.ring(on, spot, wide, share, color)


static func _draw_rats(on: JourneyThings, second: SecondThieves, way: Journey, tint: Color) -> void:
	for side: float in [-1.0, 1.0]:
		var x: float = (float(SecondThieves.column(way, second.number, side)) + 0.5) * CELL
		var top: float = float(way.places[second.number].y + 1) * CELL
		var iron: Color = HeartLandmarkArt.IRON[4] * tint
		PixelSign.dashes(on, Vector2(x, top), Vector2(x, top + 72.0), iron)
	for rat: Vector3 in second.rats:
		var column: float = float(SecondThieves.column(way, second.number, rat.x)) + 0.5
		var row: float = float(way.places[second.number].y) + 1.5 + rat.y
		var spot: Vector2 = Vector2(column + sin(rat.y * 9.0) * 0.08, row) * CELL
		var loaded: bool = rat.z > 0.0
		LampGlow.draw(on, spot, 24.0, Color(DANGER if loaded else LINE, 0.4))
		on.draw_set_transform(spot, PI if loaded else 0.0)
		var piece: int = JourneySecondArt.Piece.RAT_LOADED if loaded else JourneySecondArt.Piece.RAT
		thing(on, piece, Vector2.ZERO, Color.WHITE)
		on.draw_set_transform(Vector2.ZERO)


static func _draw_sand(on: JourneyThings, second: SecondHoles, way: Journey) -> void:
	var stands: int = (way as JourneyScales).pan_at(second.number, on.place.sim.cell)
	var row: float = float(way.area(second.number).end.y) - 1.0
	for side: int in [-1, 1]:
		var has: float = second.left if side < 0 else second.right
		if has <= 0.0:
			continue
		var x: float = (float(Journey.SHAFT + side * 6) + 0.5) * CELL
		if stands == side:
			LampGlow.draw(on, Vector2(x, row * CELL), 26.0, Color(LINE, 0.4))
			continue
		var fast: bool = second.fast == side
		var many: int = 12 if fast else 5
		for grain: int in many:
			var share: float = fposmod(on.clock() * 1.7 + float(grain) / float(many), 1.0)
			var off: float = sin(float(grain) * 7.3) * (2.6 if fast else 1.2)
			var spot: Vector2 = Vector2(x + off, row * CELL + share * share * 15.0)
			on.draw_rect(Rect2(spot, Vector2(1.6, 3.0)), Color(SAND, 1.0 - share * 0.6))
		if fast:
			LampGlow.draw(on, Vector2(x, row * CELL), 24.0, Color(DANGER, 0.4))
	# How far apart they are: at the end of the line it tips over.
	var middle: Vector2 = Vector2(
		(float(Journey.SHAFT) + 0.5) * CELL, (float(way.places[second.number].y) + 1.6) * CELL
	)
	var apart: float = clampf((second.right - second.left) / SecondHoles.APART, -1.0, 1.0)
	PixelSign.bar(on, middle - Vector2(41, 2), 82.0, 4, HeartLandmarkArt.IRON[2])
	PixelSign.bar(on, middle - Vector2(1, 5), 2.0, 14, LINE)
	var tone: Color = LINE.lerp(DANGER, absf(apart))
	PixelSign.disc(on, middle + Vector2(roundf(40.0 * apart), 0.0), 4.6, tone)


static func _draw_small_pans(
	on: JourneyThings, second: SecondSmallPans, way: JourneyScales, tint: Color
) -> void:
	var corner: Vector2i = way.places[second.number]
	var apart: float = float(second.weight(way, 0) - second.weight(way, 1))
	var lean: float = clampf(apart * 0.03, -0.24, 0.24)
	var pin: Vector2 = Vector2(
		(float(Journey.SHAFT) + 0.5) * CELL, float(corner.y + 1) * CELL + 4.0
	)
	var arm: Vector2 = Vector2(34.0, 0.0).rotated(-lean)
	on.draw_line(pin - arm, pin + arm, PixelCanvas.OUTLINE, 6.0)
	on.draw_line(pin - arm, pin + arm, HeartLandmarkArt.BRASS[3] * tint, 3.4)
	on.draw_circle(pin, 4.2, PixelCanvas.OUTLINE)
	on.draw_circle(pin, 2.8, HeartLandmarkArt.BRASS[4] * tint)
	for pan: int in 2:
		var end: Vector2 = pin - arm if pan == 0 else pin + arm
		var spot: Vector2 = Vector2(on.middle(Vector2(corner + SecondSmallPans.PANS[pan])).x, end.y)
		if second.held >= 0:
			LampGlow.draw(on, spot + Vector2(0.0, 20.0), 22.0, Color(LINE, 0.4))
		thing(on, JourneySecondArt.Piece.SMALL_PAN, spot + Vector2(0.0, 15.0), tint)
		_lay(on, second, way, pan, spot + Vector2(0.0, 18.0))
	var great: Vector2 = Vector2(
		(float(Journey.SHAFT + way.stone_side(on.place.sim) * 6) + 0.5) * CELL,
		(float(way.area(second.number).end.y) - 1.4) * CELL
	)
	_lay(on, second, way, -1, great)
	if second.held >= 0:
		var hand: Vector2 = on.place.view.miner_position() * CELL + Vector2(0.0, 15.0)
		on.draw_stone(hand, way.stones.weights[second.held], Color.WHITE, false)


static func _lay(
	on: JourneyThings, second: SecondSmallPans, way: JourneyScales, pan: int, spot: Vector2
) -> void:
	var many: int = second.shares.values().count(pan)
	var at: int = 0
	for stone: int in second.shares:
		if second.shares[stone] != pan or stone == second.held:
			continue
		var off: float = (float(at) - float(many - 1) * 0.5) * 11.0
		on.draw_stone(spot + Vector2(off, 0.0), way.stones.weights[stone], Color.WHITE, false)
		at += 1


static func _draw_stoppers(
	on: JourneyThings, second: SecondDive, way: Journey, tint: Color
) -> void:
	var sim: MineSim = on.place.sim
	for spot: int in SecondDive.SPOTS.size():
		var need: int = Journey.eased(sim, SecondDive.PULLS[spot])
		var share: float = float(second.pulled[spot]) / float(need)
		var at: Vector2 = on.middle(Vector2(second.spot_at(way, spot)))
		if share >= 1.0:
			# The hole he opened: the water runs out through it.
			for circle: int in 2:
				var runs: float = fposmod(on.clock() * 0.7 + float(circle) * 0.5, 1.0)
				PixelSign.wave(on, at + Vector2(0, 5), 9.0 - runs * 7.0, Color(AIR, runs * 0.8))
			continue
		LampGlow.draw(on, at, 24.0, Color(LINE, 0.4))
		thing(on, JourneySecondArt.Piece.STOPPER, at + Vector2(0.0, 3.0 - 7.0 * share), tint)
		if share > 0.0:
			ring(on, at, 14.0, share, LINE)
	if not second.is_under(sim, way):
		return
	var head: Vector2 = on.place.view.miner_position() * CELL
	var left: float = float(second.breath) / float(SecondDive.BREATH)
	ring(on, head, 13.0, left, AIR.lerp(DANGER, clampf(1.4 - left * 2.4, 0.0, 1.0)))
	for bubble: int in 4:
		var share: float = fposmod(on.clock() * 0.6 + float(bubble) * 0.25, 1.0)
		var off: Vector2 = Vector2(
			sin(float(bubble) * 5.0 + share * 6.0) * 5.0, -8.0 - share * 34.0
		)
		PixelSign.wave(on, head + off, 1.4 + share, Color(AIR, 0.8 * (1.0 - share)))


static func _draw_eel(on: JourneyThings, second: SecondEel, way: JourneyLocks, tint: Color) -> void:
	var x: float = (float(way.buoy_at(second.tub).x) + 0.5) * CELL
	var line: float = JourneyLocksPlay.water_line(way, second.tub)
	var coming: float = clampf(
		float(second.clock - SecondEel.EVERY + SecondEel.WARNS) / float(SecondEel.WARNS), 0.0, 1.0
	)
	var sway: float = sin(on.clock() * 1.3) * 20.0 * (1.0 - coming)
	var spot: Vector2 = Vector2(x + sway, line + 15.0 - 13.0 * coming)
	var miner: Vector2 = on.place.view.miner_position() * CELL
	if coming > 0.0:
		LampGlow.draw(on, spot, 40.0, Color(DANGER, 0.55 * coming))
		PixelSign.dots(on, spot, miner, Color(DANGER, coming))
		ring(on, spot, 22.0, coming, DANGER)
	var flips: bool = miner.x < spot.x
	on.draw_set_transform(spot, 0.0, Vector2(-1.0 if flips else 1.0, 1.0))
	thing(on, JourneySecondArt.Piece.EEL, Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)


static func _draw_bells(
	on: JourneyThings, second: SecondTideBells, way: JourneyLocks, tint: Color
) -> void:
	var need: int = Journey.eased(on.place.sim, SecondTideBells.BELLS.size())
	for ahead: int in [2, 1, 0]:
		var number: int = second.rung + ahead
		if number >= need:
			continue
		var off: Vector2i = SecondTideBells.BELLS[number]
		var wall: float = -1.0 if off.x < 8 else 1.0
		var spot: Vector2 = on.middle(Vector2(way.places[second.number] + off))
		spot.x += wall * 11.0
		if ahead == 0:
			var due: bool = way.surface(3) == second.bell(way).y
			LampGlow.draw(on, spot, 40.0 if due else 26.0, Color(LINE, 0.8 if due else 0.4))
			ring(on, spot, 13.0, 1.0, Color(LINE, 0.9 if due else 0.35))
		var shade: Color = Color(tint.darkened(0.3 * float(ahead)), 1.0 - 0.3 * float(ahead))
		thing(on, JourneySecondArt.Piece.BELL, spot, shade)


static func _ball_piece(pole: int) -> int:
	return JourneySecondArt.Piece.BALL_BLUE if pole > 0 else JourneySecondArt.Piece.BALL_RED


static func _draw_cannon(
	on: JourneyThings, second: SecondCannon, way: Journey, tint: Color
) -> void:
	var piece: int = _ball_piece(second.ball)
	var place: Vector2 = Vector2(way.places[second.number])
	if second.lane >= 0:
		var share: float = float(second.flies) / float(SecondCannon.FLIES)
		var column: float = 4.0 if second.lane == 0 else 12.0
		var down: Vector2 = on.middle(place + Vector2(column, lerpf(4.0, 14.0, share * share)))
		if share > 0.8:
			down.x = lerpf(down.x, on.middle(Vector2(second.foot(way))).x, (share - 0.8) * 5.0)
		for tail: int in 3:
			var behind: Vector2 = Vector2(0.0, -9.0 * float(tail + 1) * share)
			on.draw_circle(down + behind, 6.0 - float(tail) * 1.6, Color(LINE, 0.24))
		thing(on, piece, down, Color.WHITE)
		return
	if second.held:
		var hand: Vector2 = on.place.view.miner_position() * CELL + Vector2(0.0, 15.0)
		thing(on, piece, hand, Color.WHITE)
		return
	var rack: Vector2 = on.middle(place + Vector2(SecondCannon.RACK))
	LampGlow.draw(on, rack, 26.0, Color(LINE, 0.45))
	thing(on, piece, rack + Vector2(0.0, 2.0), tint)


static func _draw_crab(on: JourneyThings, second: SecondLure, way: Journey, tint: Color) -> void:
	var place: Vector2 = Vector2(way.places[second.number])
	var up: float = 0.0
	if second.lane >= 0:
		up = ease(float(second.flies) / float(SecondLure.THROWN), 2.0) * 9.6
	var spot: Vector2 = on.middle(place + Vector2(second.at, float(SecondLure.ROW) + 1.1 - up))
	var piece: int = JourneySecondArt.Piece.CRAB_BLUE
	if second.pole < 0:
		piece = JourneySecondArt.Piece.CRAB_RED
	if not second.is_resting():
		LampGlow.draw(on, spot, 30.0, Color(DANGER, 0.35))
	var walks: float = sin(on.clock() * 16.0) * (0.0 if second.is_resting() else 0.07)
	on.draw_set_transform(spot, walks + up * 0.5)
	thing(on, piece, Vector2.ZERO, tint.darkened(0.35) if second.is_resting() else Color.WHITE)
	on.draw_set_transform(Vector2.ZERO)


static func _draw_spark(on: JourneyThings, second: SecondPulse, way: JourneyPoles) -> void:
	var spot: Vector2 = on.middle(Vector2(second.end_of(way, second.low)))
	var from: Vector2 = on.middle(Vector2(second.end_of(way, not second.low)))
	var turns: float = float(way.turn) / float(SecondPulse.TURNS)
	LampGlow.draw(on, spot, 38.0, Color(LINE, 0.7))
	ring(on, from, 11.0, 1.0 - turns, Color(LINE, 0.8))
	PixelSign.small(on, PixelSign.Kind.STAR, spot, LINE)
