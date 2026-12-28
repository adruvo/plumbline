class_name SecondThieves
extends JourneySecond
## Faulted, first scales: it is level, and rats come down the chains of the pans to carry ore away.
## He drives them off by being there. What they get away with he has to weigh in again.

const MANY: int = 14
const ROWS_DOWN: float = 5.0
## Rows a second they come down with, and what each that was driven off adds.
const SPEED: float = 1.55
const FASTER: float = 0.07
const CLIMBS: float = 1.3
const EVERY: int = 125
const BITE: int = 2
const NEAR: float = 1.6

## The rats as (side, rows under the roof, 1 with something in its mouth).
var rats: Array[Vector3] = []
var driven: int = 0

var _wait: int = 90
var _level: int = 0


func kind() -> int:
	return Kind.THIEVES


static func column(way: Journey, number: int, side: float) -> int:
	return way.places[number].x + (2 if side < 0.0 else 14)


func at_cell(way: Journey, rat: Vector3) -> Vector2i:
	return Vector2i(column(way, number, rat.x), way.places[number].y + 1 + roundi(rat.y))


func many(sim: MineSim) -> int:
	return Journey.eased(sim, MANY)


func update(sim: MineSim, way: Journey) -> bool:
	var scales: JourneyScales = way as JourneyScales
	_wait -= 1
	var need: int = many(sim)
	if _wait <= 0 and driven + rats.size() < need:
		_wait = maxi(EVERY - driven * 4, 70)
		var side: float = -1.0 if sim.rng.chance(0.5) else 1.0
		rats.append(Vector3(side, 0.0, 0.0))
		_tell(sim, at_cell(way, rats[-1]), Journey.Second.COMES)
	for at: int in range(rats.size() - 1, -1, -1):
		_move(sim, scales, at)
	scales.weigh_in(sim, number)
	_level = _level + 1 if absi(scales.gap(sim, number)) <= JourneyScales.LEVEL else 0
	return driven >= need and rats.is_empty() and _level > JourneyScales.LEVEL_TICKS


func _move(sim: MineSim, way: JourneyScales, at: int) -> void:
	var rat: Vector3 = rats[at]
	var spot: Vector2 = Vector2(at_cell(way, rat)) - Vector2(sim.cell)
	if spot.length() <= NEAR:
		driven += 1
		if rat.z > 0.0:
			way.pile(number, int(rat.x), BITE)
		_tell(sim, at_cell(way, rat), Journey.Second.HIT, driven)
		rats.remove_at(at)
		return
	if rat.z > 0.0:
		rat.y -= CLIMBS * SECOND
		if rat.y <= 0.0:
			_tell(sim, at_cell(way, rat), Journey.Second.LOST)
			driven += 1
			rats.remove_at(at)
			return
	else:
		rat.y += (SPEED + FASTER * float(driven)) * SECOND
		if rat.y >= ROWS_DOWN:
			rat.z = 1.0
			way.pile(number, int(rat.x), -BITE)
			_tell(sim, at_cell(way, rat), Journey.Second.TAKES)
	rats[at] = rat


func goal(sim: MineSim, way: Journey) -> Vector2i:
	var best: Vector3 = Vector3.ZERO
	for rat: Vector3 in rats:
		if best == Vector3.ZERO or rat.y + 9.0 * rat.z > best.y + 9.0 * best.z:
			best = rat
	if best != Vector3.ZERO:
		return at_cell(way, best)
	var scales: JourneyScales = way as JourneyScales
	if absi(scales.gap(sim, number)) > JourneyScales.LEVEL and sim.cargo_count() > 0:
		return scales.pan_goal(sim, number)
	if driven >= many(sim) and absi(scales.gap(sim, number)) > JourneyScales.LEVEL:
		# He has to dig for more first.
		return Vector2i(-1, -1)
	return Vector2i(Journey.SHAFT, way.places[number].y + 3)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(mini(driven, MANY), MANY)


func next() -> int:
	return Kind.TOAD


func save() -> Dictionary:
	var all: Array = []
	for rat: Vector3 in rats:
		all.append([rat.x, rat.y, rat.z])
	return {"rats": all, "driven": driven}


func restore(data: Dictionary) -> void:
	driven = clampi(Loose.whole(data.get("driven", 0)), 0, MANY)
	for raw: Variant in Loose.list(data.get("rats", [])):
		var one: Array = Loose.list(raw)
		if one.size() == 3:
			rats.append(
				Vector3(
					signf(Loose.number(one[0]) + 0.1), Loose.number(one[1]), Loose.number(one[2])
				)
			)
