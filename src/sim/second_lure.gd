class_name SecondLure
extends JourneySecond
## Iron, three lanes: crabs of iron come for him along the floor, and each has a pole too. He leads
## them under a lane of the other pole, and it throws them up against the roof.

const MANY: int = 9
const ROW: int = 13
const EDGES: Vector2i = Vector2i(3, 17)
## Tiles a second it runs, what each more adds, and ticks it lies there after it had him.
const SPEED: float = 3.4
const FASTER: float = 0.22
const LIES: int = 90
const COMES: int = 40
const THROWN: int = 34

## Its pole, the column it is in, the lane it is thrown up in and ticks of that.
var pole: int = 1
var at: float = 3.0
var lane: int = -1
var flies: int = 0
var thrown: int = 0

var _rests: int = COMES


func kind() -> int:
	return Kind.LURE


func begin(sim: MineSim, way: Journey) -> void:
	_come(sim, way)


func _come(sim: MineSim, way: Journey) -> void:
	lane = -1
	flies = 0
	_rests = COMES
	pole = -pole
	var left: bool = sim.cell.x - way.places[number].x > 10
	at = float(EDGES.x if left else EDGES.y)
	_tell(sim, cell_of(way), Journey.Second.COMES)


func cell_of(way: Journey) -> Vector2i:
	return way.places[number] + Vector2i(roundi(at), ROW + 1)


func is_resting() -> bool:
	return _rests > 0


func update(sim: MineSim, way: Journey) -> bool:
	var poles: JourneyPoles = way as JourneyPoles
	if lane >= 0:
		flies += 1
		if flies < THROWN:
			return false
		thrown += 1
		_tell(sim, cell_of(way) - Vector2i(0, 9), Journey.Second.HIT, thrown)
		if thrown >= Journey.eased(sim, MANY):
			return true
		_come(sim, way)
		return false
	if _rests > 0:
		_rests -= 1
		return false
	var off: float = float(sim.cell.x - way.places[number].x) - at
	var step: float = (SPEED + FASTER * float(thrown)) * SECOND
	at = clampf(at + clampf(off, -step, step), float(EDGES.x), float(EDGES.y))
	var over: int = poles.lane_at(number, Vector2i(cell_of(way).x, way.places[number].y + 12))
	if over >= 0 and poles.plate(number, over) != pole and absf(off) > 1.4:
		lane = over
		_tell(sim, cell_of(way), Journey.Second.SHOOTS)
	elif absf(off) < 0.8 and sim.cell.y >= way.places[number].y + ROW - 1:
		# It has him: it turns his pole round and lets go.
		poles.pole = -poles.pole
		_rests = LIES
		at = float(EDGES.x if at > 10.0 else EDGES.y)
		_tell(sim, sim.cell, Journey.Second.FAILS)
	return false


## With the pole of the lane it stands under he is not drawn up himself.
func goal(sim: MineSim, way: Journey) -> Vector2i:
	var poles: JourneyPoles = way as JourneyPoles
	var place: Vector2i = way.places[number]
	if poles.pole == pole and lane < 0:
		return way.marked(number, "k")[0] + Vector2i.DOWN
	var wanted: int = EDGES.y - 1 if at < float(sim.cell.x - place.x) else EDGES.x + 1
	# Only the lane in the middle has its pole for every second one.
	return Vector2i(place.x + wanted, place.y + ROW)


func press(_sim: MineSim, way: Journey) -> Vector2i:
	return Vector2i.UP if (way as JourneyPoles).pole == pole and lane < 0 else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(thrown, MANY)


func next() -> int:
	return Kind.VOLLEY


func save() -> Dictionary:
	return {"pole": pole, "at": at, "thrown": thrown}


func restore(data: Dictionary) -> void:
	pole = -1 if Loose.whole(data.get("pole", 1)) < 0 else 1
	at = clampf(Loose.number(data.get("at", 3.0)), float(EDGES.x), float(EDGES.y))
	thrown = clampi(Loose.whole(data.get("thrown", 0)), 0, MANY)
