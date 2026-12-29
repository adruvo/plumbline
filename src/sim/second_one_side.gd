class_name SecondOneSide
extends SecondSwing
## Hollow, the Clock, and then: the great pendulum is loose and swings over him. The gongs count
## only on the side where it is not. A stroke on its own side takes one back.

const MANY: int = 7
## The gongs he still has: the lowest ones.
const ROW: int = JourneySwing.GONG_ROWS[2]
## Tiles from the middle at which the pendulum counts as gone over to the other side.
const OVER: float = 0.4
## How fast he comes to a wall without a stroke.
const SOFTLY: float = 2.4
## Tiles from the middle to the wall with the gongs.
const WALL: float = 8.0
## He is a tile wide himself.
const HIS: float = 1.0

var struck: int = 0


func kind() -> int:
	return Kind.ONE_SIDE


func begin(_sim: MineSim, way: Journey) -> void:
	(way as JourneySwing).ball = JourneySwing.PERIOD * 3 / 4


## The side that counts, 0 while the pendulum goes through the middle.
func side(swing: JourneySwing) -> int:
	var its: float = swing.ball_at().x - float(Journey.SHAFT) - 0.5
	return 0 if absf(its) < OVER else -signi(int(signf(its)))


func strikes(sim: MineSim, on: int, at: Vector2i) -> void:
	var counts: int = side(sim.journey as JourneySwing)
	if on == counts:
		struck += 1
		_tell(sim, at, Journey.Second.HIT, struck)
	elif counts != 0 and struck > 0:
		struck -= 1
		_tell(sim, at, Journey.Second.FAILS)


func swings(sim: MineSim, _swing: JourneySwing) -> bool:
	return struck >= Journey.eased(sim, MANY)


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return Vector2i(Journey.SHAFT, way.places[number].y + ROW + 1)


## He pushes on the way to the side that counts, and on the way to the other one only as long as he
## does not reach its wall.
func press(sim: MineSim, way: Journey) -> Vector2i:
	var swing: JourneySwing = way as JourneySwing
	var wanted: int = side(swing)
	if wanted == 0 or swing.speed * float(wanted) >= 0.0:
		return push(swing, true)
	var fast: float = pace(swing.length_at(sim.cell))
	var there: float = width(swing, sim)
	var wall: float = WALL - HIS
	var hits: float = fast * sqrt(maxf(there * there - wall * wall, 0.0))
	return push(swing, hits <= SOFTLY)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(struck, MANY)


func save() -> Dictionary:
	return {"struck": struck}


func restore(data: Dictionary) -> void:
	struck = clampi(Loose.whole(data.get("struck", 0)), 0, MANY)
