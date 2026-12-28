class_name SecondSlag
extends JourneySecond
## Burning, the first mould: the pot tips by itself now, and there is slag in it. His lever moves a
## tongue under the spout: what is bright belongs into the mould, what is dark onto the heap.

const MANY: int = 30
const FIRST: int = 92
const FASTER: int = 1
const LEAST: int = 60
const LOSES: int = 2
const DOUBLES: float = 0.4

## The lump that falls and the one after it, the side of the tongue (1: the mould), ticks it has
## been falling, and those that went the right way.
var bright: bool = true
var then: bool = false
var tongue: int = 1
var clock: int = 0
var sorted: int = 0


func kind() -> int:
	return Kind.SLAG


func falls() -> int:
	return maxi(FIRST - FASTER * sorted, LEAST)


func update(sim: MineSim, way: Journey) -> bool:
	clock += 1
	if clock == 1:
		_tell(sim, way.marked(number, "s")[0], Journey.Second.COMES)
	if clock < falls():
		return false
	clock = 0
	var at: Vector2i = way.marked(number, "s")[0] + Vector2i(tongue * 2, 5)
	if bright == (tongue > 0):
		sorted += 1
		_tell(sim, at, Journey.Second.HIT, sorted)
	else:
		sorted = maxi(sorted - LOSES, 0)
		_tell(sim, at, Journey.Second.FAILS)
	bright = then
	then = bright if sim.rng.chance(DOUBLES) else not bright
	return sorted >= Journey.eased(sim, MANY)


func leads(sim: MineSim, way: Journey, _reel: bool) -> bool:
	var pull: int = (way as JourneyForge).pulls(sim, number)
	if pull == 2:
		tongue = -tongue
		_tell(sim, sim.cell, Journey.Second.TURNS)
	return pull > 0


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return (way as JourneyForge).stand(number)


func press(_sim: MineSim, way: Journey) -> Vector2i:
	var forge: JourneyForge = way as JourneyForge
	var right: bool = bright == (tongue > 0)
	return Vector2i.ZERO if right or forge.is_held() else forge.lever_way(number)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(sorted, MANY)


func next() -> int:
	return Kind.LADLE


func save() -> Dictionary:
	return {"bright": bright, "then": then, "tongue": tongue, "sorted": sorted}


func restore(data: Dictionary) -> void:
	bright = data.get("bright", true) == true
	then = data.get("then", false) == true
	tongue = -1 if Loose.whole(data.get("tongue", 1)) < 0 else 1
	sorted = clampi(Loose.whole(data.get("sorted", 0)), 0, MANY)
