class_name MineHazards
extends RefCounted
## Things that move on their own in a MineSim: loose rock that falls when undermined,
## gas clouds and dynamite. Static functions that work on the sim's state.

const BLAST_PROOF: PackedInt32Array = [
	Tiles.BEDROCK,
	Tiles.RELIC,
	Tiles.EMBER,
	Tiles.VENT,
	Tiles.GATE,
	Tiles.PULSE,
	Tiles.LOCK,
	Tiles.CAUL,
	Tiles.SKIN
]
## Pieces of ore a boulder bursts into with the Geode heart.
const BOULDER_ORE: int = 6


static func update(sim: MineSim) -> void:
	for at: int in range(sim.wobbles.size() - 1, -1, -1):
		var wobble: Vector3i = sim.wobbles[at]
		wobble.z -= 1
		sim.wobbles[at] = wobble
		if wobble.z <= 0:
			sim.wobbles.remove_at(at)
			_start_fall(sim, Vector2i(wobble.x, wobble.y))
	for at: int in range(sim.rocks.size() - 1, -1, -1):
		var rock: Vector4i = sim.rocks[at]
		rock.w -= 1
		sim.rocks[at] = rock
		if rock.w <= 0:
			_fall_step(sim, at)
	if sim.ticks % 6 == 0 and not sim.gas.is_empty():
		for key: int in sim.gas.keys():
			sim.gas[key] -= 6
			if sim.gas[key] <= 0:
				sim.gas.erase(key)
	for at: int in range(sim.bombs.size() - 1, -1, -1):
		var bomb: Vector3i = sim.bombs[at]
		bomb.z -= 1
		sim.bombs[at] = bomb
		if bomb.z <= 0:
			sim.bombs.remove_at(at)
			_explode(sim, Vector2i(bomb.x, bomb.y))


## Fills the open cells around a broken gas pocket with gas.
static func release_gas(sim: MineSim, origin: Vector2i) -> void:
	var queue: Array[Vector2i] = [origin]
	var filled: int = 0
	while not queue.is_empty() and filled < MineSim.GAS_CELLS:
		var at: Vector2i = queue.pop_front()
		var key: int = MineWorld.index(at.x, at.y)
		if sim.gas.get(key, 0) == MineSim.GAS_TICKS:
			continue
		sim.gas[key] = MineSim.GAS_TICKS
		filled += 1
		for dir: Vector2i in MineSim.DIRS:
			var next: Vector2i = at + dir
			if MineWorld.in_grid(next.x, next.y) and not sim.world.is_solid(next.x, next.y):
				queue.append(next)
	sim.emit(MineSim.Ev.GAS, origin, filled)


## One broken crystal takes every crystal it touches with it.
static func shatter_crystals(sim: MineSim, at: Vector2i) -> void:
	sim.emit(MineSim.Ev.SHATTER, at)
	for dir: Vector2i in MineSim.DIRS:
		var next: Vector2i = at + dir
		if sim.world.tile(next.x, next.y) == Tiles.CRYSTAL:
			sim.break_tile(next, false)


static func _start_fall(sim: MineSim, at: Vector2i) -> void:
	var kind: int = sim.world.tile(at.x, at.y)
	if not Tiles.falls(kind) or sim.world.is_solid(at.x, at.y + 1):
		return
	sim.world.set_tile(at.x, at.y, Tiles.EMPTY)
	sim.damage.erase(MineWorld.index(at.x, at.y))
	sim.dirty_cells.append(at)
	sim.light_dirty = true
	sim.rocks.append(Vector4i(at.x, at.y, kind, 1))
	sim.emit(MineSim.Ev.ROCK_START, at, kind)
	if not sim.cable_cut:
		sim.rope.relax()
		# The cable was bent around this rock: it comes down on the cable.
		if sim.rope.crosses_cell(at) and at != sim.cell and not sim.cut_cable(at):
			sim.rocks.remove_at(sim.rocks.size() - 1)
	sim.rigging.settle(sim)
	RigRules.strike(sim, at)
	MineDig.loosen_above(sim, at)


static func _fall_step(sim: MineSim, at: int) -> void:
	var rock: Vector4i = sim.rocks[at]
	var here: Vector2i = Vector2i(rock.x, rock.y)
	var below: Vector2i = here + Vector2i.DOWN
	if sim.world.is_solid(below.x, below.y):
		sim.rocks.remove_at(at)
		if rock.z == Tiles.BOULDER and PerkRules.geode(sim):
			_burst_into_ore(sim, here)
			return
		sim.world.set_tile(here.x, here.y, rock.z)
		sim.dirty_cells.append(here)
		sim.light_dirty = true
		sim.emit(MineSim.Ev.ROCK_LAND, here, rock.z)
		return
	rock.y += 1
	rock.w = MineSim.FALL_TICKS
	sim.rocks[at] = rock
	if below != sim.cell:
		RigRules.strike(sim, below)
	if below == sim.cell:
		sim.rocks.remove_at(at)
		sim.air = maxf(sim.air - float(sim.gear.air_ticks) * MineSim.ROCK_AIR_LOSS, 1.0)
		sim.emit(MineSim.Ev.ROCK_HIT, below, rock.z)
	elif not sim.cable_cut and sim.rope.crosses_cell(below):
		if not sim.cut_cable(below):
			sim.rocks.remove_at(at)


static func _boulder_ore(row: int) -> int:
	var layer: int = clampi(MineWorld.layer_of(row), 1, 5)
	return Tiles.ore_index(RoomTable.GOOD_ORE[layer - 1])


static func _burst_into_ore(sim: MineSim, at: Vector2i) -> void:
	MineItems.add_drop(sim, at, _boulder_ore(at.y), BOULDER_ORE)
	sim.emit(MineSim.Ev.SHATTER, at)


## Cells a blast opens: a square, or a shaft straight down with the Shaped charge.
static func blast_cells(sim: MineSim, center: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if PerkRules.drops_shaft(sim):
		for dy: int in range(0, RelicTable.CHARGE_ROWS + 1):
			cells.append(center + Vector2i(0, dy))
		return cells
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			cells.append(center + Vector2i(dx, dy))
	return cells


static func _explode(sim: MineSim, center: Vector2i) -> void:
	sim.emit(MineSim.Ev.BOOM, center)
	sim.heart.blast(sim, center)
	var cells: Array[Vector2i] = blast_cells(sim, center)
	if cells.has(sim.cell):
		sim.air = maxf(sim.air - float(sim.gear.air_ticks) * MineSim.BLAST_AIR_LOSS, 1.0)
		sim.emit(MineSim.Ev.ROCK_HIT, sim.cell, Tiles.EMPTY)
	var spares: bool = PerkRules.spares_cable(sim)
	var brings: bool = PerkRules.ore_comes_along(sim)
	for target: Vector2i in cells:
		if not spares and not sim.cable_cut and sim.rope.crosses_cell(target):
			sim.cut_cable(target)
	for target: Vector2i in cells:
		if not MineWorld.in_grid(target.x, target.y):
			continue
		RigRules.strike(sim, target)
		var kind: int = sim.world.tile(target.x, target.y)
		if kind != Tiles.EMPTY and not BLAST_PROOF.has(kind):
			sim.break_tile(target, brings and Tiles.ore_index(kind) >= 0)
