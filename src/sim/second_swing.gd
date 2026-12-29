class_name SecondSwing
extends JourneySecond
## What the second halves of the gulfs and of the Clock share: he goes on swinging, but to swing
## wide is no longer what they ask for. Not a kind of its own.

## Tiles from the middle at which he turned round last, below 0 on the left. 0 until he has.
var turned: float = 0.0

var _was: float = 0.0


func update(sim: MineSim, way: Journey) -> bool:
	var swing: JourneySwing = way as JourneySwing
	swing.swing_on(sim)
	turned = 0.0
	if not swing.swings:
		_was = 0.0
		return false
	if _was * swing.speed < 0.0:
		turned = off(swing)
	_was = swing.speed
	return swings(sim, swing)


## A tick in which he swings. True when it is done.
func swings(_sim: MineSim, _swing: JourneySwing) -> bool:
	return false


## He met a gong as hard as one has to. side: of the place.
func strikes(_sim: MineSim, _side: int, _at: Vector2i) -> void:
	pass


static func off(swing: JourneySwing) -> float:
	return swing.at - float(Journey.SHAFT) - 0.5


## How fast one swings on this much cable, in turns of a radian a second.
static func pace(length: float) -> float:
	return sqrt(JourneySwing.PULL / length)


## How wide he swings right now, whatever side he is on.
static func width(swing: JourneySwing, sim: MineSim) -> float:
	var out: float = swing.speed / pace(swing.length_at(sim.cell))
	return Vector2(off(swing), out).length()


## With the swing to make it wider, against it to make it less.
static func push(swing: JourneySwing, wider: bool) -> Vector2i:
	if absf(swing.speed) < 0.15:
		return Vector2i.RIGHT if wider else Vector2i.ZERO
	return Vector2i(1 if (swing.speed > 0.0) == wider else -1, 0)
