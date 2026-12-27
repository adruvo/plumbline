class_name PerkRules
extends RefCounted
## What relics and patents do in the mine, all in one place: the rest of the sim asks here at the
## moment something happens and never by the name of a relic. What they only add to the kit stands
## in their records, see RelicTable and PatentTable. Static functions on a MineSim.


static func _has(sim: MineSim, relic: int) -> bool:
	return sim.gear.has_relic(relic)


## --- Air ---


## Air used in a tick for which the place where he stands asks amount.
static func breath(sim: MineSim, amount: float) -> float:
	if _has(sim, RelicTable.AIRPIN) and MineAir.near_piton(sim):
		return 0.0
	if sim.cable_cut:
		return amount
	if _has(sim, RelicTable.AIRHOSE):
		var out: float = clampf(sim.cable_used() / MineCable.limit(sim), 0.0, 1.0)
		amount *= lerpf(RelicTable.AIRHOSE_DRAIN.x, RelicTable.AIRHOSE_DRAIN.y, out)
	if _has(sim, RelicTable.PLUMB) and sim.rope.total_corners() <= RelicTable.PLUMB_BENDS:
		amount *= RelicTable.PLUMB_DRAIN
	if _has(sim, PatentTable.BREATHER):
		amount *= PatentTable.BREATH
	return amount


## The first blackout may end at the winch.
static func wakes_up(sim: MineSim) -> bool:
	return _has(sim, RelicTable.BELL) and not sim.bell_used


## Gas he can breathe.
static func in_gas(sim: MineSim) -> void:
	if _has(sim, RelicTable.CANARY):
		MineAir.gain(sim, RelicTable.CANARY_AIR)


static func bud(sim: MineSim) -> void:
	if _has(sim, RelicTable.GREENLUNG):
		MineAir.gain(sim, RelicTable.BUD_AIR)


## A spark along the cable. True when it did him good.
static func eats_spark(sim: MineSim) -> bool:
	if not _has(sim, RelicTable.EATER):
		return false
	MineAir.gain(sim, RelicTable.EATER_AIR)
	return true


## He is in a room for the first time.
static func found_room(sim: MineSim) -> void:
	if not _has(sim, RelicTable.ECHO):
		return
	sim.air = float(sim.gear.air_ticks)
	var shown: int = 0
	for room: Vector4i in sim.rooms:
		if room.w == 0 and room.z > sim.cell.y and shown < RelicTable.ECHO_ROOMS:
			MineItems.chart_room(sim, room)
			shown += 1


## --- Drill and dynamite ---


## Drill power on top of the bit.
static func power(sim: MineSim) -> int:
	var more: int = 0
	if _has(sim, RelicTable.WORM):
		more += mini(sim.rope.total_corners() / RelicTable.WORM_BENDS, RelicTable.WORM_MOST)
	if _has(sim, RelicTable.SHOE):
		more += mini(int(sim.grip * RelicTable.SHOE_POWER), RelicTable.SHOE_MOST)
	return more


## What a hit of this strength is worth.
static func hit(sim: MineSim, strength: int) -> int:
	if strength <= 0 or sim.cable_cut:
		return strength
	if _has(sim, RelicTable.INCH) and sim.cable_left() <= RelicTable.INCH_FROM:
		strength *= 2
	if _has(sim, PatentTable.PLUMBDRILL):
		var bends: int = sim.rope.total_corners()
		if bends <= PatentTable.STRAIGHT:
			strength *= PatentTable.BITE
		elif bends > PatentTable.CROOKED:
			strength = maxi(strength / PatentTable.BITE, 1)
	return strength


## The tile he broke and what lies beside it is hooked.
static func reaps_beside(sim: MineSim) -> bool:
	return _has(sim, RelicTable.HOOK) and not sim.cable_cut


static func geode(sim: MineSim) -> bool:
	return _has(sim, RelicTable.GEODE)


static func drops_shaft(sim: MineSim) -> bool:
	return _has(sim, RelicTable.CHARGE)


static func spares_cable(sim: MineSim) -> bool:
	return _has(sim, RelicTable.FUSE) or _has(sim, PatentTable.FUSELINE)


static func ore_comes_along(sim: MineSim) -> bool:
	return _has(sim, PatentTable.FUSELINE) and not sim.cable_cut


## Cells at which one stick goes off: at his feet, at the last bend, or at every piton.
static func charges(sim: MineSim) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not sim.cable_cut and _has(sim, PatentTable.FUSELINE):
		for at: int in range(sim.rope.points.size() - 1, -1, -1):
			if sim.rope.kinds[at] == CableRope.PITON:
				cells.append(sim.rope.points[at] / CableRope.UNIT)
		if not cells.is_empty():
			return cells
	if not sim.cable_cut and _has(sim, RelicTable.FUSE):
		var corner: int = sim.rope.last_corner()
		var rock: Vector2i = sim.rope.corner_tile(corner) if corner >= 0 else Vector2i(-1, -1)
		if rock.x >= 0:
			return [rock]
	return [sim.cell]


## --- Cable and winch ---


## Tiles of cable on top of what is on the drum.
static func length(sim: MineSim) -> float:
	var more: float = 0.0
	if _has(sim, RelicTable.KNIFE):
		more += RelicTable.KNIFE_SPARE * float(sim.rope.piton_count())
	if _has(sim, RelicTable.PULLEY):
		var pins: int = mini(sim.rope.piton_count(), RelicTable.PULLEY_MOST)
		more += RelicTable.PULLEY_LENGTH * float(pins)
	if _has(sim, RelicTable.POLE):
		var held: float = float(sim.held_cells.size()) * RelicTable.POLE_LENGTH
		more += minf(held, RelicTable.POLE_MOST)
	return more


## Multiplier of the ticks of the winch for this load, and for the heat of the cable.
static func pull(sim: MineSim, load: float) -> float:
	if _has(sim, RelicTable.TROLLEY):
		load *= RelicTable.TROLLEY_WEIGHT
	var ticks: float = 1.0 + load * MineCable.LOAD_SLOW
	if _has(sim, RelicTable.BALLAST):
		ticks = 1.0 / (1.0 + load * RelicTable.BALLAST_LIFT)
	if _has(sim, RelicTable.COIL):
		return ticks / (1.0 + sim.heat)
	return ticks * (1.0 + sim.heat * MineCable.HEAT_SLOW)


## Extra bite of the cable at a bend, -1 when it cuts no more than its own rock.
static func melts(sim: MineSim) -> int:
	var warm: bool = _has(sim, RelicTable.HOTWIRE) and sim.heat >= RelicTable.HOTWIRE_FROM
	return RelicTable.HOTWIRE_BITE if warm else -1


static func saws_ore(sim: MineSim) -> bool:
	return _has(sim, RelicTable.HARVEST)


static func ties_pitons(sim: MineSim) -> bool:
	return _has(sim, RelicTable.KNIFE)


static func magnets_let_go(sim: MineSim) -> bool:
	return _has(sim, RelicTable.POLE)


## Something is about to part the cable. True when a piton went instead.
static func takes_the_cut(sim: MineSim) -> bool:
	return _has(sim, RelicTable.SHEARPIN) and sim.rope.tear_piton()


## The cable has parted.
static func after_cut(sim: MineSim) -> void:
	if _has(sim, PatentTable.BREATHER):
		# He breathed through it.
		sim.gives_up = true


static func has_trolley(sim: MineSim) -> bool:
	return _has(sim, RelicTable.TROLLEY)


## Multiplier of the price of ore for the bends of this trip.
static func pay(sim: MineSim, bends: int) -> float:
	if not _has(sim, RelicTable.BEADS):
		return 1.0
	return 1.0 + RelicTable.BEADS_PAY * float(mini(bends, RelicTable.BEADS_MOST))
