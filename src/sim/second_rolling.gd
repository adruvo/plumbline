class_name SecondRolling
extends JourneySecond
## Iron, the lanes, and then: a great ball rolls along the floor of the place. With the other pole
## he draws it after him, with its own he drives it away. It has to come to rest where the light
## is, and it changes its pole each time.

const MANY: int = 9
const ROW: int = 15
const EDGES: Vector2 = Vector2(5.0, 11.0)
## Tiles a second it gains for each tile he is off, over how many tiles, and what it loses. Right
## over it he does nothing to it.
const FORCE: float = 4.8
const REACH: float = 5.0
const DRAGS: float = 1.9
const BOUNCE: float = 0.5
const NEAR: float = 0.75
const SLOW: float = 1.1
const STAYS: int = 40

var at: float = 8.0
var speed: float = 0.0
var pole: int = 1
## The column the light is at, ticks it has lain there, and how many it has done.
var light: int = 5
var lies: int = 0
var done: int = 0


func kind() -> int:
	return Kind.ROLLING


func begin(sim: MineSim, _way: Journey) -> void:
	_light_up(sim)


func _light_up(sim: MineSim) -> void:
	lies = 0
	pole = -pole
	for round: int in 9:
		light = sim.rng.range_int(int(EDGES.x), int(EDGES.y))
		if absf(float(light) - at) > 2.4:
			return


func is_near(sim: MineSim, way: Journey) -> bool:
	return sim.cell.y >= way.places[number].y + ROW - 2


## What it gains in a second when he hangs so many tiles to the right of it.
func gains(off: float, his: int) -> float:
	var share: float = maxf(1.0 - absf(off) / REACH, 0.0)
	return FORCE * share * off * (1.0 if his != pole else -1.0)


func update(sim: MineSim, way: Journey) -> bool:
	if is_near(sim, way):
		var off: float = float(sim.cell.x - way.places[number].x) - at
		speed += gains(off, (way as JourneyPoles).pole) * SECOND
	speed *= 1.0 - DRAGS * SECOND
	at += speed * SECOND
	if at < EDGES.x or at > EDGES.y:
		at = clampf(at, EDGES.x, EDGES.y)
		if absf(speed) > SLOW:
			_tell(sim, cell_of(way), Journey.Second.LAYS)
		speed *= -BOUNCE
	var rests: bool = absf(at - float(light)) <= NEAR and absf(speed) <= SLOW
	lies = lies + 1 if rests else 0
	if lies < STAYS:
		return false
	done += 1
	_tell(sim, cell_of(way), Journey.Second.HIT, done)
	_light_up(sim)
	return done >= Journey.eased(sim, MANY)


func cell_of(way: Journey) -> Vector2i:
	return way.places[number] + Vector2i(roundi(at), ROW)


## The other pole: he waits over the light. The same one: he goes to the far side of the ball until
## it rolls far enough by itself, and then stays right over it.
func goal(sim: MineSim, way: Journey) -> Vector2i:
	var poles: JourneyPoles = way as JourneyPoles
	var corner: Vector2i = way.places[number]
	if sim.cell.y < corner.y + ROW - 3:
		return poles.way_down(number)
	if poles.pole != pole:
		return corner + Vector2i(light, ROW - 2)
	var stops: float = at + speed / DRAGS
	var column: int = roundi(at)
	if absf(float(light) - stops) > NEAR * 0.7:
		column = clampi(roundi(at - signf(float(light) - stops) * 1.6), 3, 13)
	return corner + Vector2i(column, ROW - 2)


func press(sim: MineSim, way: Journey) -> Vector2i:
	return Vector2i.DOWN if sim.cell.y < way.places[number].y + ROW - 3 else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(done, MANY)


func save() -> Dictionary:
	return {"at": at, "pole": pole, "light": light, "done": done}


func restore(data: Dictionary) -> void:
	at = clampf(Loose.number(data.get("at", 8.0)), EDGES.x, EDGES.y)
	pole = -1 if Loose.whole(data.get("pole", 1)) < 0 else 1
	light = clampi(Loose.whole(data.get("light", 5)), int(EDGES.x), int(EDGES.y))
	done = clampi(Loose.whole(data.get("done", 0)), 0, MANY)
