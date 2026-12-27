class_name JobCraft
extends RefCounted
## What MineBot knows about the board: which slip it takes and where it goes for it. Static
## functions on the bot and a MineSim.

## How a miner chooses. JUDGEMENT looks at the pay, at what he has with him and at how such a job
## went for others, BLIND takes any, RICHEST the one that pays more, NEVER leaves the board alone.
enum Taste { JUDGEMENT, BLIND, RICHEST, NEVER }

## Worth of the next place of a job, and of a stone the smith asks for.
const AIM: float = 4000.0
const STONE: float = 700.0
## What a kind comes to for somebody who knows it, as a share of its pay, in the order of JobTable.
const ODDS: PackedFloat32Array = [
	0.7, 0.45, 0.8, 0.85, 0.55, 0.65, 0.7, 0.8, 0.8, 0.5, 0.6, 0.6, 0.7
]
## He would like to see what he has never done.
const CURIOUS: float = 1.35
## Ticks a cell off the straight way costs him with a plumb line.
const TOLL: int = 160
const SAFE: int = 4
## Ticks he waits for the beast before he digs on.
const PATIENCE: int = 480


## Takes a slip while he stands at the winch, once a trip.
static func choose(bot: MineBot, sim: MineSim) -> void:
	var board: JobBoard = sim.board
	if sim.away > 0 or not board.deck.is_empty():
		return
	if bot.chose_at == sim.tales.trip or board.slips.is_empty() or board.taken >= 0:
		return
	bot.chose_at = sim.tales.trip
	var index: int = -1
	match bot.taste:
		Taste.JUDGEMENT:
			index = _best(sim)
		Taste.BLIND:
			index = (sim.world.seed_value + sim.tales.trip * 7) % 2
		Taste.RICHEST:
			index = 0
			for at: int in board.slips.size():
				index = at if board.slips[at].pay > board.slips[index].pay else index
	sim.send_now = index == 0
	sim.strike_now = index == 1


static func _best(sim: MineSim) -> int:
	var best: int = -1
	var most: float = 0.0
	for at: int in sim.board.slips.size():
		var slip: JobSlip = sim.board.slips[at]
		var worth: float = float(slip.pay) * ODDS[slip.kind]
		if slip.kind == JobTable.Kind.DARK:
			worth += (
				JobRules.DARK_SHARE
				* float(sim.gear.bag_size * Tiles.ORE_VALUE[_ore_of(slip.layer)])
			)
		if slip.kind == JobTable.Kind.BELL and sim.pitons_left == 0:
			worth *= 0.6
		if not sim.board.known.has(slip.kind):
			worth *= CURIOUS
		if worth > most:
			most = worth
			best = at
	return best


static func _ore_of(layer: int) -> int:
	return Tiles.ore_index(RoomTable.GOOD_ORE[layer - 1])


## The next place of the job he has with him, (-1, -1) for none.
static func aim(sim: MineSim) -> Vector2i:
	var none: Vector2i = Vector2i(-1, -1)
	var slip: JobSlip = sim.board.job()
	if slip == null or not sim.board.built or slip.lost or slip.is_done() or sim.cable_cut:
		return none
	match slip.kind:
		JobTable.Kind.PLUMB:
			return slip.spot
		JobTable.Kind.STONE:
			return _past_the_stone(sim, slip)
		JobTable.Kind.LUMP:
			return RigJobs.mark(sim, slip)
		JobTable.Kind.ROPE:
			return RigJobs.aim(sim, slip)
		JobTable.Kind.WHEEL:
			for room: Vector4i in sim.rooms:
				if room.x == RoomTable.WHEEL and room.w == 0:
					return slip.spot + Vector2i.UP
				if room.x == RoomTable.LAKE and room.w == 0:
					return slip.other + Vector2i(clampi(slip.spot.x - slip.other.x, 1, 5), 1)
			return none
		JobTable.Kind.DIGGER:
			if sim.board.engine.z > 0:
				return Vector2i(sim.board.engine.x, sim.board.engine.y)
		JobTable.Kind.TRAP:
			if slip.runs:
				return Vector2i(sim.anchor.x, slip.spot.y - 2) if not waits(sim) else none
		JobTable.Kind.LAMPS:
			if not sim.items.has(MineWorld.index(slip.spot.x, slip.spot.y)):
				return slip.other
	return slip.spot if sim.items.has(MineWorld.index(slip.spot.x, slip.spot.y)) else none


## Down beside the stone first, then under it and on along the other side.
static func _past_the_stone(sim: MineSim, slip: JobSlip) -> Vector2i:
	var side: int = 1 if slip.spot.x > sim.anchor.x else -1
	if _bends_there(sim, slip.spot):
		return slip.spot + Vector2i(side * (slip.need + 2), 1)
	if sim.cell.x == slip.spot.x - side and sim.cell.y >= slip.spot.y:
		return slip.spot + Vector2i(side, 1)
	return slip.spot + Vector2i(-side, 0)


static func _bends_there(sim: MineSim, stone: Vector2i) -> bool:
	for at: int in range(1, sim.rope.points.size()):
		if sim.rope.corner_tile(at) == stone:
			return true
	return false


## Bent round the stone, with enough cable behind it for the way back.
static func is_far_enough(sim: MineSim) -> bool:
	var slip: JobSlip = sim.board.doing(JobTable.Kind.STONE)
	if slip == null or slip.is_done() or sim.cable_cut:
		return false
	var gap: Vector2i = (sim.cell - slip.spot).abs()
	return gap.x + gap.y > slip.need + 1 and _bends_there(sim, slip.spot)


## He stands clear of the trap and lets the beast come.
static func waits(sim: MineSim) -> bool:
	var slip: JobSlip = sim.board.doing(JobTable.Kind.TRAP)
	if slip == null or not slip.runs:
		return false
	var gap: Vector2i = (sim.cell - slip.spot).abs()
	return maxi(gap.x, gap.y) >= SAFE


## The same, but not for ever: then he digs on while the trap is set.
static func stands(sim: MineSim, busy_at: int) -> bool:
	return sim.ticks - busy_at <= PATIENCE and waits(sim)


## The hard stones around him once he has the bit.
static func lights(sim: MineSim, found: Dictionary[int, float]) -> void:
	var next: Vector2i = aim(sim)
	if next.x >= 0:
		found[MineWorld.index(next.x, next.y)] = AIM
	if next.x >= 0 and sim.board.doing(JobTable.Kind.STONE) != null:
		_light_the_far_side(sim, found)
	if not is_breaking(sim):
		return
	var slip: JobSlip = sim.board.job()
	for y: int in range(sim.cell.y - 4, sim.cell.y + 9):
		for x: int in range(sim.cell.x - 8, sim.cell.x + 9):
			if sim.world.tile(x, y) == JobTable.HARD[slip.layer - 1]:
				found[MineWorld.index(x, y)] = STONE


## The first lamp hangs: he has to get back to the shaft before his cable reaches the other side.
static func goes_back(sim: MineSim) -> bool:
	var slip: JobSlip = sim.board.doing(JobTable.Kind.LAMPS)
	if slip == null or slip.is_done() or slip.have == 0 or sim.cable_cut:
		return false
	var next: Vector2i = aim(sim)
	var side: int = signi(next.x - sim.anchor.x)
	return next.x >= 0 and (sim.anchor.x - sim.cell.x) * side > 1


## He has the bit of the smith and looks for hard stones: a full bag does not send him home.
static func is_breaking(sim: MineSim) -> bool:
	var slip: JobSlip = sim.board.doing(JobTable.Kind.BIT)
	return slip != null and not slip.is_done() and sim.board.edge > 0


## Any cell far enough under and behind the marked stone will do.
static func _light_the_far_side(sim: MineSim, found: Dictionary[int, float]) -> void:
	var slip: JobSlip = sim.board.job()
	if not _bends_there(sim, slip.spot):
		return
	var side: int = 1 if slip.spot.x > sim.anchor.x else -1
	for down: int in range(1, slip.need + 2):
		var x: int = slip.spot.x + side * (slip.need + 3 - down)
		if x > 0 and x < MineWorld.WIDTH - 1:
			found[MineWorld.index(x, slip.spot.y + down)] = AIM


## What a cell costs him besides, because of the job.
static func toll(sim: MineSim, x: int) -> int:
	var slip: JobSlip = sim.board.job()
	if slip == null or slip.kind != JobTable.Kind.PLUMB or slip.is_done():
		return 0
	return TOLL if x < mini(sim.anchor.x, slip.spot.x) or x > maxi(sim.anchor.x, slip.spot.x) else 0
