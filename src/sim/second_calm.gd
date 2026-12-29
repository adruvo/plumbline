class_name SecondCalm
extends SecondSwing
## Hollow, third gulf, and then: the iron ball that broke the walls does not come to rest any more.
## He lets it run into him: that takes its swing, and then he has it himself and has to lose it.

const MANY: int = 6
## Tiles from the middle within which it is at rest, for how long, and how it gets loose again.
const RESTS: float = 1.0
const STAYS: int = 45
const LOOSE: float = 5.6
const ROW: int = JourneyBob.ROWS[1]
const OVER: int = 3
## Swing with which he had better stay out of its way.
const WILD: float = 1.3

var stilled: int = 0
var rests: int = 0


func kind() -> int:
	return Kind.CALM


func begin(sim: MineSim, way: Journey) -> void:
	_let_loose(sim, way as JourneySwing)


func _let_loose(sim: MineSim, swing: JourneySwing) -> void:
	rests = 0
	swing.bob.speed = LOOSE * (1.0 if sim.rng.chance(0.5) else -1.0)


## How wide the ball swings.
static func wide(bob: JourneyBob) -> float:
	return Vector2(bob.at, bob.speed / pace(JourneyBob.LINE)).length()


func update(sim: MineSim, way: Journey) -> bool:
	var swing: JourneySwing = way as JourneySwing
	swing.bob.update()
	super(sim, way)
	rests = rests + 1 if wide(swing.bob) <= RESTS else 0
	if rests < STAYS:
		return false
	stilled += 1
	_tell(sim, sim.cell, Journey.Second.HIT, stilled)
	_let_loose(sim, swing)
	return stilled >= Journey.eased(sim, MANY)


func goal(sim: MineSim, way: Journey) -> Vector2i:
	var swing: JourneySwing = way as JourneySwing
	var stays_out: bool = width(swing, sim) > WILD or wide(swing.bob) <= RESTS
	return Vector2i(Journey.SHAFT, way.places[number].y + (ROW - OVER if stays_out else ROW))


func press(_sim: MineSim, way: Journey) -> Vector2i:
	var swing: JourneySwing = way as JourneySwing
	return push(swing, false) if absf(swing.speed) > 0.5 else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(stilled, MANY)


func save() -> Dictionary:
	return {"stilled": stilled}


func restore(data: Dictionary) -> void:
	stilled = clampi(Loose.whole(data.get("stilled", 0)), 0, MANY)
