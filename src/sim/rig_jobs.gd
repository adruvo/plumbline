class_name RigJobs
extends RefCounted
## The two jobs of the board that ask for a fixed line, see docs/rigging.md: a marked lump that
## hangs still at every bend, and two bags up the line from a marked place. JobRules and JobPlaces
## ask here for both. Static functions on a MineSim.

const NOWHERE: Vector2i = Vector2i(-1, -1)
## How near the end of his line has to be to the mark, in tiles.
const NEAR: int = 2
## Free columns between the way down and the mark, and rows under the winch at least.
const SIDE: Vector2i = Vector2i(3, 8)
const ROWS_DOWN: int = 9
## Tiles of cable he keeps over for a way that is not straight.
const SPARE: int = 9
const TRIES: int = 60
## Ore the bot hangs on the hoist for the rope way.
const HANDFUL: int = 4
## Ticks after which the lump has worked itself past a bend no cable saws through.
const HOLDS_ON: int = 1800


## Whether this miner has what the job asks for. Only one marked lump at a time.
static func is_due(sim: MineSim, kind: int) -> bool:
	if sim.rigging.closed or sim.cable == CableTable.GLASS or not _ties_lines(sim):
		return false
	match kind:
		JobTable.Kind.LUMP:
			return sim.gear.rig >= RigTable.HITCH and not _is_about(sim)
		JobTable.Kind.ROPE:
			return sim.gear.rig >= RigTable.HOIST
	return true


## He tied a line in this mine himself, more than the old one he found: whoever leaves lines alone
## gets slips he can do instead.
static func _ties_lines(sim: MineSim) -> bool:
	var tied: int = sim.tally.get("rig_tied", 0)
	var found: int = sim.tally.get("rig_old", 0)
	return tied > found


## A marked lump of an earlier trip still lies or hangs below this winch.
static func _is_about(sim: MineSim) -> bool:
	var rows: Vector2i = MineWorld.range_below(sim.anchor)
	for lump: RigLodes.Lump in sim.rigging.lodes.lumps:
		if lump.prize > 0 and lump.cell.y >= rows.x and lump.cell.y < rows.y:
			return true
	return is_on_its_way(sim)


static func is_on_its_way(sim: MineSim) -> bool:
	for bag: RigLoads.Load in sim.rigging.loads.all:
		if bag.prize > 0 and bag.line.root == sim.anchor:
			return true
	return false


## A cell in whole rock beside the way down, in reach with cable to spare.
static func find(sim: MineSim, slip: JobSlip, rows: Vector2i, rng: SimRng) -> bool:
	var top: int = maxi(sim.anchor.y, 0)
	var from: int = maxi(rows.x, top + ROWS_DOWN)
	for attempt: int in TRIES:
		var side: int = 1 if rng.chance(0.5) else -1
		var gap: int = rng.range_int(SIDE.x, SIDE.y)
		var end: int = mini(rows.y, top + int(MineCable.limit(sim)) - gap - SPARE)
		if end < from:
			return false
		var cell: Vector2i = Vector2i(sim.anchor.x + side * gap, rng.range_int(from, end))
		if LateRoom.splits(sim, cell, rows) and not sim.light.is_explored(cell.x, cell.y):
			slip.spot = cell
			slip.corner = cell
			return true
	return false


## He leaves the winch with the slip: the lump lies there now. False when somebody dug there.
static func build(sim: MineSim, slip: JobSlip) -> bool:
	if not sim.world.is_solid(slip.spot.x, slip.spot.y):
		return false
	if slip.kind == JobTable.Kind.LUMP:
		var pile: PackedInt32Array = RigLodes.gather(sim, slip.spot, LodeTable.SMALL)
		sim.world.set_tile(slip.spot.x, slip.spot.y, Tiles.EMPTY)
		LateRoom.touch(sim, slip.spot)
		sim.rigging.lodes.put(slip.spot, pile, 0, slip.pay)
	return true


## Bends of the lines between the winch and the ring he hangs from: tying them off does not take
## them out of a way that has to be straight.
static func bends(sim: MineSim) -> int:
	var many: int = 0
	var line: FixedLine = sim.rigging.line_at(MineRigging.ring(sim))
	while line != null:
		many += line.bends.size()
		line = line.parent
	return many


## The marked lump hangs at a bend: it saws there, and goes on when the bend is gone, a weight pulls
## or it has worked itself past. False when nothing holds it between these two steps.
static func is_held(sim: MineSim, bag: RigLoads.Load, from: int, to: int) -> bool:
	var bend: int = _bend_between(bag.line, from, to)
	if bag.prize == 0 or bag.line.has_weight() or bend < 0 or bag.held >= HOLDS_ON:
		bag.held = 0
		return false
	bag.held += 1
	# Right before the step it would take next, so that every tick asks for this bend again.
	bag.step = float(to) + 0.001
	if bag.held % RigTable.SAW_TICKS == 0:
		RigRules.press_on(sim, bag.line, bend)
	return true


static func _bend_between(line: FixedLine, from: int, to: int) -> int:
	for at: int in line.bends.size():
		if line.bends[at] <= from and line.bends[at] > to:
			return at
	return -1


## A bag went off on the hoist from where he hangs.
static func hoisted(sim: MineSim) -> void:
	var slip: JobSlip = sim.board.doing(JobTable.Kind.ROPE)
	if slip == null or slip.is_done():
		return
	var gap: Vector2i = (sim.rigging.line_at(sim.cell).hitch() - slip.spot).abs()
	if maxi(gap.x, gap.y) <= NEAR:
		JobRules.advance(sim, slip)


## The marked lump is up. When he is home already, or on another trip, it is paid at once.
static func lump_home(sim: MineSim, prize: int) -> void:
	var slip: JobSlip = sim.board.doing(JobTable.Kind.LUMP)
	if slip != null:
		JobRules.advance(sim, slip)
		return
	sim.board.last = JobTable.Kind.LUMP
	sim.board.last_won = true
	sim.board.last_pay = prize
	sim.tales.purse += prize
	sim.count("jobs_done")
	sim.count("job_pay", prize)
	sim.emit(MineSim.Ev.JOB, sim.anchor, JobRules.Sign.PAID)


## He is back before the lump is up: it goes on climbing and is paid when it comes. One that never
## got onto a line is a lump like any other from now on. True when the job goes on.
static func goes_on(sim: MineSim, slip: JobSlip) -> bool:
	if slip.kind != JobTable.Kind.LUMP or slip.is_done():
		return false
	if is_on_its_way(sim):
		return true
	for lump: RigLodes.Lump in sim.rigging.lodes.lumps:
		if lump.prize != HeartTable.HALF:
			lump.prize = 0
	return false


## Where the mark is painted, NOWHERE once there is nothing to do there any more.
static func mark(sim: MineSim, slip: JobSlip) -> Vector2i:
	if slip.kind == JobTable.Kind.LUMP and sim.rigging.lodes.lump_at(slip.spot) == null:
		return NOWHERE
	return slip.spot


## The marked lump stands still at a bend.
static func hangs_still(sim: MineSim) -> bool:
	return sim.rigging.loads.all.any(func(bag: RigLoads.Load) -> bool: return bag.held > 0)


## For the bot: he stands where the line of the job has to end and has not tied it yet.
static func wants_a_line(sim: MineSim) -> bool:
	var slip: JobSlip = sim.board.doing(JobTable.Kind.ROPE)
	return slip != null and not slip.is_done() and sim.cell == slip.spot


## For the bot: where he goes with the rope way. To the mark until his line ends there, and back
## to it with every handful of ore.
static func aim(sim: MineSim, slip: JobSlip) -> Vector2i:
	for line: FixedLine in sim.rigging.net():
		var gap: Vector2i = (line.hitch() - slip.spot).abs()
		if maxi(gap.x, gap.y) <= NEAR:
			return line.hitch() if has_a_bag(sim) else NOWHERE
	return slip.spot


static func has_a_bag(sim: MineSim) -> bool:
	var slip: JobSlip = sim.board.doing(JobTable.Kind.ROPE)
	return slip != null and not slip.is_done() and sim.cargo_count() >= HANDFUL
