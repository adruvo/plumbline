class_name HeartListening
extends HeartRule
## The heart of a living mine listens. Who moves while it beats strains the cable hard, who stands
## still does not.


## Ticks until it beats again.
static func next_beat(sim: MineSim) -> int:
	var every: int = MineLiving.beat_ticks(sim)
	return every - sim.ticks % every


func pull(_sim: MineSim) -> float:
	return HeartTable.SOFT_PULL


func rest(_sim: MineSim) -> float:
	return HeartTable.SOFT_REST


func looms(_sim: MineSim) -> float:
	return HeartTable.CAUGHT


func beat(sim: MineSim) -> void:
	if sim.move_left > 0:
		sim.count("caught")
		MineHeart.jerk(sim, HeartTable.CAUGHT)
