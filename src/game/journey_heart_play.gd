class_name JourneyHeartPlay
extends RefCounted
## What is seen of the hearts of the Burning and of the Living mine since they are journeys. Static
## functions on the node that draws, see HeartPlay.

const CELL: float = 16.0
const LINE: Color = Color(1.0, 0.88, 0.55)
const DANGER: Color = Color(1.0, 0.36, 0.26)
const GOOD: Color = Color(0.62, 1.0, 0.6)
const HOT: Color = Color(1.0, 0.95, 0.75)
const APART: float = 17.0


## The plate of thin rock beside the way, and the flare.
static func draw_kiln(on: Node2D, sim: MineSim, at: Vector2) -> void:
	var heart: HeartKiln = sim.heart as HeartKiln
	if heart == null:
		return
	if heart.burns():
		LampGlow.draw(on, at, 58.0, Color(HOT, 0.9))
		_stop(on, at, DANGER)
	elif heart.is_warning():
		var left: float = float(HeartKiln.EVERY - HeartKiln.BURNS - heart.clock)
		LampGlow.draw(on, at, 40.0, Color(HOT, 0.5))
		PixelSign.ring(on, at, 16.0, left / float(HeartKiln.WARNS), LINE)
	if heart.plate < 0:
		return
	var cell: Vector2 = Vector2(float(sim.cell.x + heart.side), float(heart.plate))
	var box: Rect2 = Rect2(cell * CELL, Vector2(CELL, CELL))
	var share: float = float(heart.broken) / float(heart.breaks_at())
	LampGlow.draw(on, box.get_center(), 30.0, Color(LINE, 0.6))
	on.draw_rect(box, Color("846a44").lerp(Color("2c1e14"), share))
	PixelSign.frame(on, box, LINE)
	for crack: int in 2 + int(share * 5.0):
		var spot: Vector2 = (
			box.position
			+ Vector2(float((crack * 7 + 3) % 12) + 1.0, float((crack * 5 + 2) % 12) + 1.0)
		)
		on.draw_rect(Rect2(spot, Vector2(3.4, 1.2)), PixelCanvas.OUTLINE)
	for left: int in heart.holds:
		var dot: Vector2 = at + Vector2(float(left) * 8.0 - float(heart.holds - 1) * 4.0, 22.0)
		PixelSign.disc(on, dot, 2.6, LINE)
	if heart.is_at_plate(sim):
		var way: PixelSign.Way = PixelSign.Way.RIGHT if heart.side > 0 else PixelSign.Way.LEFT
		var tip: Vector2 = box.get_center() - Vector2(float(heart.side) * 6.0, 0.0)
		PixelSign.arrow(on, tip, way, 6, LINE)


static func _stop(on: Node2D, at: Vector2, color: Color) -> void:
	PixelSign.ring(on, at, 16.0, 1.0, color)
	PixelSign.small(on, PixelSign.Kind.PAUSE, at + Vector2(0.0, -27.0), color)


## A ring that runs out before it beats, and over him the row it knocks.
static func draw_hearing(on: Node2D, sim: MineSim, at: Vector2) -> void:
	var heart: HeartHearing = sim.heart as HeartHearing
	if heart == null:
		return
	if not heart.asks:
		if heart.hears > 0:
			_stop(on, at, DANGER)
		elif heart.is_warning():
			PixelSign.ring(on, at, 16.0, float(heart.left) / float(HeartHearing.WARNS), LINE)
			PixelSign.small(on, PixelSign.Kind.PAUSE, at + Vector2(0.0, -27.0), LINE)
		return
	var row: BeatRow = heart.row
	var long: float = float(row.many() - 1) * APART
	var from: Vector2 = (Vector2(sim.cell) + Vector2(0.5, 0.5)) * CELL + Vector2(-long * 0.5, -40.0)
	var back: Rect2 = Rect2(from - Vector2(14.0, 14.0), Vector2(long + 28.0, 28.0))
	on.draw_rect(back, Color(PixelCanvas.OUTLINE, 0.7))
	PixelSign.frame(on, back, GOOD if row.listens else DANGER)
	for beat: int in row.many():
		var spot: Vector2 = from + Vector2(float(beat) * APART, 0.0)
		if beat >= row.played:
			PixelSign.disc(on, spot, 3.0, Color(0.5, 0.48, 0.55))
			continue
		var is_left: bool = row.sides[beat] == 0
		var way: PixelSign.Way = PixelSign.Way.LEFT if is_left else PixelSign.Way.RIGHT
		var color: Color = GOOD if beat < row.knocked.size() else LINE
		PixelSign.arrow(on, spot + Vector2(-7.0 if is_left else 7.0, 0.0), way, 5, color, 4)
