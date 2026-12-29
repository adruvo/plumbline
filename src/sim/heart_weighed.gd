class_name HeartWeighed
extends HeartRule
## The heart of a faulted mine since 0.29.0: it breaks when he touches it, he carries the halves one
## by one into the pans of the last hall, and the beam brings them up, see JourneyScales. What
## strains it is how far the beam tips, and nothing else.


func take(sim: MineSim) -> bool:
	for side: int in [-1, 1]:
		var cell: Vector2i = sim.heart_home + Vector2i(side * HeartTable.HALF_ASIDE, -1)
		sim.items[MineWorld.index(cell.x, cell.y)] = RoomTable.Item.HALF
	sim.count("hooked")
	sim.emit(MineSim.Ev.HEART_BROKEN, sim.cell)
	return false


func pull(_sim: MineSim) -> float:
	return 0.0


func rest(_sim: MineSim) -> float:
	return 0.0


func looms(_sim: MineSim) -> float:
	return 0.0


func beat(_sim: MineSim) -> void:
	pass
