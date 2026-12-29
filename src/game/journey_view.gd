class_name JourneyView
extends Node2D
## The places of a journey as they are seen: the picture behind the rock is this node, what moves in
## front of it is JourneyThings. Knows where the miner is drawn while he swings or stands on the
## beam. Changes no rule.

const LOW: float = 2.6
const LOW_CHAIN: float = 3.2
const ASIDE: Vector2 = Vector2(2.5, 1.0)
## A piece comes out of its mould over his head: on a phone it may not stand under the dials.
const OVER: float = -1.6
const LOOKS: float = 2.2
## What has to be seen as a whole: the picture stands over the middle of the place.
const WHOLE: Array[int] = [
	JourneySecond.Kind.STILL,
	JourneySecond.Kind.ECHO,
	JourneySecond.Kind.FALSE_BEAT,
	JourneySecond.Kind.BLIND
]
const SEEN: Vector2 = Vector2(6.0, 3.0)
const CELL: float = 16.0
const ART: float = MinerPainter.ART
## Seconds until a place is all lit after he came in, and its light before that.
const SECONDS_TO_LIGHT: float = 1.4
const DARK: Color = Color(0.2, 0.22, 0.3)
const REACH: float = 26.0
## How far the beam leans at its end when it is about to tip over.
const LEAN: float = 0.12
const EASE: float = 14.0

var sim: MineSim
var view: MineView
var things: JourneyThings = JourneyThings.new()
var clock: float = 0.0
## Light of every place, 0 .. 1.
var shown: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])

## Where the picture looks from him, in tiles: at the lever it shows where the lava runs.
var ahead: Vector2 = Vector2.ZERO
var _off: Vector2 = Vector2.ZERO


func _init() -> void:
	things.place = self


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _exit_tree() -> void:
	JourneyArt.finish()


func bind(mine: MineSim, whole: MineView) -> void:
	sim = mine
	view = whole
	_off = Vector2.ZERO
	ahead = Vector2.ZERO
	JourneyArt.prepare(sim.journey.kind())
	for number: int in shown.size():
		var middle: Vector2i = Vector2i(-1, -1)
		if number < sim.journey.count():
			middle = sim.journey.area(number).get_center()
		shown[number] = 1.0 if sim.light.is_explored(middle.x, middle.y) else 0.0
	things.reset()


func advance(now: float) -> void:
	var delta: float = clampf(now - clock, 0.0, 0.1)
	clock = now
	visible = false
	things.visible = false
	JourneyArt.upload()
	if sim.journey.kind() == NatureTable.PLAIN or not JourneyArt.is_ready():
		return
	_off = _off.lerp(_wanted(), minf(delta * EASE, 1.0))
	ahead = ahead.lerp(_looks(), minf(delta * LOOKS, 1.0))
	var here: int = sim.journey.place_at(sim.cell)
	for number: int in sim.journey.count():
		if number == here:
			shown[number] = minf(shown[number] + delta / SECONDS_TO_LIGHT, 1.0)
		visible = visible or is_near(number)
	things.advance(delta)
	things.visible = visible or things.is_moving()
	if visible:
		queue_redraw()


func is_near(number: int) -> bool:
	var middle: Vector2 = Vector2(sim.journey.area(number).get_center())
	return absf(middle.y - view.camera.y / CELL) < REACH


## What the swing and the beam add to where the miner stands, in tiles.
func offset() -> Vector2:
	return _off


func _looks() -> Vector2:
	var number: int = sim.journey.place_at(sim.cell)
	var second: JourneySecond = sim.journey.second
	if number >= 0 and second != null and second.number == number and second.kind() in WHOLE:
		var area: Rect2i = sim.journey.area(number)
		var way: Vector2 = Vector2(area.position) + Vector2(area.size) * 0.5 - Vector2(sim.cell)
		return ((way - Vector2(0.5, 0.5)) * 0.8).clamp(-SEEN, SEEN)
	var forge: JourneyForge = sim.journey as JourneyForge
	var lift: SecondLift = second as SecondLift
	if lift != null and number == lift.number and sim.cell == lift.stand(forge):
		return Vector2(0.0, OVER)
	if forge == null or number < 0 or forge.is_done(number) or sim.cell != forge.stand(number):
		return Vector2.ZERO
	if second == null:
		return Vector2(0.0, LOW_CHAIN if number == JourneyForge.CHAIN else LOW)
	return Vector2(ASIDE.x * float(signi(Journey.SHAFT - sim.cell.x)), ASIDE.y)


func _wanted() -> Vector2:
	var swing: JourneySwing = sim.journey as JourneySwing
	if swing != null and swing.swings:
		var long: float = swing.length_at(sim.cell)
		var aside: float = clampf(swing.at - float(Journey.SHAFT) - 0.5, -long, long)
		return Vector2(0.0, sqrt(long * long - aside * aside) - long)
	var scales: JourneyScales = sim.journey as JourneyScales
	if scales != null and scales.rides:
		return Vector2(0.0, sin(scales.tilt * LEAN) * float(sim.cell.x - Journey.SHAFT))
	return Vector2.ZERO


## How bright a place is right now.
func light_of(number: int) -> Color:
	return DARK.lerp(Color.WHITE, smoothstep(0.0, 1.0, shown[number]))


func _draw() -> void:
	if sim == null or view == null or not JourneyArt.is_ready():
		return
	for number: int in sim.journey.count():
		if not is_near(number) or shown[number] <= 0.0:
			continue
		var area: Rect2i = sim.journey.area(number)
		draw_texture_rect(
			JourneyArt.picture(JourneyArt.Piece.PLACE_1 + number),
			Rect2(Vector2(area.position) * CELL, Vector2(area.size) * CELL),
			false,
			light_of(number)
		)
