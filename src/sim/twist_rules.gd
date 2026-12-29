class_name TwistRules
extends RefCounted
## What is different in this round of the endless mine, see TwistTable: laid out where it begins,
## one of two, and gone when he falls through its bottom. In a mine with a heart of its own it is
## laid out at the winch of the third layer and gone at the next winch; a kind of mine he was in
## before has one under every winch but the last. Static functions on a MineSim; the counters it
## needs are in MineSim.tally.

## Lowest row of this trip, and the twist of the round before.
const LOWEST: String = "twist_row"
const LAST: String = "twist_last"
## One bit for each he ever had, the row of the winch the last two were laid out at, and that he
## was in such a mine before.
const HAD: String = "twists_had"
const ASKED: String = "twist_asked"
const AGAIN: String = "twist_again"


static func has(sim: MineSim, twist: int) -> bool:
	return sim.gear.has_relic(twist)


## The twist of this round, -1 for none.
static func taken(sim: MineSim) -> int:
	for relic: int in sim.relics:
		if TwistTable.is_valid(relic):
			return relic
	return -1


## Two for the round that begins, never the one he just had. Whoever has brought up the Old Drum
## has three to choose from.
static func lay_out(sim: MineSim) -> void:
	var rng: SimRng = SimRng.new(sim.world.seed_value ^ 0x7E157)
	var all: Array = range(TwistTable.FIRST, TwistTable.FIRST + TwistTable.COUNT)
	all.erase(sim.tally.get(LAST, -1))
	rng.shuffle(all)
	sim.offer = PackedInt32Array(all.slice(0, 3 if sim.tally.has(DrumRules.UP) else 2))
	sim.offer_pick = 0
	sim.emit(MineSim.Ev.OFFER, sim.cell, sim.offer[0])


## He is back at a winch of a mine with a heart of its own: what was different above it is over.
static func at_winch(sim: MineSim) -> void:
	if not sim.tally.has(Journey.EXPEDITION):
		return
	if sim.tally.get(ASKED, 0) != sim.anchor.y and taken(sim) >= 0:
		drop(sim)
		MineItems.refit(sim)
	if not _asks_at(sim) or not sim.offer.is_empty() or sim.carries_heart:
		return
	sim.tally[ASKED] = sim.anchor.y
	sim.offer = _of_mine(sim)
	sim.offer_pick = 0
	sim.emit(MineSim.Ev.OFFER, sim.cell, sim.offer[0])


static func _asks_at(sim: MineSim) -> bool:
	if sim.anchor.y <= Loose.whole(sim.tally.get(ASKED, 0)):
		return false
	if sim.tally.has(AGAIN):
		return sim.anchor.y > 0 and sim.anchor != MineWorld.HEART_STATION
	return sim.anchor == MineWorld.STATION


## Two that go with this mine: first those he never had, and of these the one it is known for.
static func _of_mine(sim: MineSim) -> PackedInt32Array:
	var nature: int = sim.world.nature
	var all: Array = range(TwistTable.FIRST, TwistTable.FIRST + TwistTable.COUNT)
	SimRng.new(sim.world.seed_value ^ 0x7E157 ^ sim.anchor.y).shuffle(all)
	all.erase(TwistTable.OF_MINE[nature])
	all.push_front(TwistTable.OF_MINE[nature])
	var had: int = sim.tally.get(HAD, 0)
	var fresh: PackedInt32Array = PackedInt32Array()
	var known: PackedInt32Array = PackedInt32Array()
	for twist: int in all:
		if TwistTable.never[nature].has(twist):
			continue
		if has_had(had, twist):
			known.append(twist)
		else:
			fresh.append(twist)
	fresh.append_array(known)
	return fresh.slice(0, 2)


## What the sticks took from his drill: at a door no stick opens it bites as it always did, or he
## would never get to the next winch.
static func door_bite(sim: MineSim) -> int:
	if not has(sim, TwistTable.POWDER):
		return 0
	return ceili(float(sim.gear.drill_power) / TwistTable.BITE) - sim.gear.drill_power


static func has_had(met: int, twist: int) -> bool:
	return met & (1 << (twist - TwistTable.FIRST)) != 0


static func take(sim: MineSim, twist: int) -> void:
	drop(sim)
	sim.relics.append(twist)
	sim.tally[LAST] = twist
	var had: int = sim.tally.get(HAD, 0)
	sim.tally[HAD] = had | (1 << (twist - TwistTable.FIRST))
	MineItems.refit(sim)
	sim.air = minf(sim.air, tank(sim))
	sim.emit(MineSim.Ev.TWIST, sim.cell, twist)


## The round is over: what he carries goes on without it.
static func drop(sim: MineSim) -> void:
	var kept: PackedInt32Array = PackedInt32Array()
	for relic: int in sim.relics:
		if not TwistTable.is_valid(relic):
			kept.append(relic)
	sim.relics = kept


## Every tick of a trip.
static func update(sim: MineSim) -> void:
	var twist: int = taken(sim)
	if twist < 0:
		return
	if sim.at_base():
		sim.tally[LOWEST] = sim.cell.y
		return
	match twist:
		TwistTable.DEEPAIR:
			_breathe(sim)
		TwistTable.POWDER:
			if sim.ticks % TwistTable.STICK == 0 and sim.dynamite_left < sim.gear.dynamite:
				sim.dynamite_left += 1
				sim.count("twist_sticks")
		TwistTable.ROOF:
			if sim.ticks % TwistTable.FALLS == 0:
				MineShift.crack_ceilings(sim, TwistTable.PIECES, TwistTable.CRACKS)


## Air a winch fills up to.
static func tank(sim: MineSim) -> float:
	var full: float = float(sim.gear.air_ticks)
	return full * TwistTable.HALF_TANK if has(sim, TwistTable.DEEPAIR) else full


## Every row he has not been to on this trip has air in it.
static func _breathe(sim: MineSim) -> void:
	var lowest: int = sim.tally.get(LOWEST, sim.anchor.y)
	if sim.cell.y > lowest:
		sim.tally[LOWEST] = sim.cell.y
		MineAir.gain(sim, TwistTable.ROW_AIR * float(sim.cell.y - lowest))


## The winch of this round has nothing to pull with.
static func is_too_light(sim: MineSim) -> bool:
	if not has(sim, TwistTable.COUNTERWEIGHT) or sim.haul.item > 0:
		return false
	return MineCable.load_share(sim) < TwistTable.WEIGHT


## Multiplier of the ticks of the winch.
static func pull(sim: MineSim) -> float:
	return TwistTable.DROP_SPEED if has(sim, TwistTable.COUNTERWEIGHT) else 1.0


## Two of them are awake on every trip.
static func comes_in_pairs(sim: MineSim) -> bool:
	return has(sim, TwistTable.PAIR)


## One of them is beaten.
static func trophy(sim: MineSim) -> void:
	if comes_in_pairs(sim):
		sim.tales.purse += TwistTable.TROPHY
		sim.count("twist_trophies")


## Pitons are lamps while his own is out.
static func light(sim: MineSim) -> void:
	if not has(sim, TwistTable.NIGHT) or sim.cable_cut:
		return
	for at: int in sim.rope.points.size():
		if sim.rope.kinds[at] == CableRope.PITON:
			var cell: Vector2i = sim.rope.points[at] / CableRope.UNIT
			sim.light.glow(cell, TwistTable.PIN_LIGHT)
