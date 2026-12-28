class_name MineAir
extends RefCounted
## The air tank of a MineSim: what drains it, the refill at a winch and what happens when
## it is empty. Static functions.

## Multiplier of the air a miner uses anywhere in the Kiln, and beside hot rock or lava.
const KILN_DRAIN: float = 1.4
const HOT_DRAIN: float = 2.2
## The same for a miner who climbs without a cable.
const FREE_CLIMB_DRAIN: float = 1.25
## In a place of a journey nobody has solved yet: a shaft of the old crew brings air down, so that
## there is time to think.
const PLACE_DRAIN: float = 0.25
## Tally of the times the men at a station pulled him up.
const CREW: String = "crew_pulled"


static func update(sim: MineSim) -> void:
	var full: float = float(sim.gear.air_ticks)
	if sim.at_base():
		var top: float = maxf(TwistRules.tank(sim), sim.air)
		sim.air = minf(sim.air + full / MineSim.SURFACE_REFILL_TICKS, top)
		return
	sim.air -= drain(sim) * (PLACE_DRAIN if _is_in_a_place(sim) else 1.0)
	if sim.in_gas():
		PerkRules.in_gas(sim)
	if sim.air > 0.0 and not sim.gives_up:
		return
	sim.gives_up = false
	sim.air = 0.0
	# What hangs on the cable is pulled in without him.
	sim.runner.come_home(sim)
	sim.rigging.loads.come_home(sim)
	if _is_pulled_up(sim):
		sim.count(CREW)
		_wake_up(sim, 1)
		return
	if PerkRules.wakes_up(sim):
		sim.bell_used = true
		_wake_up(sim, 0)
		return
	sim.rigging.loads.come_home(sim, true)
	sim.state = MineSim.State.LOST
	sim.emit(MineSim.Ev.BLACKOUT, sim.cell)


## Air used in one tick where the miner stands.
static func drain(sim: MineSim) -> float:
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
	if sim.cable_cut:
		amount *= FREE_CLIMB_DRAIN
	if sim.in_water():
		amount *= MineSim.WATER_DRAIN
	if sim.haul.item == RoomTable.Item.MAN:
		amount *= MineHaul.MAN_DRAIN
	return PerkRules.breath(sim, amount)


static func _is_in_a_place(sim: MineSim) -> bool:
	var number: int = sim.journey.place_at(sim.cell) if sim.journey.count() > 0 else -1
	return number >= 0 and not sim.journey.is_done(number) and not sim.cable_cut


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


## Once in every mine with a journey the men at the station pull him up, when he still hangs on
## their cable. The heart they do not pull.
static func _is_pulled_up(sim: MineSim) -> bool:
	if sim.journey.count() == 0 or sim.stations == 0 or sim.tally.has(CREW):
		return false
	return not sim.cable_cut and not sim.carries_heart


## The Guardian bell, or the men at the station: the bag is lost, he wakes up at the winch.
static func _wake_up(sim: MineSim, by: int) -> void:
	sim.cargo.fill(0)
	sim.haul.drop(sim)
	sim.cable_cut = false
	sim.cell = sim.anchor
	sim.prev_cell = sim.anchor
	sim.move_left = 0
	MineCable.restring(sim, sim.anchor)
	sim.light_dirty = true
	sim.emit(MineSim.Ev.RESCUE, sim.cell, by)
	MineHalls.arrive(sim)
