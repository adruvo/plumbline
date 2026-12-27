class_name RigBench
extends RefCounted
## Mines and hands for the tests of the rigging.

const X: int = MineWorld.SHAFT_X
const DOWN: Vector2i = Vector2i.DOWN


static func sim_in(
	ground: int = Tiles.STONE, cable: int = CableTable.LINE, rig: int = 1
) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(ground)
	var kit: Dictionary = {"cable": 5, "drill": 5, "tank": 5, "bag": 3, "pitons": 3, "rig": rig}
	var sim: MineSim = MineSim.new(1, kit, world, cable)
	sim.goal_layer = 9
	sim.blind = true
	return sim


## Digs and walks this many cells and stands still in between.
static func go(sim: MineSim, move: Vector2i, cells: int) -> void:
	for cell: int in cells:
		var from: Vector2i = sim.cell
		for tick: int in 400:
			sim.step(move if sim.cell == from else Vector2i.ZERO, false, false, false)
			if sim.cell != from and sim.move_left == 0:
				break


static func press(sim: MineSim, times: int = 1) -> void:
	for time: int in times:
		sim.step(Vector2i.ZERO, false, true, false)


static func reel(sim: MineSim, cells: int) -> int:
	var ticks: int = 0
	for cell: int in cells:
		var from: Vector2i = sim.cell
		for tick: int in 400:
			sim.step(Vector2i.ZERO, sim.cell == from, false, false)
			ticks += 1
			if sim.cell != from and sim.move_left == 0:
				break
	return ticks


## A shaft with a gallery in it: down, to the side and down again.
static func bent(ground: int = Tiles.STONE, cable: int = CableTable.LINE, rig: int = 1) -> MineSim:
	var sim: MineSim = sim_in(ground, cable, rig)
	go(sim, DOWN, 8)
	go(sim, Vector2i.RIGHT, 4)
	go(sim, DOWN, 6)
	return sim
