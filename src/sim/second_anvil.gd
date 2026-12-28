class_name SecondAnvil
extends JourneySecond
## Burning, the chain: the castings lie on the anvil now, as long as the place. Where one glows it
## is still soft: he hangs over that spot and strikes down before it is dark.

const MANY: int = 26
const LIGHT: int = 138
const FASTER: int = 2
const SPOTS: PackedInt32Array = [4, 6, 8, 10, 12]

## Which of the spots glows, for how many ticks it has, and the good strokes.
var spot: int = 2
var clock: int = 0
var struck: int = 0
## Ticks since the last stroke, for the picture.
var since: int = 99


func kind() -> int:
	return Kind.ANVIL


func glows_for() -> int:
	return LIGHT - FASTER * struck


func cell_of(way: Journey, which: int) -> Vector2i:
	var row: int = (way as JourneyForge).floor_of(number)
	return Vector2i(way.places[number].x + SPOTS[which], row)


func update(sim: MineSim, way: Journey) -> bool:
	since += 1
	clock += 1
	if clock == 1:
		_tell(sim, cell_of(way, spot), Journey.Second.COMES)
	if clock >= glows_for():
		struck = maxi(struck - 1, 0)
		_tell(sim, cell_of(way, spot), Journey.Second.MISSES)
		_next(sim)
	return struck >= Journey.eased(sim, MANY)


func _next(sim: MineSim) -> void:
	clock = 0
	var before: int = spot
	while absi(spot - before) < 2:
		spot = sim.rng.range_int(0, SPOTS.size() - 1)


func leads(sim: MineSim, way: Journey, _reel: bool) -> bool:
	if way.wish != Vector2i.DOWN or sim.cell.y != cell_of(way, 0).y:
		return false
	if since < 12:
		return true
	since = 0
	if sim.cell == cell_of(way, spot):
		struck += 1
		_tell(sim, sim.cell, Journey.Second.HIT, struck)
		_next(sim)
	else:
		_tell(sim, sim.cell, Journey.Second.TURNS)
	return true


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return cell_of(way, spot)


func press(_sim: MineSim, _way: Journey) -> Vector2i:
	return Vector2i.DOWN if since >= 12 else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(struck, MANY)


func next() -> int:
	return Kind.QUENCH


func save() -> Dictionary:
	return {"spot": spot, "struck": struck}


func restore(data: Dictionary) -> void:
	spot = clampi(Loose.whole(data.get("spot", 2)), 0, SPOTS.size() - 1)
	struck = clampi(Loose.whole(data.get("struck", 0)), 0, MANY)
