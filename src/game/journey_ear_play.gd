class_name JourneyEarPlay
extends RefCounted
## What moves in the places of the Living mine: the drums, the row of beats as it is written over
## him, the small heart that falters. Static functions that draw on JourneyThings.

const CELL: float = 16.0
const LINE: Color = Color(1.0, 0.88, 0.55)
const NERVE: Color = Color(0.45, 0.95, 0.75)
const HEART: Color = Color(1.0, 0.42, 0.4)
const GOOD: Color = Color(0.62, 1.0, 0.6)
const SIDES: Array[PixelSign.Way] = [PixelSign.Way.LEFT, PixelSign.Way.RIGHT, PixelSign.Way.DOWN]
## Lengths of the mine for a tick of a row, and between two beats whose time does not count.
const TICK: float = 0.52
const EVEN: float = 17.0
const SWELLS: int = 16
## How a drum is turned: it looks to the right as it is painted.
const TURNS: PackedFloat32Array = [0.0, PI, -PI * 0.5]


static func draw(on: JourneyThings, way: JourneyEar, number: int) -> void:
	var tint: Color = on.place.light_of(number)
	_draw_door(on, way, number, tint)
	var waits: bool = (
		not way.is_done(number) and (way.second == null or way.second.number != number)
	)
	var here: bool = on.place.sim.cell == way.stand(number)
	var silent: bool = way.second is SecondSilence and way.second.number == number
	for cell: Vector2i in way.marked(number, "8"):
		var side: int = JourneyEar.WAYS.find(cell - way.stand(number))
		_draw_drum(on, way, number, side, tint)
	var mends: bool = way.second is SecondMend and way.second.number == number
	if not (waits or silent or mends):
		return
	if not here:
		var spot: Vector2 = on.middle(Vector2(way.stand(number)))
		LampGlow.draw(on, spot, 28.0, Color(LINE, 0.6))
		PixelSign.ring(on, spot, 7.0, 1.0, LINE)
		return
	if number == JourneyEar.PACE:
		_draw_pace(on, way, tint)
	else:
		_draw_row(on, way, number)


## How far through its swelling something is that beat so many ticks ago, 1 .. 0.
static func swell(since: int) -> float:
	return clampf(1.0 - float(since) / float(SWELLS), 0.0, 1.0)


static func heartlet(on: JourneyThings, spot: Vector2, big: float, tint: Color) -> void:
	LampGlow.draw(on, spot, 20.0 + 26.0 * big, Color(HEART, 0.25 + 0.6 * big))
	on.draw_set_transform(spot, 0.0, Vector2.ONE * (1.0 + 0.34 * big))
	on.picture(JourneyEarArt.HEARTLET, Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)


static func _draw_door(on: JourneyThings, way: JourneyEar, number: int, tint: Color) -> void:
	if not way.is_hall(number):
		on.draw_door(number, JourneyEarArt.HATCH, tint)
		return
	var area: Rect2i = way.area(number)
	# The three lids: every row he has answered draws one aside.
	for lid: int in 3:
		var open: bool = lid < way.rows_done[number] or way.is_done(number)
		var row: float = float(area.end.y - 3 + lid) + 0.5
		var spot: Vector2 = Vector2(float(Journey.SHAFT) + 0.5, row) * CELL
		if open:
			continue
		on.picture(JourneyEarArt.LID, spot, tint)


static func _draw_drum(
	on: JourneyThings, way: JourneyEar, number: int, side: int, tint: Color
) -> void:
	var spot: Vector2 = on.middle(Vector2(way.drum(number, side)))
	var toward: Vector2 = [Vector2(4, 0), Vector2(-4, 0), Vector2(0, -4)][side]
	var glow: float = on.glow_of(number, side)
	if glow > 0.0:
		LampGlow.draw(on, spot + toward, 34.0, Color(LINE, glow))
	on.draw_set_transform(spot + toward * (1.0 - glow * 0.8), TURNS[side], Vector2.ONE)
	on.picture(JourneyEarArt.DRUM, Vector2.ZERO, tint)
	on.draw_set_transform(Vector2.ZERO)


## The row as it is heard: every beat a spot in its place in time. His own knocks fill them, and
## when the heart is silent they are empty.
static func _draw_row(on: JourneyThings, way: JourneyEar, number: int) -> void:
	var row: BeatRow = way.row
	if row.many() == 0:
		return
	var silent: bool = way.second is SecondSilence and row.listens
	var last: int = row.many() - 1
	var long: float = _place(row, last, silent)
	var low: float = 56.0 if way.marked(number, "8").size() == 3 else 44.0
	var middle: Vector2 = on.middle(Vector2(way.stand(number))) + Vector2(0.0, low)
	var from: Vector2 = middle - Vector2(long * 0.5, 0.0)
	if number == 0:
		from.x = maxf(from.x, middle.x - 6.0)
	var back: Rect2 = Rect2(from - Vector2(14.0, 15.0), Vector2(long + 28.0, 30.0))
	on.draw_rect(back, Color(PixelCanvas.OUTLINE, 0.62))
	PixelSign.frame(on, back, NERVE if row.listens else HEART)
	if row.strict and not silent:
		PixelSign.bar(on, from, long, 1, Color(NERVE, 0.7))
	if not row.listens:
		var head: float = float(row.clock - BeatRow.LEAD) * TICK
		if row.strict and head >= 0.0 and head <= long:
			on.draw_rect(Rect2(from + Vector2(head - 1.0, -11.0), Vector2(2.3, 22.0)), HEART)
	elif row.strict and not row.knocked.is_empty() and not silent:
		var head: float = minf(float(row.clock) * TICK, long + 8.0)
		on.draw_rect(Rect2(from + Vector2(head - 1.0, -11.0), Vector2(2.3, 22.0)), GOOD)
	for beat: int in row.many():
		var at: Vector2 = from + Vector2(_place(row, beat, silent), 0.0)
		var struck: bool = beat < row.knocked.size()
		var known: bool = beat < row.played and not silent
		var color: Color = GOOD if struck else (LINE if known else Color(0.5, 0.48, 0.55))
		if way.marked(number, "8").size() == 1 or not (known or struck):
			PixelSign.disc(on, at, 5.0 if known or struck else 3.0, color)
		else:
			var side: PixelSign.Way = SIDES[row.sides[beat]]
			var tip: Vector2 = [Vector2(-7, 0), Vector2(7, 0), Vector2(0, 7)][row.sides[beat]]
			PixelSign.arrow(on, at + tip, side, 5, color, 4)


## Where a beat stands in the row. A row he has to remember does not show its times.
static func _place(row: BeatRow, beat: int, silent: bool) -> float:
	if row.strict and not silent:
		return float(row.time_of(beat)) * TICK
	return float(beat) * EVEN


## The small heart swells towards its beat, and a ring closes on the drum: shut is now.
static func _draw_pace(on: JourneyThings, way: JourneyEar, tint: Color) -> void:
	var every: float = float(way.tempo())
	var corner: Vector2 = Vector2(way.places[JourneyEar.PACE])
	var heart: Vector2 = (corner + Vector2(8.5, 6.5)) * CELL
	heartlet(on, heart, swell(way.pulse), tint)
	var near: float = float(way.pulse) / every
	var drum: Vector2 = on.middle(Vector2(way.drum(JourneyEar.PACE, 0)))
	PixelSign.wave(on, drum, 9.0 + 30.0 * (1.0 - near), Color(LINE, 0.3 + 0.7 * near))
	PixelSign.wave(on, heart, 14.0 + 30.0 * (1.0 - near), Color(HEART, 0.3 + 0.7 * near))
	var from: Vector2 = heart + Vector2(-42.0, 44.0)
	var share: float = float(way.kept) / float(JourneyEar.BEATS)
	on.draw_rect(Rect2(from, Vector2(84.0, 5.0)).grow(1.7), PixelCanvas.OUTLINE)
	on.draw_rect(Rect2(from, Vector2(roundf(84.0 * share), 5.0)), HEART)
