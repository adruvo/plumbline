class_name MineAir
extends RefCounted
## The air tank of a MineSim: what drains it, the refill at a winch and what happens when
## it is empty. Static functions.

## Multiplier of the air a miner uses anywhere in the Kiln, and beside hot rock or lava.
const KILN_DRAIN: float = 1.4
const HOT_DRAIN: float = 2.2
## The same for a miner who climbs without a cable.
const FREE_CLIMB_DRAIN: float = 1.25


static func update(sim: MineSim) -> void:
	var full: float = float(sim.gear.air_ticks)
	if sim.at_base():
		sim.air = minf(sim.air + full / MineSim.SURFACE_REFILL_TICKS, full)
		return
	sim.air -= drain(sim)
	if sim.air > 0.0 and not sim.gives_up:
		return
	sim.gives_up = false
	sim.air = 0.0
	# What hangs on the cable is pulled in without him.
	sim.runner.come_home(sim)
	sim.rigging.loads.come_home(sim)
	if sim.gear.has_relic(RelicTable.BELL) and not sim.bell_used:
		_ring_bell(sim)
		return
	sim.rigging.loads.come_home(sim, true)
	if sim.gear.rescue_share > 0.0:
		MineItems.sell(sim, sim.gear.rescue_share)
	sim.state = MineSim.State.LOST
	sim.emit(MineSim.Ev.BLACKOUT, sim.cell)


## Air used in one tick where the miner stands.
static func drain(sim: MineSim) -> float:
	if sim.gear.has_relic(RelicTable.AIRPIN) and near_piton(sim):
		return 0.0
	if sim.tales.hush > 0:
		return 0.0
	if sim.in_gas() and sim.gear.gas_proof:
		return 0.0
	var amount: float = sim.gear.air_drain * MineShift.drain(sim)
	if sim.in_gas():
		amount *= MineSim.GAS_DRAIN
	if in_the_heat(sim):
		amount *= HOT_DRAIN
	elif sim.cell.y >= MineWorld.KILN_ROW and sim.cell.y < MineWorld.GATE_ROW:
		amount *= KILN_DRAIN
	if sim.gear.has_relic(RelicTable.AIRHOSE) and not sim.cable_cut:
		var out: float = clampf(sim.cable_used() / MineCable.limit(sim), 0.0, 1.0)
		amount *= lerpf(RelicTable.AIRHOSE_DRAIN.x, RelicTable.AIRHOSE_DRAIN.y, out)
	if sim.cable_cut:
		amount *= FREE_CLIMB_DRAIN
	elif sim.gear.has_relic(RelicTable.PLUMB) and _hangs_plumb(sim):
		amount *= RelicTable.PLUMB_DRAIN
	if sim.in_water():
		amount *= MineSim.WATER_DRAIN
	if sim.first.haul == RoomTable.Item.MAN:
		amount *= FirstDives.MAN_DRAIN
	return amount


static func _hangs_plumb(sim: MineSim) -> bool:
	return sim.rope.total_corners() <= RelicTable.PLUMB_BENDS


## Hot rock burns the air around it.
static func in_the_heat(sim: MineSim) -> bool:
	return sim.cell.y >= MineWorld.LAYER2_ROW and MineCable.is_hot(sim, sim.cell)


## Seconds of air the winch needs to bring the miner home from here, as things stand.
## 0 at a winch, and without a cable: then nobody can tell.
static func way_home(sim: MineSim) -> float:
	if sim.at_base() or sim.cable_cut:
		return 0.0
	var ticks: float = sim.rope.length() * float(MineCable.reel_ticks(sim))
	ticks += sim.rigging.ticks_home(sim)
	return ticks * drain(sim) / float(Loadout.TICKS_PER_SECOND)


## Adds a share of a full tank.
static func gain(sim: MineSim, share: float) -> void:
	var full: float = float(sim.gear.air_ticks)
	sim.air = minf(sim.air + full * share, full)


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
	FirstDives.drop(sim)
	sim.cable_cut = false
	sim.cell = sim.anchor
	sim.prev_cell = sim.anchor
	sim.move_left = 0
	MineCable.restring(sim, sim.anchor)
	sim.light_dirty = true
	sim.emit(MineSim.Ev.RESCUE, sim.cell)
	MineHalls.arrive(sim)
