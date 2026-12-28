class_name SecondEel
extends JourneySecond
## Drowned, the twins: something lives in the water. He drains the tub it is in, and it goes over
## into the other one. In between it leaps at whoever stands at a wheel.

const FLIGHTS: int = 4
const LOW: float = 1.3
## Ticks from one leap to the next, how long it can be seen coming, and how far it throws him back.
const EVERY: int = 260
const WARNS: int = 60
const THROWS: float = 2.4

## The tub it is in, 1 or 2, how often it has fled, and ticks since its last leap.
var tub: int = 1
var flights: int = 0
var clock: int = 0


func kind() -> int:
	return Kind.EEL


func begin(_sim: MineSim, way: Journey) -> void:
	var locks: JourneyLocks = way as JourneyLocks
	tub = 1 if locks.levels[1] >= locks.levels[2] else 2


func is_coming() -> bool:
	return clock >= EVERY - WARNS


## The cells it leaps to: everything at the height of the wheels.
static func is_hit(way: Journey, number: int, cell: Vector2i) -> bool:
	var row: int = cell.y - way.places[number].y
	return row >= 3


func update(sim: MineSim, way: Journey) -> bool:
	var locks: JourneyLocks = way as JourneyLocks
	clock += 1
	var spot: Vector2i = Vector2i(locks.buoy_at(tub).x, locks.surface(tub))
	if clock == EVERY - WARNS:
		_tell(sim, spot, Journey.Second.WARNS)
	if clock >= EVERY:
		clock = 0
		if is_hit(way, number, sim.cell):
			locks.levels[tub] = minf(locks.levels[tub] + THROWS, JourneyLocks.full(tub))
			locks.levels[3 - tub] = JourneyLocks.full(tub) - locks.levels[tub]
			_tell(sim, sim.cell, Journey.Second.FAILS)
		else:
			_tell(sim, spot, Journey.Second.MISSES)
	if locks.levels[tub] > LOW:
		return false
	flights += 1
	tub = 3 - tub
	clock = 0
	_tell(sim, spot, Journey.Second.HIT, flights)
	return flights >= Journey.eased(sim, FLIGHTS)


## The wheels let into the left and into the right tub: he stands over the one that gets the water.
func goal(sim: MineSim, way: Journey) -> Vector2i:
	var column: int = 14 if tub == 1 else 2
	if is_coming() and clock > EVERY - WARNS + 14:
		return Vector2i(sim.cell.x, way.places[number].y + 1)
	return way.places[number] + Vector2i(column, 3)


func press(sim: MineSim, way: Journey) -> Vector2i:
	if sim.cell.y != way.places[number].y + 3:
		return Vector2i.ZERO
	return Vector2i.RIGHT if tub == 1 else Vector2i.LEFT


func progress(_way: Journey) -> Vector2i:
	return Vector2i(flights, FLIGHTS)


func next() -> int:
	return Kind.MARK


func save() -> Dictionary:
	return {"tub": tub, "flights": flights}


func restore(data: Dictionary) -> void:
	tub = clampi(Loose.whole(data.get("tub", 1)), 1, 2)
	flights = clampi(Loose.whole(data.get("flights", 0)), 0, FLIGHTS)
