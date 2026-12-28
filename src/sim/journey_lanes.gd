class_name JourneyLanes
extends RefCounted
## The way through the lanes of an iron mine, for whoever plays by himself: which lane comes next,
## and when the anvil has to turn his pole. Static functions on JourneyPoles.

const NONE: Vector2i = Vector2i(-1, -1)


## Where he goes next: over a lane, under one, or to the anvil.
static func goal(way: JourneyPoles, sim: MineSim, number: int) -> Vector2i:
	var shut: Array[Vector2i] = way.left(number)
	if shut.is_empty():
		return NONE
	var top: bool = is_over(way, sim.cell, number)
	var from: int = _state(top, way.pole)
	var first: Vector2i = _search(way, number, from, shut)
	if first == NONE:
		# With this pole nothing here goes on: the lanes turn by themselves, he waits.
		return _wait_at(way, number, top)
	return first


static func is_over(way: JourneyPoles, cell: Vector2i, number: int) -> bool:
	return cell.y < way.area(number).get_center().y - 1


static func _state(top: bool, pole: int) -> int:
	return (2 if top else 0) + (1 if pole > 0 else 0)


## Over and under the lanes with both poles are four states: the first step of the shortest way to a
## lane with a clamp that is shut.
static func _search(way: JourneyPoles, number: int, from: int, shut: Array[Vector2i]) -> Vector2i:
	var queue: Array[int] = [from]
	var firsts: Dictionary[int, Vector2i] = {from: NONE}
	while not queue.is_empty():
		var state: int = queue.pop_front()
		var top: bool = state >= 2
		var pole: int = 1 if state % 2 == 1 else -1
		for lane: int in JourneyPoles.PLATES[number].size():
			var down: bool = way.plate(number, lane) == pole
			if down != top:
				continue
			var step: Vector2i = _mouth(way, number, lane, top)
			var first: Vector2i = step if firsts[state] == NONE else firsts[state]
			if _has_clamp(way, number, lane, "o" if down else "u", shut):
				return first
			var next: int = _state(not top, pole)
			if not firsts.has(next):
				firsts[next] = first
				queue.append(next)
		var anvil: Vector2i = _anvil(way, number, top)
		var turned: int = _state(top, -pole)
		if anvil != NONE and not firsts.has(turned):
			firsts[turned] = anvil if firsts[state] == NONE else firsts[state]
			queue.append(turned)
	return NONE


static func _has_clamp(
	way: JourneyPoles, number: int, lane: int, mark: String, shut: Array[Vector2i]
) -> bool:
	for cell: Vector2i in shut:
		if way.mark_at(number, cell) != mark:
			continue
		for side: int in [-1, 1]:
			if way.lane_at(number, cell + Vector2i(side, 0)) == lane:
				return true
	return false


## The first cell in a lane, from over it or from under it.
static func _mouth(way: JourneyPoles, number: int, lane: int, top: bool) -> Vector2i:
	var cells: Array[Vector2i] = way.marked(number, JourneyPoles.LANES[lane])
	return cells[1] if top else cells[-2]


## The cell beside the anvil on this side of the lanes.
static func _anvil(way: JourneyPoles, number: int, top: bool) -> Vector2i:
	for cell: Vector2i in way.marked(number, "k"):
		if is_over(way, cell, number) == top:
			return cell + (Vector2i.UP if top else Vector2i.DOWN)
	return NONE


static func _wait_at(way: JourneyPoles, number: int, top: bool) -> Vector2i:
	var area: Rect2i = way.area(number)
	return Vector2i(Journey.SHAFT, area.position.y + 2 if top else area.end.y - 3)
