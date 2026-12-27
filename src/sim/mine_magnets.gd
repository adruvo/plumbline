class_name MineMagnets
extends RefCounted
## The rule of the Magnet Vault: magnet rock grips the cable that lies beside it. Every
## gripped tile ties up more cable and slows the winch. With it the two hazards of the
## layer: spark veins that shock through the cable or set hemp on fire, and pulse stones that
## drag the miner. Static functions on a MineSim.

## Share of its time the winch loses per gripped tile.
const GRIP_SLOW: float = 0.045
const STEP: int = 6
const SPARK_EVERY: int = 300
const SPARK_AIR_LOSS: float = 0.05
const PULSE_PERIOD: int = 540
const PULSE_WARN: int = 90
const PULSE_PULL: int = 84
const PULSE_REACH: int = 6
const PULSE_AIR_LOSS: float = 0.08
## Ticks per tile the miner is dragged.
const DRAG_TICKS: int = 10


static func update(sim: MineSim) -> void:
	sim.dragged = false
	if sim.ticks % STEP == 0:
		_feel_the_cable(sim)
	if sim.cell.y >= MineWorld.LAYER4_ROW and not sim.tales.still:
		_update_pulses(sim)


## Nothing pulls at the cable: the magnets sleep, or a fresh tone runs through it.
static func lets_go(sim: MineSim) -> bool:
	return sim.gear.has_relic(RelicTable.POLE) or sim.tales.still or sim.fork.magnets_off > 0


## Tiles of cable the magnet rock holds on to.
static func grip(sim: MineSim, rope: CableRope) -> float:
	if sim.gear.grip <= 0.0 or rope.end.y < sim.world.magnets_from() * CableRope.UNIT:
		return 0.0
	if lets_go(sim):
		return 0.0
	var held: int = 0
	for cell: Vector2i in rope.cells():
		if sim.world.beside(cell.x, cell.y, Tiles.MAGNET):
			held += 1
	return float(held) * sim.gear.grip


## Where a pulse stone stands in its beat: 0 quiet, 1 humming, 2 pulling.
static func pulse_phase(sim: MineSim, stone: Vector2i) -> int:
	var beat: int = _beat(sim, stone)
	if beat >= PULSE_PERIOD - PULSE_PULL:
		return 2
	return 1 if beat >= PULSE_PERIOD - PULSE_PULL - PULSE_WARN else 0


## Open cells from which a pulse stone can pull.
static func pull_cells(sim: MineSim, stone: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for dir: Vector2i in MineSim.DIRS:
		for step: int in range(1, PULSE_REACH + 1):
			var cell: Vector2i = stone + dir * step
			if sim.world.is_solid(cell.x, cell.y):
				break
			cells.append(cell)
	return cells


## Extra power the Magnet shoe gives the drill right now.
static func shoe_power(sim: MineSim) -> int:
	if not sim.gear.has_relic(RelicTable.SHOE):
		return 0
	return mini(int(sim.grip * RelicTable.SHOE_POWER), RelicTable.SHOE_MOST)


static func _beat(sim: MineSim, stone: Vector2i) -> int:
	return posmod(sim.ticks + stone.x * 71 + stone.y * 37, PULSE_PERIOD)


static func _feel_the_cable(sim: MineSim) -> void:
	var free: bool = lets_go(sim)
	var pull: float = 0.0 if free else sim.gear.grip
	var before: float = float(sim.held_cells.size()) * pull
	sim.held_cells.clear()
	if sim.cable_cut or sim.cell.y < sim.world.magnets_from():
		sim.grip = 0.0
		return
	var touches_spark: Vector2i = Vector2i(-1, -1)
	for cell: Vector2i in sim.rope.cells():
		if sim.gear.grip > 0.0 and sim.world.beside(cell.x, cell.y, Tiles.MAGNET):
			sim.held_cells.append(cell)
		if sim.world.beside(cell.x, cell.y, Tiles.SPARK):
			touches_spark = cell
	sim.grip = float(sim.held_cells.size()) * pull
	sim.peak("held_peak", sim.held_cells.size())
	sim.peak("grip_peak", ceili(sim.grip))
	if before < 3.0 and sim.grip >= 3.0:
		sim.emit(MineSim.Ev.GRIPPED, sim.cell)
	if touches_spark.x < 0 or sim.ticks % SPARK_EVERY != 0 or sim.at_base():
		return
	sim.count("sparks")
	var smoulder: float = CableTable.SPARK_HEAT[sim.gear.cable]
	if sim.gear.has_relic(RelicTable.EATER):
		MineAir.gain(sim, RelicTable.EATER_AIR)
	elif sim.gear.cable == CableTable.GLASS:
		sim.strand.add_stress(sim, MineStrand.SPARK_STRESS)
	elif smoulder > 0.0:
		sim.heat += smoulder * sim.gear.heat_rate / CableTable.HEAT[sim.gear.cable]
	else:
		sim.air = maxf(sim.air - float(sim.gear.air_ticks) * SPARK_AIR_LOSS, 1.0)
	sim.emit(MineSim.Ev.SPARK, touches_spark)


static func _update_pulses(sim: MineSim) -> void:
	for stone: Vector2i in sim.pulses:
		var gap: Vector2i = (stone - sim.cell).abs()
		if gap.y > 30:
			continue
		var beat: int = _beat(sim, stone)
		if beat == PULSE_PERIOD - PULSE_PULL - PULSE_WARN:
			sim.emit(MineSim.Ev.PULSE_WARN, stone)
		elif beat == PULSE_PERIOD - PULSE_PULL:
			sim.emit(MineSim.Ev.PULSE, stone)
		if beat < PULSE_PERIOD - PULSE_PULL or (gap.x != 0 and gap.y != 0):
			continue
		if sim.at_base() or not pull_cells(sim, stone).has(sim.cell):
			continue
		if sim.rigging.rides(sim):
			# The ring holds him.
			RigRules.note(sim, "line", "pulse")
			continue
		_drag(sim, stone)


## One tile towards the stone, and a blow when he gets there.
static func _drag(sim: MineSim, stone: Vector2i) -> void:
	sim.dragged = true
	if sim.move_left > 0:
		return
	var next: Vector2i = sim.cell + (stone - sim.cell).sign()
	if next != stone:
		if sim.walk(next):
			sim.hurry(DRAG_TICKS)
		return
	if sim.ticks - sim.last_pulse_hit < PULSE_PULL:
		return
	sim.last_pulse_hit = sim.ticks
	sim.air = maxf(sim.air - float(sim.gear.air_ticks) * PULSE_AIR_LOSS, 1.0)
	sim.emit(MineSim.Ev.PULSE_HIT, sim.cell)
