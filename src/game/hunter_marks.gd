class_name HunterMarks
extends RefCounted
## The signs of the five beasts: what is seen of them before they are, and what they do to the
## cable. Static functions that draw on a CanvasItem in the space of the mine, on the grid of art
## pixels. Everything here moves slowly: nothing blinks.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
const THREAD: Color = Color("fff0e6")
const THREAD_DARK: Color = Color("8a5a66")
const WATER: Color = Color("c8f4ff")
const EMBERS: PackedColorArray = [
	Color("ffe9a0"), Color("ffb03c"), Color("e2501e"), Color("8c2a1c")
]
const RINGS: int = 3
## Seconds a ring needs to run out.
const RING_SECONDS: float = 2.4


static func block(on: CanvasItem, at: Vector2, size: Vector2, color: Color) -> void:
	on.draw_rect(Rect2((at / ART).round() * ART, size * ART), color)


## Rings run over the water from where the eel lies, on the row its pool ends at.
static func rings(on: CanvasItem, at: Vector2, half: float, clock: float) -> void:
	for ring: int in RINGS:
		var share: float = fposmod(clock / RING_SECONDS + float(ring) / RINGS, 1.0)
		var far: float = minf(4.0 + share * 34.0, half)
		var tone: Color = Color(WATER, 0.75 * (1.0 - share))
		for side: float in [-1.0, 1.0]:
			block(on, at + Vector2(side * far - 2.0, 0.0), Vector2(4.0, 1.0), tone)
			block(on, at + Vector2(side * far - 1.0, 1.0), Vector2(2.0, 1.0), tone.darkened(0.3))


## A fin that cuts through the surface.
static func fin(on: CanvasItem, at: Vector2, flip: float, glow: Color) -> void:
	for row: int in 7:
		var wide: float = 1.0 + float(row) * 0.9
		var back: float = -flip * float(6 - row) * 0.7
		var tone: Color = glow.lerp(Color("1a2646"), 0.35 + 0.08 * float(row))
		block(on, at + Vector2(back - wide * 0.4, -7.0 + row) * ART, Vector2(wide, 1.0), tone)
	block(on, at + Vector2(-7.0, 0.0) * ART, Vector2(14.0, 1.0), Color(WATER, 0.7))


## The cable that was wound up, in coils round the beast.
static func coils(on: CanvasItem, at: Vector2, tiles: float, tone: Color) -> void:
	var turns: int = mini(ceili(tiles / 2.0), 7)
	for turn: int in turns:
		var x: float = -9.0 + float(turn) * 3.0
		block(on, at + Vector2(x, -6.0) * ART, Vector2(2.0, 13.0), PixelCanvas.OUTLINE)
		block(on, at + Vector2(x, -6.0) * ART, Vector2(1.0, 12.0), tone)
		block(on, at + Vector2(x, -4.0) * ART, Vector2(1.0, 3.0), tone.lightened(0.45))


## The cable behind the salamander: hot where it was, colder farther up.
static func embers(on: CanvasItem, trail: Array[Vector2i], clock: float) -> void:
	for step: int in trail.size():
		var share: float = float(step) / float(maxi(trail.size(), 1))
		var at: Vector2 = (Vector2(trail[step]) + Vector2(0.5, 0.5)) * CELL
		var heat: Color = EMBERS[mini(int(share * EMBERS.size()), EMBERS.size() - 1)]
		LampGlow.draw(on, at, 20.0 * (1.0 - share) + 5.0, Color(heat, 0.42 * (1.0 - share)))
		for bit: int in 3:
			var turn: float = clock * 1.3 + float(step * 5 + bit * 11)
			var rise: float = fposmod(turn, 3.0) / 3.0
			var spot: Vector2 = at + Vector2(sin(turn * 2.0) * 4.0, 6.0 - rise * 15.0)
			block(on, spot, Vector2.ONE, Color(heat, (1.0 - rise) * (1.0 - share)))


## Iron on iron: a few sparks that fall from the bend.
static func sparks(on: CanvasItem, at: Vector2, clock: float, glow: Color) -> void:
	for spark: int in 6:
		var turn: float = clock * 0.9 + float(spark) * 0.37
		var fall: float = fposmod(turn, 1.0)
		var side: float = sin(float(spark) * 4.1 + floorf(turn) * 1.7)
		var spot: Vector2 = at + Vector2(side * 12.0 * fall, fall * fall * 20.0 - 3.0)
		block(on, spot, Vector2.ONE, Color(glow.lightened(0.5 * (1.0 - fall)), 1.0 - fall))


## A stitch of the warden across the shaft: pale threads from wall to wall, pulled into a knot
## where the cable runs through. tight: 0 just laid .. 1 drawn tight.
static func stitch(on: CanvasItem, cell: Vector2i, tight: float, glow: Color) -> void:
	var at: Vector2 = Vector2(cell) * CELL
	LampGlow.draw(on, at + Vector2(8.0, 8.0), 15.0, Color(glow, 0.2))
	for thread: int in 4:
		var left: float = 1.0 + float(thread) * 4.4
		var right: float = 1.0 + float((thread * 3 + 1) % 4) * 4.4
		for step: int in 17:
			var share: float = float(step) / 16.0
			var pinch: float = 1.0 - (1.0 - absf(share - 0.5) * 2.0) * 0.75 * tight
			var y: float = lerpf(left, right, share)
			y = 8.0 + (y - 8.0) * pinch
			var spot: Vector2 = at + Vector2(share * CELL - 0.5, y)
			block(on, spot + Vector2(0.0, ART), Vector2(2.0, 1.0), THREAD_DARK)
			block(on, spot, Vector2(2.0, 1.0), THREAD)
	for side: float in [0.0, 15.0]:
		for row: int in 4:
			block(on, at + Vector2(side, 1.0 + float(row) * 4.4), Vector2(2.0, 2.0), glow)


## Dust that trickles out of the wall something is behind, and small stones that hop. The picture
## stands still.
static func dust(on: CanvasItem, at: Vector2, side: float, clock: float) -> void:
	for grain: int in 14:
		var turn: float = clock * (0.7 + 0.05 * float(grain % 5)) + float(grain) * 0.61
		var fall: float = fposmod(turn, 1.0)
		var way: float = side * (2.0 + float(grain % 4) * 1.6 + fall * 3.0)
		var spot: Vector2 = at + Vector2(way, -8.0 + fall * fall * 17.0)
		var tone: Color = Color(0.86, 0.74, 0.6, 0.85 * (1.0 - fall * 0.7))
		block(on, spot, Vector2(2.0 if grain % 3 == 0 else 1.0, 1.0), tone)
	for stone: int in 3:
		var hop: float = absf(sin(clock * 9.0 + float(stone) * 2.0)) * 2.4
		var spot: Vector2 = at + Vector2(side * (3.0 + float(stone) * 3.0), 6.5 - hop)
		block(on, spot, Vector2(2.0, 2.0), Color("8a6a58"))
