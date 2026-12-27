class_name HeartBroken
extends HeartRule
## The heart of a faulted mine breaks when he touches it. Each half is a lump no miner carries: a
## tied line brings it up, see RigLodes. Both at the winch are the heart.


func take(sim: MineSim) -> bool:
	var pile: PackedInt32Array = PackedInt32Array()
	pile.resize(Tiles.ORE_COUNT)
	for side: int in [-1, 1]:
		var cell: Vector2i = sim.heart_home + Vector2i(side * HeartTable.HALF_ASIDE, 0)
		sim.rigging.lodes.put(cell, pile.duplicate(), 0, HeartTable.HALF)
	sim.count("hooked")
	sim.emit(MineSim.Ev.HEART_BROKEN, sim.cell)
	return false


## A half is at the winch.
static func half_home(sim: MineSim) -> void:
	sim.count("heart_halves")
	var home: int = sim.tally["heart_halves"]
	sim.emit(MineSim.Ev.HEART_HALF, sim.anchor, home)
	if home >= HeartTable.HALVES:
		MineHeart.won(sim)
