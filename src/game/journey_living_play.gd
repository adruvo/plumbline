class_name JourneyLivingPlay
extends RefCounted
## What moves in the second halves of the places of the Living mine: eyes, rings, valves, nerves,
## four small hearts and the blind one. Static functions that draw on JourneyThings.

const CELL: float = 16.0
const LINE: Color = JourneyEarPlay.LINE
const NERVE: Color = JourneyEarPlay.NERVE
const DANGER: Color = Color(1.0, 0.36, 0.26)
const GOOD: Color = JourneyEarPlay.GOOD
const EYES: Array[Vector2] = [
	Vector2(3.6, 3.6), Vector2(13.4, 3.6), Vector2(3.6, 8.6), Vector2(13.4, 8.6), Vector2(8.5, 6.2)
]
const PARTS: int = 5

## Points of the nerves of the choir, from their far end to the drum.
static var nerves: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(3.2, 2.0), Vector2(4.5, 6.0), Vector2(8.0, 8.5)]),
	PackedVector2Array([Vector2(15.8, 2.0), Vector2(14.5, 6.0), Vector2(11.0, 8.5)]),
	PackedVector2Array(
		[Vector2(3.5, 13.0), Vector2(6.0, 11.6), Vector2(9.5, 11.4), Vector2(9.5, 10.0)]
	)
]


static func draw(on: JourneyThings, second: JourneySecond, tint: Color) -> void:
	var way: JourneyEar = on.place.sim.journey as JourneyEar
	var corner: Vector2 = Vector2(way.places[second.number])
	match second.kind():
		JourneySecond.Kind.STILL:
			_draw_still(on, second as SecondStill, corner, tint)
		JourneySecond.Kind.ECHO:
			_draw_echo(on, second as SecondEcho, corner)
		JourneySecond.Kind.VALVES:
			_draw_valves(on, second as SecondValves, corner, tint)
		JourneySecond.Kind.NERVES:
			_draw_nerves(on, second as SecondNerves, way, corner)
		JourneySecond.Kind.FALSE_BEAT:
			_draw_hearts(on, second as SecondFalseBeat, corner, tint)
		JourneySecond.Kind.BLIND:
			_draw_blind(on, second as SecondBlind, corner, tint)


static func _spot(corner: Vector2, cell: Vector2) -> Vector2:
	return (corner + cell + Vector2(0.5, 0.5)) * CELL


## A ring runs out round every eye before it opens.
static func _draw_still(
	on: JourneyThings, second: SecondStill, corner: Vector2, tint: Color
) -> void:
	var pearl: Vector2 = _spot(corner, Vector2(second.spot))
	LampGlow.draw(on, pearl, 22.0, Color(NERVE, 0.7))
	on.picture(JourneyEarArt.PEARL, pearl, Color.WHITE)
	var open: bool = second.is_open()
	for eye: Vector2 in EYES:
		var at: Vector2 = (corner + eye) * CELL
		if open:
			LampGlow.draw(on, at, 40.0, Color(DANGER, 0.6))
		on.picture(JourneyEarArt.EYE_OPEN if open else JourneyEarArt.EYE_SHUT, at, tint)
		if second.is_warning():
			var left: float = float(second.left) / float(SecondStill.WARNS)
			PixelSign.ring(on, at, 14.0, left, LINE)
	if open or second.is_warning():
		var he: Vector2 = on.place.view.miner_position() * CELL + Vector2(0.0, -20.0)
		PixelSign.small(on, PixelSign.Kind.PAUSE, he, DANGER if open else LINE)


## The ring stops where the thing is: it lies somewhere on that ring.
static func _draw_echo(on: JourneyThings, second: SecondEcho, corner: Vector2) -> void:
	if second.rings == 0:
		return
	var from: Vector2 = on.middle(Vector2(second.from))
	var far: float = Vector2(second.from).distance_to(corner + Vector2(second.spot)) * CELL
	var share: float = minf(float(second.clock) / (float(SecondEcho.EVERY) * 0.6), 1.0)
	var wide: float = far * share
	var fade: float = 1.0 if share >= 1.0 else 0.65
	PixelSign.wave(on, from, wide, Color(NERVE, fade))
	if share >= 1.0:
		PixelSign.wave(on, from, wide - 1.8, Color(NERVE, 0.4))
	PixelSign.disc(on, from, 2.6, Color(NERVE, 0.7))


static func _draw_valves(
	on: JourneyThings, second: SecondValves, corner: Vector2, tint: Color
) -> void:
	for valve: int in SecondValves.COLUMNS.size():
		var x: float = (corner.x + float(SecondValves.COLUMNS[valve]) + 0.5) * CELL
		var since: int = second.since(valve)
		var wide: float = 0.0
		if second.is_open(valve):
			wide = minf(float(since) / 8.0, float(SecondValves.OPEN - since) / 12.0)
		wide = smoothstep(0.0, 1.0, wide)
		var top: float = (corner.y + 1.0) * CELL
		var foot: float = (corner.y + 14.0) * CELL
		var long: float = 6.8 * CELL * (1.0 - wide * 0.62)
		for end: int in 2:
			var texture: ImageTexture = JourneyArt.picture(JourneyEarArt.VALVE)
			var box: Rect2 = Rect2(x - 8.0, top, CELL, long)
			if end == 1:
				box = Rect2(x - 8.0, foot, CELL, -long)
			on.draw_texture_rect(texture, box, false, tint)
		var ring: Vector2 = Vector2(x, (corner.y + 1.6) * CELL)
		if second.is_open(valve):
			PixelSign.ring(on, ring, 8.0, 1.0 - float(since) / float(SecondValves.OPEN), GOOD)
		else:
			var left: int = SecondValves.PERIOD - since
			if left < 90:
				PixelSign.ring(on, ring, 8.0, 1.0 - float(left) / 90.0, LINE)
	var end_of: float = float(SecondValves.ENDS[second.side])
	var pearl: Vector2 = _spot(corner, Vector2(end_of, float(SecondValves.ROW)))
	LampGlow.draw(on, pearl, 26.0, Color(NERVE, 0.8))
	on.picture(JourneyEarArt.PEARL, pearl, Color.WHITE)


static func _draw_nerves(
	on: JourneyThings, second: SecondNerves, way: JourneyEar, corner: Vector2
) -> void:
	var here: bool = on.place.sim.cell == way.stand(second.number)
	if not here:
		var spot: Vector2 = on.middle(Vector2(way.stand(second.number)))
		LampGlow.draw(on, spot, 28.0, Color(LINE, 0.6))
		PixelSign.ring(on, spot, 7.0, 1.0, LINE)
	for spark: Vector2i in second.sparks:
		var share: float = clampf(float(spark.y) / float(SecondNerves.RUNS), 0.0, 1.0)
		var at: Vector2 = (corner + _along(nerves[spark.x], share)) * CELL
		LampGlow.draw(on, at, 26.0, Color(NERVE, 0.8))
		on.picture(JourneyEarArt.SPARK, PixelSign.snapped_to(at), Color.WHITE)
	for side: int in 3:
		var near: float = 0.0
		for spark: Vector2i in second.sparks:
			if spark.x == side:
				near = maxf(near, float(spark.y) / float(SecondNerves.RUNS))
		if near > 0.5:
			var drum: Vector2 = on.middle(Vector2(way.drum(second.number, side)))
			var wide: float = 9.0 + 40.0 * maxf(1.0 - near, 0.0)
			PixelSign.wave(on, drum, wide, Color(LINE, near))


static func _along(points: PackedVector2Array, share: float) -> Vector2:
	var long: float = 0.0
	for at: int in points.size() - 1:
		long += points[at].distance_to(points[at + 1])
	var left: float = long * share
	for at: int in points.size() - 1:
		var part: float = points[at].distance_to(points[at + 1])
		if left <= part:
			return points[at].lerp(points[at + 1], left / part)
		left -= part
	return points[-1]


static func _draw_hearts(
	on: JourneyThings, second: SecondFalseBeat, corner: Vector2, tint: Color
) -> void:
	for which: int in SecondFalseBeat.SPOTS.size():
		var cell: Vector2 = Vector2(SecondFalseBeat.SPOTS[which])
		var at: Vector2 = _spot(corner, cell)
		var big: float = JourneyEarPlay.swell(second.beat_of(which))
		JourneyEarPlay.heartlet(on, at, big, tint)
		if big > 0.0:
			PixelSign.wave(on, at, 14.0 + 12.0 * (1.0 - big), Color(LINE, big))
		if second.holds > 0 and on.place.sim.cell == Vector2i(corner + cell):
			var share: float = float(second.holds) / float(SecondFalseBeat.HOLD)
			PixelSign.ring(on, at, 16.0, share, NERVE)


static func _draw_blind(
	on: JourneyThings, second: SecondBlind, corner: Vector2, tint: Color
) -> void:
	for which: int in SecondBlind.MOUTHS.size():
		var at: Vector2 = _spot(corner, Vector2(SecondBlind.MOUTHS[which]))
		var open: bool = which == second.mouth
		if open:
			LampGlow.draw(on, at, 40.0, Color(LINE, 0.55))
		on.picture(JourneyEarArt.MOUTH_OPEN if open else JourneyEarArt.MOUTH_SHUT, at, tint)
	var ear: Vector2 = _spot(corner, Vector2(second.heard))
	PixelSign.wave(on, ear, 6.0 + fposmod(on.clock(), 1.0) * 10.0, Color(LINE, 0.5))
	var head: Vector2 = _spot(corner, second.at)
	var way: Vector2 = (ear - head).normalized()
	for part: int in range(PARTS, 0, -1):
		var bend: float = sin(on.clock() * 3.0 + float(part) * 1.1) * 2.6
		var spot: Vector2 = head - way * float(part) * 8.0 + way.orthogonal() * bend
		var size: float = 1.0 - float(part) * 0.11
		on.draw_set_transform(PixelSign.snapped_to(spot), 0.0, Vector2.ONE * size)
		on.picture(JourneyEarArt.WORM_PART, Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)
	LampGlow.draw(on, head, 30.0, Color(DANGER, 0.45))
	on.picture(JourneyEarArt.WORM_HEAD, PixelSign.snapped_to(head), Color.WHITE)
