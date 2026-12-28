class_name SecondPulse
extends JourneySecond
## Iron, the turning lanes: they turn faster now, and a spark sits at one end of one of them. He
## rides from spark to spark, and has to be under way before the lanes turn again.

const MANY: int = 9
const TURNS: int = 170
const TOP: int = 3
const FOOT: int = 13

## Lane of the spark and whether it sits at the lower end.
var lane: int = 0
var low: bool = true
var ridden: int = 0


func kind() -> int:
	return Kind.PULSE


func begin(_sim: MineSim, way: Journey) -> void:
	(way as JourneyPoles).turn = 0


## The cell the spark sits in, or the other end of its lane.
func end_of(way: Journey, foot: bool) -> Vector2i:
	return way.places[number] + Vector2i(4 if lane == 0 else 12, FOOT if foot else TOP)


func update(sim: MineSim, way: Journey) -> bool:
	var poles: JourneyPoles = way as JourneyPoles
	poles.pulse(sim, TURNS)
	var rides: bool = poles.lane_at(number, sim.cell) == lane
	var goal_row: int = end_of(way, low).y + (-1 if low else 1)
	if not (rides and sim.cell.y == goal_row and poles.way_of(number, lane) == (1 if low else -1)):
		return false
	_tell(sim, end_of(way, low), Journey.Second.HIT, ridden + 1)
	ridden += 1
	low = not low
	lane = 1 - lane if ridden % 3 != 0 else lane
	return ridden >= Journey.eased(sim, MANY)


func goal(sim: MineSim, way: Journey) -> Vector2i:
	var poles: JourneyPoles = way as JourneyPoles
	if poles.lane_at(number, sim.cell) == lane:
		return _here(sim, way)
	return end_of(way, not low)


## Into the lane when it goes the right way and there is time to get through.
func press(sim: MineSim, way: Journey) -> Vector2i:
	var poles: JourneyPoles = way as JourneyPoles
	var down: int = 1 if low else -1
	if poles.lane_at(number, sim.cell) == lane:
		return Vector2i.ZERO
	var time: bool = TURNS - poles.turn > 9 * JourneyPoles.CARRY + 12
	return Vector2i(0, down) if poles.way_of(number, lane) == down and time else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(ridden, MANY)


func next() -> int:
	return Kind.TOWERS


func save() -> Dictionary:
	return {"lane": lane, "low": low, "ridden": ridden}


func restore(data: Dictionary) -> void:
	lane = clampi(Loose.whole(data.get("lane", 0)), 0, 1)
	low = data.get("low", true) == true
	ridden = clampi(Loose.whole(data.get("ridden", 0)), 0, MANY)
