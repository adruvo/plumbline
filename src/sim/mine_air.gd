class_name MineAir
extends RefCounted
## The air tank of a MineSim: what drains it, the refill at a winch and what happens when
## it is empty. Static functions.


static func update(sim: MineSim) -> void:
	var full: float = float(sim.gear.air_ticks)
	if sim.at_base():
		sim.air = minf(sim.air + full / MineSim.SURFACE_REFILL_TICKS, full)
		return
	sim.air -= drain(sim)
	if sim.air > 0.0:
		return
	sim.air = 0.0
	if sim.gear.has_relic(RelicTable.BELL) and not sim.bell_used:
		_ring_bell(sim)
		return
	if sim.gear.rescue_share > 0.0:
		MineItems.sell(sim, sim.gear.rescue_share)
	sim.state = MineSim.State.LOST
	sim.emit(MineSim.Ev.BLACKOUT, sim.cell)


## Air used in one tick where the miner stands.
static func drain(sim: MineSim) -> float:
	if sim.gear.has_relic(RelicTable.AIRPIN) and near_piton(sim):
		return 0.0
	var amount: float = sim.gear.air_drain * MineShift.drain(sim)
	if sim.in_gas() and not sim.gear.gas_proof:
		amount *= MineSim.GAS_DRAIN
	if sim.in_water():
		amount *= MineSim.WATER_DRAIN
	return amount


## Seconds of air the winch needs to bring the miner home from here, as things stand.
## 0 at a winch, and without a cable: then nobody can tell.
static func way_home(sim: MineSim) -> float:
	if sim.at_base() or sim.cable_cut:
		return 0.0
	var ticks: float = sim.rope.length() * float(MineCable.reel_ticks(sim))
	return ticks * sim.gear.air_drain * MineShift.drain(sim) / float(Loadout.TICKS_PER_SECOND)


static func near_piton(sim: MineSim) -> bool:
	for at: int in sim.rope.points.size():
		if sim.rope.kinds[at] != CableRope.PITON:
			continue
		var gap: Vector2i = (sim.rope.points[at] / CableRope.UNIT - sim.cell).abs()
		if maxi(gap.x, gap.y) <= RelicTable.AIRPIN_REACH:
			return true
	return false


## The Guardian bell: the bag is lost, the miner wakes up at the winch.
static func _ring_bell(sim: MineSim) -> void:
	sim.bell_used = true
	sim.cargo.fill(0)
	sim.cable_cut = false
	sim.cell = sim.anchor
	sim.prev_cell = sim.anchor
	sim.move_left = 0
	MineCable.restring(sim, sim.anchor)
	sim.light_dirty = true
	sim.emit(MineSim.Ev.RESCUE, sim.cell)
	MineHalls.arrive(sim)
