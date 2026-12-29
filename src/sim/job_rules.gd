class_name JobRules
extends RefCounted
## What the jobs of JobTable ask for, one rule a kind: JobPlaces lays a job out when the miner
## leaves the winch with it, here is what happens on the way, and it is settled when he is back.
## Static functions on a MineSim; MineSim.board is the state.

## Value of the event JOB.
enum Sign { TAKEN, BACK, STEP, READY, LOST, PAID, FAILED, SINKS, RINGS, CAUGHT }

const PLUMB_BENDS: int = 2
## Drill power of the bit of the smith.
const EDGE: int = 2
## Share of the pay a cold star still brings.
const STAR_COLD: float = 0.3
## Rows the old machine digs, ticks for each, and how near somebody has to be.
const ENGINE_TICKS: int = 34
const ENGINE_NEAR: int = 5
## Ticks the rattle rings.
const RATTLE_TICKS: int = 1500
const DARK_LAMP: float = 1.4
## What everything in the bag pays besides, when he found it in the dark.
const DARK_SHARE: float = 0.4
const RELIC_REACH: int = 2


## A kind that makes sense for this miner by now.
static func is_due(sim: MineSim, kind: int) -> bool:
	return (
		RigJobs.is_due(sim)
		if kind == JobTable.Kind.LUMP
		else (kind != JobTable.Kind.DARK or sim.gear.fork > 0.0)
	)


## Some kinds wait until enough hearts hang in the yard, some for their layer. Who has had one
## before keeps it.
static func is_open(sim: MineSim, kind: int, layer: int) -> bool:
	var hearts: int = JobTable.HEARTS.get(kind, 0)
	var from: int = JobTable.LAYERS.get(kind, 1)
	var late: bool = JobTable.TRIPS.has(kind) and sim.tales.trip >= JobTable.TRIPS[kind]
	var due: bool = sim.gifts.size() >= hearts or late
	return sim.board.known.has(kind) or (due and layer >= from)


static func bends(sim: MineSim) -> int:
	return sim.rope.total_corners() + RigJobs.bends(sim)


static func update(sim: MineSim) -> void:
	var board: JobBoard = sim.board
	if board.engine.z > 0 and sim.ticks % ENGINE_TICKS == 0:
		_drill(sim)
	var slip: JobSlip = board.job()
	if slip == null or sim.at_base():
		return
	if not board.built:
		board.built = true
		board.learn(slip.kind)
		sim.count("jobs")
		if not JobPlaces.build(sim, slip):
			lose(sim, slip)
	if slip.lost or slip.is_done():
		return
	match slip.kind:
		JobTable.Kind.PLUMB:
			if sim.cell.y >= slip.spot.y and not sim.cable_cut and bends(sim) <= PLUMB_BENDS:
				advance(sim, slip)
		JobTable.Kind.STAR:
			slip.left = maxi(slip.left - 1, 0)
		JobTable.Kind.KNOCK:
			if sim.haul.item != RoomTable.Item.MAN:
				slip.left -= 1
				if slip.left <= 0:
					_fall_silent(sim)
					lose(sim, slip)
		JobTable.Kind.WHEEL:
			if sim.water.has(MineWorld.index(slip.spot.x, slip.spot.y)):
				advance(sim, slip)
		JobTable.Kind.TRAP:
			_ring(sim, slip)


static func advance(sim: MineSim, slip: JobSlip, by: int = 1) -> void:
	slip.have = mini(slip.have + by, slip.need)
	sim.emit(MineSim.Ev.JOB, sim.cell, Sign.READY if slip.is_done() else Sign.STEP)


static func lose(sim: MineSim, slip: JobSlip) -> void:
	slip.lost = true
	sim.emit(MineSim.Ev.JOB, sim.cell, Sign.LOST)


## The knocking stops: the crew has dug him out from the other side.
static func _fall_silent(sim: MineSim) -> void:
	var man: int = GroundRules.man_at(sim)
	if man >= 0:
		sim.items.erase(man)


## The rattle calls whatever hunts here, whatever else it hears.
static func _ring(sim: MineSim, slip: JobSlip) -> void:
	if not slip.runs:
		return
	slip.left -= 1
	if slip.left > 0:
		return
	slip.runs = false
	sim.tales.hunter.be_called(Vector2i(-1, -1))
	sim.items[MineWorld.index(slip.spot.x, slip.spot.y)] = RoomTable.Item.RATTLE


## Something hunts here that can come to the rattle: one that sleeps where no way leads from
## moves to a den that has one.
static func _call_the_beast(sim: MineSim, slip: JobSlip) -> void:
	var hunter: MineHunter = sim.tales.hunter
	hunter.be_called(slip.spot)
	if hunter.comes(sim):
		return
	var den: Vector2i = HunterRoad.den(sim, hunter.road, slip.other, JobPlaces.DEN.x)
	if den.x >= 0:
		hunter.sleep_at(den, JobPlaces.trapped(slip.layer), slip.layer)


## The beast stands in the trap.
static func snap(sim: MineSim) -> void:
	sim.tales.hunter.leave(sim)
	var slip: JobSlip = sim.board.doing(JobTable.Kind.TRAP)
	if slip != null:
		slip.runs = false
		slip.have = slip.need
		sim.count("caught")
		sim.emit(MineSim.Ev.JOB, slip.spot, Sign.CAUGHT)


## What the bit of the smith adds to his drill on this kind of rock: the doors between the layers
## want a drill of his own, and all of it.
static func edge(sim: MineSim, kind: int) -> int:
	return TwistRules.door_bite(sim) if LateRoom.KEPT.has(kind) else sim.board.edge


## The miner broke a tile himself.
static func broke(sim: MineSim, kind: int) -> void:
	var slip: JobSlip = sim.board.doing(JobTable.Kind.BIT)
	if slip == null or slip.is_done() or sim.board.edge == 0:
		return
	if kind == JobTable.HARD[slip.layer - 1]:
		advance(sim, slip)


static func is_mine(item: int) -> bool:
	match item:
		RoomTable.Item.SMITH, RoomTable.Item.ENGINE, RoomTable.Item.STAR:
			return true
		RoomTable.Item.SCHOLAR, RoomTable.Item.RATTLE, RoomTable.Item.LANTERN:
			return true
	return false


## He walked onto something of a job. What lies there from an older mine still does what it did.
static func use(sim: MineSim, item: int) -> void:
	var board: JobBoard = sim.board
	match item:
		RoomTable.Item.SMITH:
			board.edge = EDGE
		RoomTable.Item.ENGINE:
			var slip: JobSlip = board.doing(JobTable.Kind.DIGGER)
			var rows: int = JobTable.need(JobTable.Kind.DIGGER) if slip == null else slip.need
			board.engine = Vector3i(sim.cell.x, sim.cell.y, rows)
		RoomTable.Item.STAR:
			var slip: JobSlip = board.doing(JobTable.Kind.STAR)
			if slip == null:
				sim.tales.purse += (
					JobTable.pay(JobTable.Kind.STAR, TaleRules.layer_here(sim), 0) / 2
				)
				return
			slip.pay = star_pay(slip)
			advance(sim, slip)
		RoomTable.Item.RATTLE:
			var slip: JobSlip = board.doing(JobTable.Kind.TRAP)
			if slip != null:
				slip.runs = true
				slip.left = RATTLE_TICKS
				slip.total = RATTLE_TICKS
				_call_the_beast(sim, slip)
				sim.emit(MineSim.Ev.JOB, sim.cell, Sign.RINGS)
		RoomTable.Item.SCHOLAR, RoomTable.Item.LANTERN:
			var slip: JobSlip = board.doing(JobTable.Kind.LAMPS)
			if slip != null:
				advance(sim, slip)
			if slip == null or slip.is_done():
				show_the_chest(sim)


## What the star is worth right now: it cools.
static func star_pay(slip: JobSlip) -> int:
	if slip.have > 0:
		return slip.pay
	var share: float = float(slip.left) / float(maxi(slip.total, 1))
	return roundi(float(slip.pay) * lerpf(STAR_COLD, 1.0, share) / 5.0) * 5


## The scholar has drawn where a chest lies: the nearest one of these halls.
static func show_the_chest(sim: MineSim) -> void:
	var rows: Vector2i = MineWorld.range_below(sim.anchor)
	var best: Vector2i = Vector2i(-1, -1)
	for chest: Vector2i in sim.world.cells_of(Tiles.RELIC):
		if chest.y < rows.x or chest.y > rows.y:
			continue
		var far: int = chest.distance_squared_to(sim.cell)
		if best.x < 0 or far < best.distance_squared_to(sim.cell):
			best = chest
	if best.x < 0:
		LateRoom.chart_around(sim, sim.cell, GroundRules.GUIDE_REACH, TaleRules.ore_tiles())
		return
	for dy: int in range(-RELIC_REACH, RELIC_REACH + 1):
		for dx: int in range(-RELIC_REACH, RELIC_REACH + 1):
			sim.light.chart(best.x + dx, best.y + dy)


## The machine eats its way down, one row at a time, while somebody is near it, and stops for good
## at what it cannot bite.
static func _drill(sim: MineSim) -> void:
	var board: JobBoard = sim.board
	var at: Vector2i = Vector2i(board.engine.x, board.engine.y)
	var gap: Vector2i = (sim.cell - at).abs()
	if maxi(gap.x, gap.y) > ENGINE_NEAR:
		return
	var below: Vector2i = at + Vector2i.DOWN
	var kind: int = sim.world.tile(below.x, below.y)
	var last: int = MineWorld.range_below(sim.anchor).y - 4
	if below == sim.cell:
		return
	var stuck: bool = LateRoom.KEPT.has(kind) or below.y > last
	var slip: JobSlip = board.doing(JobTable.Kind.DIGGER)
	if stuck or (kind != Tiles.EMPTY and Tiles.hp(kind) <= 0):
		board.engine.z = 0
		if slip != null:
			advance(sim, slip, slip.need)
		return
	if kind != Tiles.EMPTY:
		sim.break_tile(below, false)
	board.engine = Vector3i(below.x, below.y, board.engine.z - 1)
	if slip != null:
		advance(sim, slip)


## How far the lamp reaches: he left it at the winch when he bet on the dark.
static func lamp(sim: MineSim) -> float:
	if sim.board.job() != null and sim.board.doing(JobTable.Kind.DARK) != null:
		return sim.gear.lamp_radius if sim.at_base() else DARK_LAMP
	return sim.gear.lamp_radius


## Ore that went up the cable without him counts for what he brings home in the dark.
static func note_sent(sim: MineSim, ores: PackedInt32Array, value: int) -> void:
	if sim.board.doing(JobTable.Kind.DARK) == null:
		return
	for amount: int in ores:
		sim.board.sent.x += amount
	sim.board.sent.y += value


## Pieces of ore he brings home by now, with those that went ahead.
static func brought(sim: MineSim) -> int:
	return sim.cargo_count() + sim.strand.trolley_count() + sim.board.sent.x


## The place of his job lies under the winch he just came in at: then it goes on from there.
static func lies_ahead(sim: MineSim) -> bool:
	var slip: JobSlip = sim.board.job()
	if slip == null or slip.is_done() or slip.lost or sim.anchor == MineSim.ANCHOR:
		return false
	if slip.kind == JobTable.Kind.DARK:
		return brought(sim) < slip.need
	return slip.spot.y > sim.anchor.y and slip.layer == MineWorld.layer_of(sim.anchor.y)


## He stands at a winch after a trip: the job is paid or it is over. Called before the bag is sold.
static func settle(sim: MineSim) -> void:
	var board: JobBoard = sim.board
	var slip: JobSlip = board.job()
	board.last = JobTable.NONE
	board.engine.z = 0
	if slip == null:
		return
	board.taken = -1
	if RigJobs.goes_on(sim, slip):
		return
	board.last = slip.kind
	match slip.kind:
		JobTable.Kind.BELL:
			slip.have = 1 if sim.haul.item == RoomTable.Item.BELL else 0
		JobTable.Kind.KNOCK:
			slip.have = 1 if sim.haul.item == RoomTable.Item.MAN else 0
		JobTable.Kind.DARK:
			slip.have = brought(sim)
			var bag: int = sim.cargo_value() + board.sent.y
			bag += MineItems.value_of(sim, sim.strand.trolley)
			slip.pay += roundi(float(bag) * DARK_SHARE)
	board.last_won = slip.is_done()
	board.last_pay = slip.pay if board.last_won else 0
	if board.last_won:
		sim.tales.purse += slip.pay
		sim.count("jobs_done")
		sim.count("job_pay", slip.pay)
	sim.emit(MineSim.Ev.JOB, sim.cell, Sign.PAID if board.last_won else Sign.FAILED)
