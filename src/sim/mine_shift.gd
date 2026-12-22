class_name MineShift
extends RefCounted
## The rules the harder shifts add to a MineSim (see ShiftTable). Static functions.

## Pieces of ceiling one quake shakes loose over the cable.
const QUAKE_FALLS: int = 4
## Distance from the miner in which a quake is felt.
const QUAKE_REACH: Vector2i = Vector2i(14, 12)
## Ceilings that hold: props, ore worth digging out, seals.
const HELD: PackedInt32Array = [
	Tiles.TIMBER, Tiles.RELIC, Tiles.SEAL, Tiles.GATE, Tiles.LOCK, Tiles.CRYSTAL
]


static func update(sim: MineSim) -> void:
	if sim.shift < ShiftTable.QUAKES or sim.at_base():
		return
	var beat: int = sim.ticks % ShiftTable.QUAKE_TICKS
	if beat == ShiftTable.QUAKE_TICKS - ShiftTable.QUAKE_WARN:
		sim.emit(MineSim.Ev.QUAKE_WARN, sim.cell)
		crack_ceilings(sim, QUAKE_FALLS, ShiftTable.QUAKE_WARN)
	elif beat == 0:
		_quake(sim)


static func wobble_ticks(sim: MineSim) -> int:
	return MineSim.WOBBLE_TICKS / (2 if sim.shift >= ShiftTable.LOOSE_ROCK else 1)


## Multiplier of the air a miner with a heavy bag uses.
static func drain(sim: MineSim) -> float:
	if sim.shift < ShiftTable.HEAVY_BAG:
		return 1.0
	return ShiftTable.HEAVY_DRAIN if MineCable.load_share(sim) > ShiftTable.HEAVY_FROM else 1.0


## Rock over the cable cracks at the warning and comes down with the quake. Only a tunnel
## has a ceiling: a cable that hangs plumb has nothing over it.
static func crack_ceilings(sim: MineSim, most: int, warning: int) -> void:
	if sim.cable_cut:
		return
	var loose: Array[Vector2i] = []
	for cell: Vector2i in sim.rope.cells():
		var above: Vector2i = cell + Vector2i.UP
		var kind: int = sim.world.tile(above.x, above.y)
		if above.y < 0 or Tiles.hp(kind) <= 0 or HELD.has(kind) or Tiles.falls(kind):
			continue
		if (cell - sim.anchor).abs().x > 1 and not loose.has(above):
			loose.append(above)
	sim.rng.shuffle(loose)
	for at: Vector2i in loose.slice(0, most):
		sim.world.set_tile(at.x, at.y, Tiles.GRAVEL)
		sim.damage.erase(MineWorld.index(at.x, at.y))
		sim.dirty_cells.append(at)
		sim.wobbles.append(Vector3i(at.x, at.y, warning))
		sim.emit(MineSim.Ev.WOBBLE, at)


## Loose rock with a single tile of ground under it breaks through into the open.
static func _quake(sim: MineSim) -> void:
	sim.emit(MineSim.Ev.QUAKE, sim.cell)
	for y: int in range(sim.cell.y + QUAKE_REACH.y, sim.cell.y - QUAKE_REACH.y - 1, -1):
		for x: int in range(sim.cell.x - QUAKE_REACH.x, sim.cell.x + QUAKE_REACH.x + 1):
			if y < 0 or not Tiles.falls(sim.world.tile(x, y)):
				continue
			var under: int = sim.world.tile(x, y + 1)
			var thin: bool = not sim.world.is_solid(x, y + 2) and MineWorld.in_grid(x, y + 2)
			if thin and Tiles.hp(under) > 0 and not Tiles.falls(under):
				sim.break_tile(Vector2i(x, y + 1), false)
