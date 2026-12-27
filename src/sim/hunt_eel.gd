class_name HuntEel
extends HunterHabit
## The eel never leaves its pool. A cable or a leg in that water is its own: it winds up what
## slack there is, tile by tile, and when none is left it winds the miner in. Three tiles of winch
## in a row tear the cable out of its mouth, a piton under the pool holds it, and when the water
## runs out it lies dry.

const TAKE_TICKS: int = 34
## Slack it can swallow, and ticks between two tiles it winds him in.
const MOST: float = 14.0
const WIND_TICKS: int = 30
const AIR_TAKEN: float = 0.12
const DRY_TICKS: int = 50
## Tiles of winch without a rest that tear it off.
const TEARS: int = 3
const SLOW: float = 1.5
## Tiles of its pool that are looked at.
const POOL: int = 48
const LOOKS: int = 12
## Rows over the end of the cable in which its pool may lie.
const ROWS_UP: int = 30
## Tiles beside the way where it lies when the way itself is taken, the near ones first. Then the
## good ore under the water has to call him.
const BESIDE: Array[Vector2i] = [Vector2i(0, 2), Vector2i(3, 8)]

var taken: float = 0.0

var _pool: Dictionary[Vector2i, bool] = {}
var _pool_at: int = -1000
var _dry: int = 0
var _reeled: int = 0
var _last: Vector2i = Vector2i(-1, -1)


## A pool right across the way down, where nobody has been, or a lake that is there anyway.
func den(sim: MineSim, home: int, rng: SimRng) -> Vector2i:
	for pool: Vector4i in sim.rooms:
		var deep: Vector2i = Vector2i(pool.y, pool.z) + Vector2i(RoomTable.size(pool.x).x / 2, 2)
		if pool.x == RoomTable.POOL or pool.x == RoomTable.TARN:
			if goes(sim, deep) and LateRoom.is_in_reach(sim, deep):
				# It is at home in the one he went past.
				return deep
	var known: bool = sim.tales.known.has(TaleTable.Tale.EEL)
	var room: int = RoomTable.TARN if known else RoomTable.POOL
	var size: Vector2i = RoomTable.size(room)
	var rows: Vector2i = TaleTable.ROWS[home - 1]
	var end: int = maxi(sim.anchor.y, 0) + int(MineCable.limit(sim))
	var low: int = mini(end - 9, rows.y - size.y)
	var corners: Array[Vector2i] = []
	for y: int in range(maxi(low - ROWS_UP, rows.x), low + 1):
		for aside: int in [-3, -2, -4, -1, -5]:
			corners.append(Vector2i(sim.anchor.x + aside, y))
	if not corners.is_empty():
		rng.shuffle(corners)
	var at: Vector2i = LateRoom.first_free(sim, corners, size)
	for gaps: Vector2i in BESIDE:
		if at.x < 0:
			at = LateRoom.spot(sim, size, rng, rows, gaps, ROWS_UP)
	if at.x < 0:
		return MineHunter.NOWHERE
	LateRoom.build(sim, room, at, home)
	return at + Vector2i(size.x / 2, 2)


## In its water nobody is quiet enough.
func feels(sim: MineSim, me: MineHunter) -> bool:
	return goal(sim, me) != MineHunter.NOWHERE


func goes(sim: MineSim, cell: Vector2i) -> bool:
	return sim.water.has(MineWorld.index(cell.x, cell.y))


func goal(sim: MineSim, me: MineHunter) -> Vector2i:
	_look(sim, me)
	if _pool.has(sim.cell):
		return sim.cell
	if sim.cable_cut:
		return MineHunter.NOWHERE
	var wet: Array[Vector2i] = []
	for cell: Vector2i in CableHold.free_cells(sim):
		if _pool.has(cell):
			wet.append(cell)
	return nearest(wet, me.at)


## The water that hangs together with where it is.
func _look(sim: MineSim, me: MineHunter) -> void:
	if absi(sim.ticks - _pool_at) < LOOKS:
		return
	_pool_at = sim.ticks
	_pool.clear()
	var waiting: Array[Vector2i] = [me.at]
	while not waiting.is_empty() and _pool.size() < POOL:
		var cell: Vector2i = waiting.pop_back()
		if _pool.has(cell) or not goes(sim, cell):
			continue
		_pool[cell] = true
		for way: Vector2i in MineSim.DIRS:
			waiting.append(cell + way)


func seize(sim: MineSim, _me: MineHunter) -> bool:
	taken = 0.0
	_reeled = 0
	_last = sim.cell
	return not sim.cable_cut


func hold(sim: MineSim, me: MineHunter) -> void:
	if sim.cable_cut:
		me.end(sim, "cut")
		return
	if _count_the_winch(sim):
		me.end(sim, "winch", MineHunter.Sign.FENDED)
		return
	var place: Vector2i = goal(sim, me)
	if place == MineHunter.NOWHERE:
		me.end(sim, "piton" if _is_pinned(sim) else "slack")
		return
	if me.steps % TAKE_TICKS != 0:
		return
	if sim.cable_left() > 1.0 and taken < MOST:
		taken += 1.0
		sim.emit(MineSim.Ev.HUNTER, me.at, me.kind * 10 + MineHunter.Sign.STIR)
		return
	if maxi(absi(sim.cell.x - me.at.x), absi(sim.cell.y - me.at.y)) <= 1:
		sim.air = maxf(sim.air - float(sim.gear.air_ticks) * AIR_TAKEN, 1.0)
		sim.count("eel_bites")
		me.end(sim, "fed")
		return
	if sim.move_left == 0:
		MineCable.reel_step(sim)
		sim.reeling = false


func _is_pinned(sim: MineSim) -> bool:
	return (
		sim.rope.kinds[sim.rope.kinds.size() - 1] == CableRope.PITON or sim.rope.piton_count() > 0
	)


## Tiles the winch pulled in without a rest: true when that tears the cable away.
func _count_the_winch(sim: MineSim) -> bool:
	if sim.cell != _last:
		_reeled = _reeled + 1 if sim.reeling else 0
		_last = sim.cell
	elif sim.move_left == 0 and not sim.reeling:
		_reeled = 0
	return _reeled >= TEARS


func let_go(_sim: MineSim, _me: MineHunter) -> void:
	taken = 0.0


func slows() -> float:
	return SLOW


func keeps() -> float:
	return taken


## Ticks it has been without water: true when it is done for. Asked every tick, asleep or not.
func lies_dry(sim: MineSim, me: MineHunter) -> bool:
	_dry = 0 if goes(sim, me.at) else _dry + 1
	if _dry > 0 and _dry < DRY_TICKS:
		for way: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if goes(sim, me.at + way):
				me.from = me.at
				me.at += way
				_dry = 0
				break
	return _dry >= DRY_TICKS
