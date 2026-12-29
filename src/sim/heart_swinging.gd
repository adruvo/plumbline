class_name HeartSwinging
extends HeartRule
## The heart of a hollow mine swings: what counts is how much cable hangs free under the last bend
## or piton. On a long one it does not come to rest.


static func hangs_free(sim: MineSim) -> float:
	return Vector2(sim.rope.points[-1] - sim.rope.end).length() / float(CableRope.UNIT)


func pull(sim: MineSim) -> float:
	var free: float = minf(hangs_free(sim), HeartTable.SWING_MOST)
	return 0.03 + HeartTable.SWING * maxf(free - HeartTable.CALM_LENGTH, 0.0)


func rest(sim: MineSim) -> float:
	return REST if hangs_free(sim) <= HeartTable.CALM_LENGTH else HeartTable.SWING_REST


func looms(sim: MineSim) -> float:
	var way: JourneySwing = sim.journey as JourneySwing
	return JourneySwing.JERK if way != null and way.ball_waits(sim) else 0.0


func beat(_sim: MineSim) -> void:
	pass
