class_name HunterRoad
extends RefCounted
## The way of a beast to a rattle: steps from every cell around it that it can push through, through
## water, round lava, wood and boulders. Static functions on a MineSim, see MineHunter and JobRules.

## Columns and rows around the rattle that are looked at.
const REACH: Vector2i = Vector2i(15, 11)
const WAYS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]


## Steps to the goal from every cell a beast can come from.
static func to(sim: MineSim, goal: Vector2i) -> Dictionary[Vector2i, int]:
	var steps: Dictionary[Vector2i, int] = {goal: 0}
	var line: Array[Vector2i] = [goal]
	var next: int = 0
	while next < line.size():
		var cell: Vector2i = line[next]
		next += 1
		for way: Vector2i in WAYS:
			var on: Vector2i = cell + way
			var gap: Vector2i = (on - goal).abs()
			if steps.has(on) or gap.x > REACH.x or gap.y > REACH.y:
				continue
			if MineHunter.passes(sim, on, true):
				steps[on] = steps[cell] + 1
				line.append(on)
	return steps


## The cell beside this one that is a step nearer, the cell itself when there is none.
static func nearer(sim: MineSim, steps: Dictionary[Vector2i, int], at: Vector2i) -> Vector2i:
	for way: Vector2i in WAYS:
		var on: Vector2i = at + way
		var is_nearer: bool = steps.get(on, INF) < steps.get(at, INF)
		if is_nearer and on != sim.cell and MineHunter.passes(sim, on, true):
			return on
	return at


## Whole rock on one of the ways, at least so far from the goal, the nearest to the wanted cell.
## (-1, -1) when there is none.
static func den(
	sim: MineSim, steps: Dictionary[Vector2i, int], wanted: Vector2i, far: int
) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var nearest: int = 1 << 20
	for cell: Vector2i in steps:
		var gap: Vector2i = (cell - wanted).abs()
		var is_rock: bool = sim.world.is_solid(cell.x, cell.y)
		if steps[cell] >= far and is_rock and gap.x + gap.y < nearest:
			nearest = gap.x + gap.y
			best = cell
	return best
