class_name SecondIngots
extends JourneySecond
## Iron, the crane: the plates are gone, and what they held up comes down. Now the magnet has to be
## there before the iron is: he catches it, one piece after the other.

const MANY: int = 13
const FALLS: int = 230
const FASTER: int = 6
const WIDE: float = 1.7
const FAR: int = 8
## Two that follow on each other are at least and at most so many tiles apart.
const APART: Vector2i = Vector2i(4, 10)
const NEXT: int = 26

## Tiles from the middle of the hall where the next one comes down, ticks it has been falling (below
## 0 it is not there yet), and those that were caught.
var spot: int = 0
var clock: int = -NEXT
var caught: int = 0


func kind() -> int:
	return Kind.INGOTS


func falls() -> int:
	return FALLS - FASTER * caught


func begin(sim: MineSim, way: Journey) -> void:
	# It was still on its way up with the last plate.
	(way as JourneyPoles).crane.lowers = 0
	_drop(sim)


func _drop(sim: MineSim) -> void:
	clock = -NEXT
	var before: int = spot
	for round: int in 8:
		spot = sim.rng.range_int(-FAR, FAR)
		var apart: int = absi(spot - before)
		if apart >= APART.x and apart <= APART.y:
			return


func cell_of(way: Journey) -> Vector2i:
	return Vector2i(Journey.SHAFT + spot, way.places[number].y + 4)


func update(sim: MineSim, way: Journey) -> bool:
	var crane: JourneyCrane = (way as JourneyPoles).crane
	crane.drive(way.wish.x if crane.is_worked(sim, way as JourneyPoles) else 0)
	clock += 1
	if clock == 0:
		_tell(sim, cell_of(way), Journey.Second.COMES)
	if clock < falls():
		return false
	if absf(crane.at - float(spot)) <= WIDE:
		caught += 1
		_tell(sim, cell_of(way), Journey.Second.HIT, caught)
	else:
		_tell(sim, cell_of(way) + Vector2i(0, 7), Journey.Second.FAILS)
	_drop(sim)
	return caught >= Journey.eased(sim, MANY)


## The levers have him while he stands in the cabin.
func leads(sim: MineSim, way: Journey, reel: bool) -> bool:
	var works: bool = (way as JourneyPoles).crane.is_worked(sim, way as JourneyPoles)
	return works and not reel and way.wish.y >= 0


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return way.marked(number, "q")[0]


func press(_sim: MineSim, way: Journey) -> Vector2i:
	var crane: JourneyCrane = (way as JourneyPoles).crane
	var off: float = float(spot) - crane.at - crane.speed * 0.55
	return Vector2i(signi(roundi(off * 1.2)), 0)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(caught, MANY)


func save() -> Dictionary:
	return {"spot": spot, "caught": caught}


func restore(data: Dictionary) -> void:
	spot = clampi(Loose.whole(data.get("spot", 0)), -FAR, FAR)
	caught = clampi(Loose.whole(data.get("caught", 0)), 0, MANY)
