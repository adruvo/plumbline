class_name JourneyChannel
extends RefCounted
## Where the channels of JourneyForge run: for the chalk marks on the wall and for the bot. Static
## functions.

## Ticks a drop falls from the pot of the third place to the chain.
const FALLS: int = 7 * LavaFlow.STEP


## The cells of the channel that is asked for now.
static func cells(way: JourneyForge, number: int) -> Array[Vector2i]:
	var first: Array[Vector2i] = way.marked(number, "+").duplicate()
	first.append_array(way.marked(number, "%"))
	if number == JourneyForge.HALL:
		return first.filter(
			func(cell: Vector2i) -> bool:
				var side: int = signi(cell.x - Journey.SHAFT)
				return side == 0 or way.filled[number * 2 + (side + 1) / 2] < JourneyForge.NEEDS
		)
	var branch: Array[Vector2i] = way.marked(number, "*")
	if branch.is_empty() or way.filled[number * 2] < JourneyForge.NEEDS:
		return first
	var top: int = branch[0].y
	var both: Array[Vector2i] = first.filter(func(cell: Vector2i) -> bool: return cell.y < top)
	both.append_array(branch)
	return both


## The next cell that is still shut, or the lever when the lava can run.
static func next_cell(way: JourneyForge, sim: MineSim, number: int, lever: Vector2i) -> Vector2i:
	var best: Vector2i = lever
	var least: int = 1 << 20
	for cell: Vector2i in cells(way, number):
		if not sim.world.is_solid(cell.x, cell.y):
			continue
		var far: int = (cell.y - way.places[number].y) * 100 + absi(cell.x - sim.cell.x)
		if number == JourneyForge.HALL and cell.x > Journey.SHAFT:
			far += 1 << 14
		if far < least:
			least = far
			best = cell
	return best


## A drop that leaves the pot now meets a mould that is still empty.
static func is_time(way: JourneyForge) -> bool:
	var column: float = 6.0
	var rolls: float = float(FALLS + 2) / float(JourneyForge.ROLLS)
	var which: int = way.nearest(column - rolls)
	var off: float = way.mould_at(which) + rolls - column
	return absf(off) < 0.3 and not way.cast.has(which) and not JourneyForge.is_cracked(which)
