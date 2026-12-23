class_name TaleRules
extends RefCounted
## What every tale of TaleTable does in the mine: how it is laid out while the miner stands at
## the winch, what sets it off and what it leaves him with. Static functions on a MineSim; the
## state is in MineSim.tales.

## Value of the event TALE.
enum Sign { MET, WARN, DONE, LOST, SING }

## Drill power the smith lends, and how much slower a cable in wet felt gets hot.
const EDGE: int = 2
const FELT_HEAT: float = 0.3
## Ticks a fallen star glows, and what it pays fresh and cold, by layer.
const STAR_TICKS: int = 3600
const STAR_PAY: Vector2i = Vector2i(90, 15)
const LAYER_PAY: PackedFloat32Array = [1.0, 2.0, 6.0, 12.0, 20.0]
## A bet about depth: share of the cable straight down, ticks for every row of it, and most
## bends of the one about bends.
const BET_REACH: float = 0.62
const BET_ROW_TICKS: int = 72
const BET_BENDS: int = 3
## Share of the bag the crucible adds.
const MELT_SHARE: float = 0.5
const CANARY_STEP: int = 12
const CANARY_REACH: int = 5
const CANARY_KNOWS: PackedInt32Array = [Tiles.GAS, Tiles.MAGMA, Tiles.NEST, Tiles.GLAND]
const ENGINE_ROWS: int = 13
const ENGINE_TICKS: int = 11
## Rows into a layer at which the ground starts, how long it warns, and how much comes.
const EVENT_ROWS: int = 5
const WARN_TICKS: int = 150
const FLOOD_CELLS: int = 22
const FLOOD_ROWS: Vector2i = Vector2i(3, 14)
const CRACKS: int = 3
const CRACK_REACH: Vector2i = Vector2i(3, 7)
const GUIDE_REACH: int = 13
const LETTER_ORE: int = 4
const HERMIT_CABLE: float = 8.0
const RELIC_REACH: int = 2


## Prepares a tale. False when the mine has no room for it.
static func lay_out(sim: MineSim, tale: int, layer: int, rng: SimRng) -> bool:
	var tales: MineTales = sim.tales
	var room: int = TaleTable.ROOM[tale]
	if room >= 0:
		var rows: Vector2i = TaleTable.ROWS[TaleTable.LAYER[tale] - 1]
		var at: Vector2i = LateRoom.spot(
			sim, RoomTable.size(room), rng, rows, MineTales.GAPS, MineTales.NEAR_END
		)
		if at.x < 0:
			return false
		LateRoom.build(sim, room, at, TaleTable.LAYER[tale])
		tales.spot = at + RoomTable.size(room) / 2
		if tale == TaleTable.Tale.STAR:
			tales.left = STAR_TICKS
		return true
	if TaleTable.is_hunter(tale):
		return tales.hunter.settle(sim, TaleTable.LAYER[tale], rng)
	if tale == TaleTable.Tale.BET_FAST or tale == TaleTable.Tale.BET_PLUMB:
		var first: int = maxi(sim.anchor.y, 0)
		var end: int = first + roundi(MineCable.limit(sim) * BET_REACH)
		tales.goal = clampi(end, first + 6, MineWorld.range_below(sim.anchor).y - 5)
		tales.left = (tales.goal - first) * BET_ROW_TICKS * (1 + layer / 3)
	return true


static func update(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if not tales.open:
		return
	tales.hunter.update(sim)
	if tales.canary and sim.ticks % CANARY_STEP == 0 and sim.cell.y >= 0:
		if LateRoom.chart_around(sim, sim.cell, CANARY_REACH, CANARY_KNOWS) > 0:
			sim.emit(MineSim.Ev.TALE, sim.cell, Sign.SING)
	if tales.engine.z > 0 and sim.ticks % ENGINE_TICKS == 0:
		_drill(sim)
	if tales.now < 0 or sim.at_base():
		return
	tales.deep = maxi(tales.deep, sim.cell.y)
	_watch_hunter(sim)
	match tales.now:
		TaleTable.Tale.STAR, TaleTable.Tale.BET_FAST:
			tales.left = maxi(tales.left - 1, 0)
			if tales.now == TaleTable.Tale.BET_FAST and tales.left == 1:
				sim.emit(MineSim.Ev.TALE, sim.cell, Sign.LOST)
		TaleTable.Tale.FLOOD, TaleTable.Tale.ERUPTION:
			_stir(sim)
		TaleTable.Tale.STILL:
			if not tales.met and sim.cell.y >= MineWorld.VAULT_ROW + 1:
				tales.still = true
				_tell(sim)
		TaleTable.Tale.GUIDE:
			if not tales.met and sim.cell.y >= MineWorld.LIVING_ROW + EVENT_ROWS:
				_tell(sim)
				LateRoom.chart_around(sim, sim.cell, GUIDE_REACH, [Tiles.PEARL, Tiles.ICHOR])


## A hunter is met with the first sign of it.
static func _watch_hunter(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if TaleTable.is_hunter(tales.now) and not tales.met:
		if tales.hunter.mood > MineHunter.Mood.SLEEP:
			tales.meet()


static func _tell(sim: MineSim) -> void:
	sim.tales.meet()
	sim.emit(MineSim.Ev.TALE, sim.cell, Sign.MET)


## Water over his head or lava in the walls: it warns, then it comes.
static func _stir(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if tales.met and tales.left == 0:
		return
	if not tales.met:
		var from: int = MineWorld.LAYER2_ROW - 4
		if tales.now == TaleTable.Tale.ERUPTION:
			from = MineWorld.KILN_ROW
		if sim.cell.y >= from + EVENT_ROWS and not sim.cable_cut:
			tales.meet()
			tales.left = WARN_TICKS
			if tales.now == TaleTable.Tale.ERUPTION:
				_find_cracks(sim)
			sim.emit(MineSim.Ev.TALE, sim.cell, Sign.WARN)
		return
	tales.left -= 1
	if tales.left > 0:
		return
	if tales.now == TaleTable.Tale.FLOOD:
		_flood(sim)
	else:
		_erupt(sim)
	sim.emit(MineSim.Ev.TALE, sim.cell, Sign.DONE)


## The tunnel over him fills up from an old lake. It runs down past him and puts out what burns.
static func _flood(sim: MineSim) -> void:
	var poured: int = 0
	for up: int in range(FLOOD_ROWS.x, FLOOD_ROWS.y):
		for dx: int in range(-3, 4):
			var at: Vector2i = sim.cell + Vector2i(dx, -up)
			if poured >= FLOOD_CELLS or at.y < 2 or not MineWorld.in_grid(at.x, at.y):
				continue
			if sim.world.is_solid(at.x, at.y) or sim.water.has(MineWorld.index(at.x, at.y)):
				continue
			sim.water[MineWorld.index(at.x, at.y)] = 1
			poured += 1
	sim.water_rest = Vector3i.ZERO
	sim.count("flooded", poured)


## Where the rock around him will crack: the walls glow there before it does.
static func _find_cracks(sim: MineSim) -> void:
	sim.tales.cracks.clear()
	for attempt: int in 60:
		var side: int = 1 if sim.rng.chance(0.5) else -1
		var at: Vector2i = (
			sim.cell
			+ Vector2i(
				side * sim.rng.range_int(CRACK_REACH.x, CRACK_REACH.y), sim.rng.range_int(-2, 4)
			)
		)
		if sim.tales.cracks.size() < CRACKS and _cracks(sim, at) and not sim.tales.cracks.has(at):
			sim.tales.cracks.append(at)


static func _cracks(sim: MineSim, at: Vector2i) -> bool:
	var rows: Vector2i = TaleTable.ROWS[2]
	return LateRoom.splits(sim, at, rows) and LateRoom.splits(sim, at + Vector2i.DOWN, rows)


## Lava runs out of the cracks, and there is ore in the walls of them.
static func _erupt(sim: MineSim) -> void:
	for at: Vector2i in sim.tales.cracks:
		if not _cracks(sim, at):
			continue
		for cell: Vector2i in [at, at + Vector2i.DOWN]:
			sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
			LateRoom.touch(sim, cell)
			sim.emit(MineSim.Ev.RIFT, cell)
		var wall: Vector2i = at + Vector2i(signi(at.x - sim.cell.x), 0)
		if wall != at and LateRoom.splits(sim, wall, TaleTable.ROWS[2]):
			sim.world.set_tile(wall.x, wall.y, Tiles.OPAL)
			LateRoom.touch(sim, wall)
		MineFluids.release_lava(sim, at + Vector2i.DOWN)
	sim.tales.cracks.clear()
	sim.light_dirty = true


## He walked onto something of a tale.
static func use(sim: MineSim, item: int) -> void:
	var tales: MineTales = sim.tales
	match item:
		RoomTable.Item.SMITH:
			tales.edge = EDGE
		RoomTable.Item.CANARY:
			tales.canary = true
		RoomTable.Item.STAR:
			tales.purse += star_pay(sim)
		RoomTable.Item.SCHOLAR:
			_show_the_chest(sim)
		RoomTable.Item.ENGINE:
			tales.engine = Vector3i(sim.cell.x, sim.cell.y, ENGINE_ROWS)
		RoomTable.Item.LETTER:
			_dig_up(sim)
		RoomTable.Item.STOKER:
			tales.felt = true
			sim.heat = 0.0
		RoomTable.Item.CRUCIBLE:
			tales.purse += roundi(float(sim.cargo_value()) * MELT_SHARE)
		RoomTable.Item.HERMIT:
			sim.spare_cable += HERMIT_CABLE
			sim.dynamite_left += 1
	tales.meet()


## A room whose only secret is what stands in it.
static func enter(sim: MineSim, room: int) -> void:
	if sim.tales.now >= 0 and TaleTable.ROOM[sim.tales.now] == room:
		if TaleTable.KIND[sim.tales.now] == TaleTable.Kind.ROOM and room != RoomTable.FOUNDRY:
			sim.tales.meet()


## What the star is worth right now: it cools.
static func star_pay(sim: MineSim) -> int:
	var share: float = float(sim.tales.left) / float(STAR_TICKS)
	var layer: int = clampi(layer_here(sim), 1, 5)
	return roundi(lerpf(float(STAR_PAY.y), float(STAR_PAY.x), share) * LAYER_PAY[layer - 1])


static func layer_here(sim: MineSim) -> int:
	return MineWorld.layer_of(maxi(sim.cell.y, 0))


## The scholar has drawn where a chest lies: the nearest one of these halls.
static func _show_the_chest(sim: MineSim) -> void:
	var rows: Vector2i = MineWorld.range_below(sim.anchor)
	var best: Vector2i = Vector2i(-1, -1)
	for chest: Vector2i in sim.world.cells_of(Tiles.RELIC):
		if chest.y < rows.x or chest.y > rows.y:
			continue
		var nearer: bool = best.x < 0
		if not nearer:
			nearer = chest.distance_squared_to(sim.cell) < best.distance_squared_to(sim.cell)
		best = chest if nearer else best
	if best.x < 0:
		LateRoom.chart_around(sim, sim.cell, GUIDE_REACH, ore_tiles())
		return
	for dy: int in range(-RELIC_REACH, RELIC_REACH + 1):
		for dx: int in range(-RELIC_REACH, RELIC_REACH + 1):
			sim.light.chart(best.x + dx, best.y + dy)
	sim.tales.spot = best


static func ore_tiles() -> PackedInt32Array:
	var tiles: PackedInt32Array = PackedInt32Array()
	for kind: int in Tiles.COUNT:
		if Tiles.ore_index(kind) >= 0:
			tiles.append(kind)
	return tiles


## What the letter speaks of lies buried three steps on.
static func _dig_up(sim: MineSim) -> void:
	var rows: Vector2i = Vector2i(1, MineWorld.HEIGHT - 3)
	for gap: Vector2i in [
		Vector2i(4, 1), Vector2i(-4, 1), Vector2i(4, 2), Vector2i(-4, 2), Vector2i(0, 3)
	]:
		var at: Vector2i = sim.cell + gap
		if not LateRoom.splits(sim, at, rows):
			continue
		sim.world.set_tile(at.x, at.y, Tiles.EMPTY)
		LateRoom.touch(sim, at)
		MineItems.add_drop(sim, at, Tiles.ore_index(Tiles.GOLD), LETTER_ORE)
		sim.light.chart(at.x, at.y)
		sim.tales.spot = at
		return


## The machine eats its way down, one row at a time, and stops for good at what it cannot bite.
static func _drill(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	var below: Vector2i = Vector2i(tales.engine.x, tales.engine.y + 1)
	var kind: int = sim.world.tile(below.x, below.y)
	var last: int = MineWorld.range_below(sim.anchor).y - 4
	var stuck: bool = LateRoom.KEPT.has(kind) or below.y > last or below == sim.cell
	if stuck or (kind != Tiles.EMPTY and Tiles.hp(kind) <= 0):
		tales.engine.z = 0
		return
	if kind != Tiles.EMPTY:
		sim.break_tile(below, false)
	tales.engine = Vector3i(below.x, below.y, tales.engine.z - 1)
	if tales.engine.z == 0:
		sim.emit(MineSim.Ev.TALE, below, Sign.DONE)


## A bet is settled when the miner stands at the winch again. Returns what it pays.
static func settle(sim: MineSim) -> int:
	var tales: MineTales = sim.tales
	if not TaleTable.is_bet(tales.now) or sim.away < MineSim.DIVE_REACH:
		return 0
	var won: bool = false
	match tales.now:
		TaleTable.Tale.BET_FAST:
			won = tales.deep >= tales.goal and tales.left > 0
		TaleTable.Tale.BET_BAG:
			won = sim.cargo_count() >= sim.gear.bag_size
		TaleTable.Tale.BET_PLUMB:
			won = tales.deep >= tales.goal and sim.strand.trip_bends <= BET_BENDS
	if not won or sim.cable_cut:
		return 0
	tales.meet()
	sim.count("bets")
	sim.emit(MineSim.Ev.TALE, sim.cell, Sign.DONE)
	return TaleTable.BET_PAY[MineTales.layer_of_trip(sim) - 1]


## Rows done and rows asked for, or pieces of ore; the limit in seconds or bends left, -1 for
## none. For the goal panel.
static func bet_progress(sim: MineSim) -> Vector3i:
	var tales: MineTales = sim.tales
	match tales.now:
		TaleTable.Tale.BET_BAG:
			return Vector3i(sim.cargo_count(), sim.gear.bag_size, -1)
		TaleTable.Tale.BET_FAST:
			return Vector3i(tales.deep + 1, tales.goal + 1, tales.left / Loadout.TICKS_PER_SECOND)
		TaleTable.Tale.BET_PLUMB:
			var bends: int = BET_BENDS - sim.strand.trip_bends
			return Vector3i(tales.deep + 1, tales.goal + 1, maxi(bends, 0))
	return Vector3i(0, 0, -1)


## False once a bet cannot be won any more on this trip.
static func bet_stands(sim: MineSim) -> bool:
	var tales: MineTales = sim.tales
	match tales.now:
		TaleTable.Tale.BET_FAST:
			return tales.left > 0
		TaleTable.Tale.BET_PLUMB:
			return sim.strand.trip_bends <= BET_BENDS
	return TaleTable.is_bet(tales.now)


## Multiplier of the heat a cable takes, and of the time the winch needs.
static func heat_rate(sim: MineSim) -> float:
	return FELT_HEAT if sim.tales.felt else 1.0


static func slow(sim: MineSim) -> float:
	return MineHunter.CLAMP_SLOW if sim.tales.hunter.clamp_left > 0 else 1.0
