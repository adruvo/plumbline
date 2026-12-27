class_name RigPrey
extends RefCounted
## Three of the hunters go for what climbs a fixed line: a lump or a bag creaks on its way up. The
## mole tears the line, the salamander heats it, the crab stops what hangs on it. The miner is told
## when one sets out, and has time to ride there and drill at it, to strike his fork or to take the
## line in. An empty line is nothing to them, and to the eel and the warden no line ever is: there
## is no slack in it. Chain is not to be bitten. Static functions on a MineHunter and a MineSim.

const NOWHERE: Vector2i = Vector2i(-1, -1)
## The kinds that go for a line, and the one that lives beside lines, by layer from the second on.
const KINDS: PackedInt32Array = [
	HunterTable.Kind.MOLE, HunterTable.Kind.SALAMANDER, HunterTable.Kind.CRAB
]
## Tiles from which a hunter hears a line creak, and how far from the load it bites.
const HEARS: float = 9.0
const NEAR_LOAD: int = 6
## Ticks it gnaws at a line: twice as long as at the live cable, whose owner is there.
const GNAW_TICKS: int = 270
## Chance that a lump on its way up wakes one that lives beside the line, and where that is.
const WAKES: float = 0.45
const DEN: Vector2i = Vector2i(4, 7)
const TRIES: int = 24


## The cell of a line this hunter goes for, NOWHERE when it hunts the miner.
static func of(sim: MineSim, hunter: MineHunter) -> Vector2i:
	if not KINDS.has(hunter.kind) or sim.cable == CableTable.CHAIN:
		return NOWHERE
	var best: Vector2i = NOWHERE
	var nearest: float = HEARS
	for bag: RigLoads.Load in sim.rigging.loads.all:
		if bag.line.root != sim.anchor:
			continue
		var step: int = clampi(ceili(bag.step), 0, bag.line.way.size() - 1)
		# Ahead of the load: there the line tears with everything on it.
		for at: int in range(maxi(step - NEAR_LOAD, 1), step + 1):
			var cell: Vector2i = bag.line.way[at]
			var far: float = Vector2(cell).distance_to(Vector2(hunter.at))
			if cell.y >= 0 and far < nearest:
				nearest = far
				best = cell
	return best


## A hunter sets out for a line: the sign goes to the place on the line.
static func announce(sim: MineSim, hunter: MineHunter) -> void:
	var before: Vector2i = hunter.prey
	hunter.prey = of(sim, hunter)
	if hunter.prey == NOWHERE or before != NOWHERE:
		return
	RigRules.note(sim, "line", "prey")
	sim.emit(MineSim.Ev.RIG, hunter.prey, MineRigging.Sign.HUNTED)


## A lump sets off. The first one of a miner goes up in peace.
static func stir(sim: MineSim, line: FixedLine) -> void:
	var hunter: MineHunter = sim.tales.hunter
	var layer: int = MineWorld.layer_of(maxi(line.hitch().y, 0))
	if layer < 2 or layer > 4 or hunter.mood != MineHunter.Mood.NONE:
		return
	if sim.rigging.lodes.home == 0 or not sim.rng.chance(WAKES):
		return
	for attempt: int in TRIES:
		var beside: Vector2i = line.way[sim.rng.pick_index(line.way.size())]
		var side: int = 1 if sim.rng.chance(0.5) else -1
		var den: Vector2i = beside + Vector2i(side * sim.rng.range_int(DEN.x, DEN.y), 0)
		if den.y < MineWorld.LAYER2_ROW or MineWorld.layer_of(den.y) != layer:
			continue
		if sim.world.is_solid(den.x, den.y) and MineHunter.passes(sim, den):
			hunter.sleep_at(den, KINDS[layer - 2], layer)
			sim.count("rig_stirred")
			return


## One of this kind is on its way to a line.
static func is_after_a_line(sim: MineSim, kind: int) -> bool:
	for beast: MineHunter in HunterPack.both(sim):
		if beast.kind == kind and beast.prey != NOWHERE:
			return true
	return false
