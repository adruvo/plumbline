class_name SecondVolley
extends JourneySecond
## Iron, three lanes, and then: the walls spit iron. What has his own pole flies past him, what has
## the other one hits. He stays at the anvil and turns his pole in time.

const MANY: int = 26
const FIRST: int = 140
const FASTER: int = 4
const LEAST: int = 74
const LOSES: int = 2
const DOUBLES: float = 0.3

## The pole of the volley that comes, the one after it, ticks since the last one, and those that
## missed him.
var pole: int = 1
var after_it: int = -1
var clock: int = 0
var passed: int = 0


func kind() -> int:
	return Kind.VOLLEY


func every() -> int:
	return maxi(FIRST - FASTER * passed, LEAST)


func update(sim: MineSim, way: Journey) -> bool:
	clock += 1
	if clock == 1:
		_tell(sim, sim.cell, Journey.Second.COMES)
	if clock < every():
		return false
	clock = 0
	if (way as JourneyPoles).pole == pole:
		passed += 1
		_tell(sim, sim.cell, Journey.Second.HIT, passed)
	else:
		passed = maxi(passed - LOSES, 0)
		_tell(sim, sim.cell, Journey.Second.FAILS)
	pole = after_it
	after_it = pole if sim.rng.chance(DOUBLES) else -pole
	return passed >= Journey.eased(sim, MANY)


func _anvil(way: Journey) -> Vector2i:
	return way.marked(number, "k")[0] + Vector2i.DOWN


## Over the lanes he has to get down first.
func _is_over(sim: MineSim, way: Journey) -> bool:
	return sim.cell.y < _anvil(way).y - 1


func goal(sim: MineSim, way: Journey) -> Vector2i:
	return (way as JourneyPoles).way_down(number) if _is_over(sim, way) else _anvil(way)


func press(sim: MineSim, way: Journey) -> Vector2i:
	if _is_over(sim, way):
		return Vector2i.DOWN
	return Vector2i.UP if (way as JourneyPoles).pole != pole else Vector2i.ZERO


func progress(_way: Journey) -> Vector2i:
	return Vector2i(passed, MANY)


func save() -> Dictionary:
	return {"pole": pole, "after": after_it, "passed": passed}


func restore(data: Dictionary) -> void:
	pole = -1 if Loose.whole(data.get("pole", 1)) < 0 else 1
	after_it = -1 if Loose.whole(data.get("after", -1)) < 0 else 1
	passed = clampi(Loose.whole(data.get("passed", 0)), 0, MANY)
