class_name MineShift
extends RefCounted
## The rules the harder shifts add to a MineSim (see ShiftTable). Static functions.

## Distance from the miner in which a quake is felt.
const QUAKE_REACH: Vector2i = Vector2i(14, 12)


static func update(sim: MineSim) -> void:
	if sim.shift < ShiftTable.QUAKES or sim.at_base():
		return
	var beat: int = sim.ticks % ShiftTable.QUAKE_TICKS
	if beat == ShiftTable.QUAKE_TICKS - ShiftTable.QUAKE_WARN:
		sim.emit(MineSim.Ev.QUAKE_WARN, sim.cell)
	elif beat == 0:
		_quake(sim)


static func wobble_ticks(sim: MineSim) -> int:
	return MineSim.WOBBLE_TICKS / (2 if sim.shift >= ShiftTable.LOOSE_ROCK else 1)


## Multiplier of the air a miner with a heavy bag uses.
static func drain(sim: MineSim) -> float:
	if sim.shift < ShiftTable.HEAVY_BAG:
		return 1.0
	return ShiftTable.HEAVY_DRAIN if MineCable.load_share(sim) > ShiftTable.HEAVY_FROM else 1.0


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
