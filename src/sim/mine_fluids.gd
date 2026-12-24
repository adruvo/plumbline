class_name MineFluids
extends RefCounted
## Things that flow: water from flooded pockets, lava from magma and steam from vents.
## Water runs down tunnels and turns lava to slag. Lava follows opened tunnels, burns the
## cable and sets to rock. Vents blow on a fixed beat. Static functions on a MineSim.

const STEP: int = 6
## How far water runs over flat ground or over other water to a place that lies lower.
const RUN: int = 12
const NO_WAY: int = 99
const LAVA_STEP: int = 12
const LAVA_VOLUME: int = 8
const LAVA_TICKS: int = 540
const LAVA_HURT_EVERY: int = 24
const LAVA_AIR_LOSS: float = 0.1
const VENT_PERIOD: int = 420
const VENT_WARN: int = 70
const VENT_BLOW: int = 60
const VENT_REACH: int = 4
const VENT_AIR_LOSS: float = 0.09
const VENT_HURT_EVERY: int = 20


static func update(sim: MineSim) -> void:
	if sim.ticks % STEP == 0:
		if not sim.water.is_empty() and not _is_calm(sim):
			_flow_water(sim)
		if not sim.lava.is_empty():
			_cool_lava(sim)
	if sim.ticks % LAVA_STEP == 0 and sim.lava_volume > 0:
		_flow_lava(sim)
	_update_vents(sim)
	_touch(sim)


## A magma pocket was opened: its lava starts to run.
static func release_lava(sim: MineSim, at: Vector2i) -> void:
	sim.lava[MineWorld.index(at.x, at.y)] = LAVA_TICKS
	sim.lava_volume += LAVA_VOLUME
	sim.emit(MineSim.Ev.LAVA, at)


## Where a vent stands in its beat: 0 quiet, 1 hissing, 2 blowing.
static func vent_phase(sim: MineSim, vent: Vector2i) -> int:
	var beat: int = posmod(sim.ticks + vent.x * 97 + vent.y * 53, VENT_PERIOD)
	if beat >= VENT_PERIOD - VENT_BLOW:
		return 2
	return 1 if beat >= VENT_PERIOD - VENT_BLOW - VENT_WARN else 0


## Open cells the steam of a vent reaches.
static func jet_cells(sim: MineSim, vent: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dir: Vector2i in MineSim.DIRS:
		for step: int in range(1, VENT_REACH + 1):
			var cell: Vector2i = vent + dir * step
			if sim.world.is_solid(cell.x, cell.y):
				break
			cells.append(cell)
	return cells


static func _is_open(sim: MineSim, cell: Vector2i) -> bool:
	return (
		cell.y >= 0 and MineWorld.in_grid(cell.x, cell.y) and not sim.world.is_solid(cell.x, cell.y)
	)


## Water that found no way on both sides stays until the rock or the water itself changes.
static func _is_calm(sim: MineSim) -> bool:
	var rest: Vector3i = sim.water_rest
	if rest.x != sim.world.changes or rest.y != sim.water.size():
		sim.water_rest = Vector3i(sim.world.changes, sim.water.size(), 0)
	return sim.water_rest.z >= 2


## Each cell of water falls, runs to where the ground or the water is lower, or slides out from
## under more water: what comes to rest is level.
static func _flow_water(sim: MineSim) -> void:
	var keys: Array = sim.water.keys()
	keys.sort()
	var side: int = 1 if (sim.ticks / STEP) % 2 == 0 else -1
	sim.water_rest.z += 1
	for at: int in range(keys.size() - 1, -1, -1):
		var key: int = keys[at]
		var cell: Vector2i = MineWorld.cell_of(key)
		if sim.world.is_solid(cell.x, cell.y):
			sim.water.erase(key)
			continue
		if _pour(sim, key, cell + Vector2i.DOWN):
			continue
		if sim.water.has(key - MineWorld.WIDTH):
			if not _pour(sim, key, _end_of_row(sim, cell, side)):
				_pour(sim, key, _end_of_row(sim, cell, -side))
			continue
		var near: int = _way_down(sim, cell, side)
		var other: int = _way_down(sim, cell, -side)
		if mini(near, other) < NO_WAY:
			_pour(sim, key, cell + Vector2i(side if near <= other else -side, 0))


## The first cell to this side without water in it: water that is pressed comes out there.
static func _end_of_row(sim: MineSim, cell: Vector2i, side: int) -> Vector2i:
	for far: int in range(1, RUN + 1):
		var next: Vector2i = cell + Vector2i(side * far, 0)
		if not sim.water.has(MineWorld.index(next.x, next.y)):
			return next
	return cell


## Steps to this side until the water would fall, NO_WAY when it is held.
static func _way_down(sim: MineSim, cell: Vector2i, side: int) -> int:
	for far: int in range(1, RUN + 1):
		var next: Vector2i = cell + Vector2i(side * far, 0)
		if not _is_open(sim, next) or sim.water.has(MineWorld.index(next.x, next.y)):
			return NO_WAY
		if _is_open(sim, next + Vector2i.DOWN):
			if not sim.water.has(MineWorld.index(next.x, next.y + 1)):
				return far
	return NO_WAY


## Moves one cell of water. Lava in the way hardens and the water is gone.
static func _pour(sim: MineSim, key: int, next: Vector2i) -> bool:
	if not _is_open(sim, next):
		return false
	var to: int = MineWorld.index(next.x, next.y)
	if sim.water.has(to):
		return false
	sim.water.erase(key)
	sim.water_rest.z = 0
	if sim.lava.has(to):
		_harden(sim, to)
	else:
		sim.water[to] = 1
	return true


static func _flow_lava(sim: MineSim) -> void:
	var best: Vector2i = Vector2i(-1, -1)
	var best_row: int = -1
	for key: int in sim.lava:
		var cell: Vector2i = MineWorld.cell_of(key)
		var below: Vector2i = cell + Vector2i.DOWN
		var ways: Array[Vector2i] = [below]
		if not _is_open(sim, below):
			ways = [cell + Vector2i.LEFT, cell + Vector2i.RIGHT]
		for way: Vector2i in ways:
			if not _is_open(sim, way) or sim.lava.has(MineWorld.index(way.x, way.y)):
				continue
			if way.y > best_row:
				best_row = way.y
				best = way
	if best_row < 0:
		sim.lava_volume = 0
		return
	sim.lava_volume -= 1
	var to: int = MineWorld.index(best.x, best.y)
	sim.lava[to] = LAVA_TICKS
	if sim.water.has(to):
		sim.water.erase(to)
		_harden(sim, to)


static func _cool_lava(sim: MineSim) -> void:
	for key: int in sim.lava.keys():
		sim.lava[key] -= STEP
		if sim.lava[key] <= 0:
			_harden(sim, key)


## Lava becomes slag, but never around the miner or over a cable.
static func _harden(sim: MineSim, key: int) -> void:
	var cell: Vector2i = MineWorld.cell_of(key)
	sim.lava.erase(key)
	if cell == sim.cell or cell == sim.prev_cell or sim.rock_at(cell):
		return
	if not sim.cable_cut and sim.rope.crosses_cell(cell):
		return
	sim.world.set_tile(cell.x, cell.y, Tiles.SLAG)
	sim.dirty_cells.append(cell)
	sim.light_dirty = true
	sim.emit(MineSim.Ev.HARDEN, cell)


static func _update_vents(sim: MineSim) -> void:
	sim.jets.clear()
	for vent: Vector2i in sim.vents:
		# Far away vents neither hurt nor show.
		if absi(vent.y - sim.cell.y) > 60:
			continue
		var beat: int = posmod(sim.ticks + vent.x * 97 + vent.y * 53, VENT_PERIOD)
		if beat < VENT_PERIOD - VENT_BLOW - VENT_WARN:
			continue
		if beat == VENT_PERIOD - VENT_BLOW:
			sim.emit(MineSim.Ev.VENT, vent)
		elif beat == VENT_PERIOD - VENT_BLOW - VENT_WARN:
			sim.emit(MineSim.Ev.VENT_WARN, vent)
		if beat >= VENT_PERIOD - VENT_BLOW:
			for cell: Vector2i in jet_cells(sim, vent):
				sim.jets[MineWorld.index(cell.x, cell.y)] = 1


## Lava and steam against the miner and the cable.
static func _touch(sim: MineSim) -> void:
	if sim.at_base():
		return
	var here: int = MineWorld.index(sim.cell.x, sim.cell.y)
	var capacity: float = float(sim.gear.air_ticks)
	if sim.lava.has(here) and sim.ticks % LAVA_HURT_EVERY == 0:
		sim.air = maxf(sim.air - capacity * LAVA_AIR_LOSS, 1.0)
		sim.emit(MineSim.Ev.SCALD, sim.cell)
	var steam: bool = sim.jets.has(here) and not sim.gear.gas_proof
	if steam and sim.ticks % VENT_HURT_EVERY == 0:
		sim.air = maxf(sim.air - capacity * VENT_AIR_LOSS, 1.0)
		sim.emit(MineSim.Ev.SCALD, sim.cell)
	if sim.lava.is_empty() or sim.cable_cut or sim.ticks % STEP != 0:
		return
	for cell: Vector2i in sim.rope.cells():
		var key: int = MineWorld.index(cell.x, cell.y)
		if cell.y < 0 or not sim.lava.has(key):
			continue
		sim.emit(MineSim.Ev.BURN, cell)
		if not sim.cut_cable(cell):
			sim.lava.erase(key)
		return
