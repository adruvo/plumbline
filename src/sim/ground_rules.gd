class_name GroundRules
extends RefCounted
## What the ground itself does on a trip: the map, the tremor and the vein of the first trips, the
## knocking of somebody behind the rock, water and lava that come after a warning, and the hours in
## which magnets sleep, ore weighs nothing or the rock breathes out. Static functions on a MineSim;
## the state is in MineSim.tales.

## Tiles around the miner in which a map shows the ore.
const MAP_REACH: int = 11
## Depth from which the ground may shake, how long it warns, and the pieces that fall.
const TREMOR_ROWS: int = 9
const WARN_TICKS: int = 150
## Value of its two events: a tremor to be heard and seen that does not move the picture.
const TREMOR: int = 1
const TREMOR_FALLS: int = 2
const RIFT_CELLS: int = 9
const RIFT_ORE: PackedInt32Array = [Tiles.SILVER, Tiles.GOLD, Tiles.SILVER]
const KNOCK_TICKS: int = 170
const KNOCK_REACH: int = 14
## After the cut the rock closes the tunnels around the miner for this long, beat by beat.
const ROUSED_TICKS: int = 720
const ROUSED_BEAT: int = 120
const ROUSED_REACH: Vector2i = Vector2i(9, 9)
## Rows into a layer at which water or lava starts, and how much comes.
const EVENT_ROWS: int = 5
const FLOOD_CELLS: int = 22
const FLOOD_ROWS: Vector2i = Vector2i(3, 14)
const CRACKS: int = 3
const CRACK_REACH: Vector2i = Vector2i(3, 7)
const GUIDE_REACH: int = 13
## Rows into the Vault and the Living Rock at which ore loses its weight and the rock breathes
## out, and the air that comes with it.
const DRIFT_ROWS: int = 4
const BREATH_ROWS: int = 9
const BREATH_AIR: float = 0.45
## What the picture and the words follow when the ground changes.
const SIGNS_OF: Dictionary[int, int] = {
	TaleTable.Tale.STILL: TaleRules.Sign.STILL,
	TaleTable.Tale.DRIFT: TaleRules.Sign.DRIFT,
	TaleTable.Tale.GUIDE: TaleRules.Sign.GUIDE,
	TaleTable.Tale.BREATH: TaleRules.Sign.BREATH
}
## Tales that count on MineTales.left.
const TIMED: PackedInt32Array = [TaleTable.Tale.FLOOD, TaleTable.Tale.ERUPTION]


static func update(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if tales.roused > 0:
		_close_in(sim)
	if tales.tremor > 0:
		tales.tremor -= 1
		if tales.tremor == 0:
			_tear_open(sim)
	elif tales.opening <= TaleTable.OPENINGS and sim.cell.y >= sim.anchor.y + TREMOR_ROWS:
		if TripDealer.opens(sim, TaleTable.Tale.TREMOR) and not sim.cable_cut:
			_shake(sim)
	if sim.ticks % KNOCK_TICKS == 0 and sim.haul.item == 0 and sim.cell.y >= 0:
		var man: int = man_at(sim)
		if man >= 0:
			var gap: Vector2i = (MineWorld.cell_of(man) - sim.cell).abs()
			if maxi(gap.x, gap.y) <= KNOCK_REACH:
				sim.emit(MineSim.Ev.KNOCK, MineWorld.cell_of(man))
	if not tales.open or sim.at_base():
		return
	_change(sim)
	if TIMED.has(tales.now):
		_stir(sim)


## Tile index of the man behind the rock, -1 when there is none.
static func man_at(sim: MineSim) -> int:
	var found: Variant = sim.items.find_key(RoomTable.Item.MAN)
	return -1 if found == null else Loose.whole(found)


## The map of the miner before: every vein around him shows through the rock.
static func read_map(sim: MineSim) -> void:
	sim.count(TaleTable.met_key(TaleTable.Tale.MAP))
	var wanted: PackedInt32Array = TaleRules.ore_tiles()
	wanted.append(Tiles.RELIC)
	LateRoom.chart_around(sim, sim.cell, MAP_REACH, wanted)


## The vein is cut: a drop of ichor for the bag, and the mine wakes up.
static func cut_vein(sim: MineSim) -> void:
	sim.count(TaleTable.met_key(TaleTable.Tale.VEIN))
	var ore: int = Tiles.ore_index(Tiles.ICHOR)
	if sim.cargo_count() < sim.gear.bag_size:
		sim.cargo[ore] += 1
		sim.emit(MineSim.Ev.ORE, sim.cell, ore)
	else:
		MineItems.add_drop(sim, sim.cell, ore, 1)
	sim.tales.roused = ROUSED_TICKS
	for dy: int in range(-ROUSED_REACH.y, ROUSED_REACH.y + 1):
		for dx: int in range(-ROUSED_REACH.x, ROUSED_REACH.x + 1):
			var at: Vector2i = sim.cell + Vector2i(dx, dy)
			if MineWorld.in_grid(at.x, at.y) and not sim.world.is_solid(at.x, at.y):
				MineLiving.wound(sim, at)


## Beats of the vein while it still bleeds. The way along the cable stays open, see
## MineLiving.held_open; everything else grows shut.
static func _close_in(sim: MineSim) -> void:
	sim.tales.roused -= 1
	if sim.tales.roused % ROUSED_BEAT == 0:
		sim.emit(MineSim.Ev.BEAT, sim.cell)
		MineLiving.heal(sim)
	if sim.tales.roused > 0:
		return
	for key: int in sim.scars.keys():
		var cell: Vector2i = MineWorld.cell_of(key)
		if MineLiving.beats_open(sim, cell.y) == 0:
			sim.scars.erase(key)
			sim.dirty_cells.append(cell)


static func _shake(sim: MineSim) -> void:
	sim.tales.tremor = WARN_TICKS
	sim.count(TaleTable.met_key(TaleTable.Tale.TREMOR))
	sim.emit(MineSim.Ev.QUAKE_WARN, sim.cell, TREMOR)
	MineShift.crack_ceilings(sim, TREMOR_FALLS, WARN_TICKS)


## The rock beside the miner splits open, and there is ore in the walls of the split.
static func _tear_open(sim: MineSim) -> void:
	sim.emit(MineSim.Ev.QUAKE, sim.cell, TREMOR)
	var side: int = 1 if sim.rng.chance(0.5) else -1
	if sim.cell.x + side * 7 < 2 or sim.cell.x + side * 7 > MineWorld.WIDTH - 3:
		side = -side
	var rows: Vector2i = Vector2i(1, MineWorld.SEAL_ROW - 2)
	var at: Vector2i = sim.cell + Vector2i(side * 3, -2)
	var ore: int = 0
	for step: int in RIFT_CELLS:
		if LateRoom.splits(sim, at, rows):
			_open(sim, at)
			sim.emit(MineSim.Ev.RIFT, at)
			var wall: Vector2i = at + Vector2i(side, 0)
			if step % 2 == 1 and ore < RIFT_ORE.size() and LateRoom.splits(sim, wall, rows):
				_open(sim, wall, RIFT_ORE[ore])
				ore += 1
		at += Vector2i(0, 1) if step % 3 != 2 else Vector2i(side, 0)
	sim.light_dirty = true


static func _open(sim: MineSim, at: Vector2i, kind: int = Tiles.EMPTY) -> void:
	sim.world.set_tile(at.x, at.y, kind)
	LateRoom.touch(sim, at)


## What happens to him once he is deep enough, whether it is the tale of the trip or not.
static func _change(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if sim.cell.y <= MineWorld.VAULT_ROW:
		return
	if _comes(sim, TaleTable.Tale.STILL, MineWorld.VAULT_ROW + 1):
		tales.still = true
	elif _comes(sim, TaleTable.Tale.DRIFT, MineWorld.VAULT_ROW + DRIFT_ROWS):
		tales.light = true
	elif _comes(sim, TaleTable.Tale.GUIDE, MineWorld.LIVING_ROW + EVENT_ROWS):
		LateRoom.chart_around(sim, sim.cell, GUIDE_REACH, [Tiles.PEARL, Tiles.ICHOR])
	elif _comes(sim, TaleTable.Tale.BREATH, MineWorld.LIVING_ROW + BREATH_ROWS):
		MineAir.gain(sim, BREATH_AIR)


static func _comes(sim: MineSim, tale: int, row: int) -> bool:
	if sim.cell.y < row or not sim.tales.has(tale) or sim.tales.seen.has(tale):
		return false
	sim.tales.meet(tale)
	sim.emit(MineSim.Ev.TALE, sim.cell, SIGNS_OF[tale])
	return true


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
			sim.emit(MineSim.Ev.TALE, sim.cell, TaleRules.Sign.WARN)
		return
	tales.left -= 1
	if tales.left > 0:
		return
	if tales.now == TaleTable.Tale.FLOOD:
		_flood(sim)
	else:
		_erupt(sim)
	sim.emit(MineSim.Ev.TALE, sim.cell, TaleRules.Sign.DONE)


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
		var gap: int = side * sim.rng.range_int(CRACK_REACH.x, CRACK_REACH.y)
		var at: Vector2i = sim.cell + Vector2i(gap, sim.rng.range_int(-2, 4))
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
			_open(sim, cell)
			sim.emit(MineSim.Ev.RIFT, cell)
		var wall: Vector2i = at + Vector2i(signi(at.x - sim.cell.x), 0)
		if wall != at and LateRoom.splits(sim, wall, TaleTable.ROWS[2]):
			_open(sim, wall, Tiles.OPAL)
		MineFluids.release_lava(sim, at + Vector2i.DOWN)
	sim.tales.cracks.clear()
	sim.light_dirty = true
