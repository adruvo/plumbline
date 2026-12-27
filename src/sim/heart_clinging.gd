class_name HeartClinging
extends HeartRule
## The heart of an iron mine sticks to the rock beside it. Who digs the walls away has it
## free.


static func walls(sim: MineSim) -> int:
	var many: int = 0
	for side: int in [-1, 1]:
		many += 1 if sim.world.is_solid(sim.cell.x + side, sim.cell.y) else 0
	return many


func pull(sim: MineSim) -> float:
	return 0.02 + HeartTable.CLING * float(walls(sim))


func rest(sim: MineSim) -> float:
	return REST if walls(sim) == 0 else 0.0


func beat(_sim: MineSim) -> void:
	pass
