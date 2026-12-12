class_name MineHazards
extends RefCounted
## Things that move on their own in a MineSim: loose rock that falls when undermined,
## gas clouds and dynamite. Static functions that work on the sim's state.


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
	sim.loosen_above(at)


static func _fall_step(sim: MineSim, at: int) -> void:
	var rock: Vector4i = sim.rocks[at]
	var here: Vector2i = Vector2i(rock.x, rock.y)
	var below: Vector2i = here + Vector2i.DOWN
	if sim.world.is_solid(below.x, below.y):
		sim.rocks.remove_at(at)
		sim.world.set_tile(here.x, here.y, rock.z)
		sim.dirty_cells.append(here)
		sim.light_dirty = true
		sim.emit(MineSim.Ev.ROCK_LAND, here, rock.z)
		return
	rock.y += 1
	rock.w = MineSim.FALL_TICKS
	sim.rocks[at] = rock
	if below == sim.cell:
		sim.rocks.remove_at(at)
		sim.air = maxf(sim.air - float(sim.gear.air_ticks) * MineSim.ROCK_AIR_LOSS, 1.0)
		sim.emit(MineSim.Ev.ROCK_HIT, below, rock.z)
	elif not sim.cable_cut and sim.rope.crosses_cell(below):
		if not sim.cut_cable(below):
			sim.rocks.remove_at(at)


static func _explode(sim: MineSim, center: Vector2i) -> void:
	sim.emit(MineSim.Ev.BOOM, center)
	if absi(sim.cell.x - center.x) <= 1 and absi(sim.cell.y - center.y) <= 1:
		sim.air = maxf(sim.air - float(sim.gear.air_ticks) * MineSim.BLAST_AIR_LOSS, 1.0)
		sim.emit(MineSim.Ev.ROCK_HIT, sim.cell, Tiles.EMPTY)
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var target: Vector2i = center + Vector2i(dx, dy)
			if not sim.cable_cut and sim.rope.crosses_cell(target):
				sim.cut_cable(target)
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var target: Vector2i = center + Vector2i(dx, dy)
			if not MineWorld.in_grid(target.x, target.y):
				continue
			var kind: int = sim.world.tile(target.x, target.y)
			var immune: bool = kind == Tiles.BEDROCK or kind == Tiles.RELIC or kind == Tiles.EMBER
			if kind != Tiles.EMPTY and not immune:
				sim.break_tile(target, false)
