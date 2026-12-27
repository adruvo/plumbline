class_name JobWords
extends RefCounted
## What the panel under the purse and the slips say about a job, read from the sim.
## Static functions.


## How far he is: rows, pieces, or metres to the place while he has not been there.
static func progress(sim: MineSim, slip: JobSlip) -> String:
	if slip.lost:
		return _tr("JOB_IS_LOST")
	if slip.is_done():
		return _tr("JOB_IS_DONE")
	match slip.kind:
		JobTable.Kind.PLUMB:
			return (
				"%d / %d m"
				% [mini(sim.cell.y, slip.spot.y) + 1 + sim.depth_offset, metres(sim, slip)]
			)
		JobTable.Kind.DARK:
			return "%d / %d" % [mini(JobRules.brought(sim), slip.need), slip.need]
		JobTable.Kind.STAR:
			return "+%d" % JobRules.star_pay(slip)
		JobTable.Kind.BELL, JobTable.Kind.KNOCK:
			return _tr("JOB_HOME") if sim.haul.item > 0 else where(sim, slip)
		JobTable.Kind.BIT:
			if sim.board.edge == 0:
				return where(sim, slip)
		JobTable.Kind.TRAP, JobTable.Kind.WHEEL:
			return where(sim, slip)
		JobTable.Kind.LUMP:
			return _tr("JOB_CLIMBS") if RigJobs.is_on_its_way(sim) else where(sim, slip)
		JobTable.Kind.ROPE:
			if slip.have == 0:
				return where(sim, slip)
	return "%d / %d" % [slip.have, slip.need]


static func share(sim: MineSim, slip: JobSlip) -> float:
	match slip.kind:
		JobTable.Kind.PLUMB:
			if slip.have == 0:
				return clampf(float(sim.cell.y + 1) / float(slip.spot.y + 1), 0.0, 1.0)
		JobTable.Kind.DARK:
			return clampf(float(JobRules.brought(sim)) / float(slip.need), 0.0, 1.0)
		JobTable.Kind.STAR, JobTable.Kind.KNOCK, JobTable.Kind.TRAP:
			if slip.total > 0 and slip.have == 0:
				return float(slip.left) / float(slip.total)
	return clampf(float(slip.have) / float(maxi(slip.need, 1)), 0.0, 1.0)


## The one number that can spoil it, "" for none.
static func spoils(sim: MineSim, slip: JobSlip) -> String:
	if slip.lost or slip.is_done():
		return ""
	match slip.kind:
		JobTable.Kind.PLUMB:
			var bends: int = JobRules.bends(sim)
			return _tr("JOB_BENDS").format({"now": bends, "most": JobRules.PLUMB_BENDS})
		JobTable.Kind.KNOCK, JobTable.Kind.TRAP:
			var runs: bool = slip.kind == JobTable.Kind.KNOCK or slip.runs
			if runs and sim.haul.item == 0:
				var seconds: int = slip.left / Loadout.TICKS_PER_SECOND
				return "%d:%02d" % [seconds / 60, seconds % 60]
		JobTable.Kind.BELL:
			if sim.haul.item == RoomTable.Item.BELL:
				return _tr("JOB_PULLS")
		JobTable.Kind.LUMP:
			if RigJobs.hangs_still(sim):
				return _tr("JOB_STUCK")
		JobTable.Kind.DIGGER:
			if sim.board.engine.z > 0 and is_close(sim, slip):
				return _tr("JOB_TOO_FAR")
	return ""


static func is_close(sim: MineSim, slip: JobSlip) -> bool:
	match slip.kind:
		JobTable.Kind.PLUMB:
			return JobRules.bends(sim) > JobRules.PLUMB_BENDS
		JobTable.Kind.KNOCK:
			return slip.left < 15 * Loadout.TICKS_PER_SECOND
		JobTable.Kind.BELL:
			return sim.haul.item > 0
		JobTable.Kind.LUMP:
			return RigJobs.hangs_still(sim)
		JobTable.Kind.DIGGER:
			var gap: Vector2i = sim.cell - Vector2i(sim.board.engine.x, sim.board.engine.y)
			return maxi(absi(gap.x), absi(gap.y)) > JobRules.ENGINE_NEAR
	return false


static func metres(sim: MineSim, slip: JobSlip) -> int:
	return slip.spot.y + 1 + sim.depth_offset


## The depth of its place, and the side of the shaft it lies on.
static func where(sim: MineSim, slip: JobSlip) -> String:
	if slip.spot.y < 0:
		return ""
	var gap: int = slip.spot.x - sim.anchor.x
	if gap == 0:
		return "%d m" % metres(sim, slip)
	return _tr("JOB_LEFT" if gap < 0 else "JOB_RIGHT").format({"depth": metres(sim, slip)})


## Coins of a slip on the board. In the dark it is the ore that pays, twice.
static func pay(slip: JobSlip) -> String:
	return _tr("JOB_TWICE") if slip.kind == JobTable.Kind.DARK else str(slip.pay)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
