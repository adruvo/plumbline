class_name DrumRules
extends RefCounted
## The Old Drum, the last place under the seventh heart: a layer wound out of cable, with a piece of
## every other layer in it, and a heart that is all the hearts one after the other on its way up.
## See docs/drum.md. Static functions.

## Counter of a mine: the miner has brought the drum up before.
const UP: String = "drum_up"
## Tiles to each side that unwind with the one he cuts, and cable a turn is worth.
const TURN: int = 2
const CABLE: float = 1.0
## Hearts it is on the way up, one for so many rows. The broken one is not among them: it does not
## hang on his cable.
const ROWS: int = 6
const HEARTS: PackedInt32Array = [
	NatureTable.PLAIN,
	NatureTable.IRON,
	NatureTable.HOLLOW,
	NatureTable.BURNING,
	NatureTable.LIVING,
	NatureTable.DROWNED,
]
const BONUS: int = 20000


static func is_here(sim: MineSim) -> bool:
	return sim.world.bed_plan == MineBeds.Plan.DRUM


## All seven hearts hang: the wheel turns, and the cable goes down as far as that.
static func is_open(profile: Profile) -> bool:
	return GreatWinch.missing(profile).is_empty()


## A mine that begins at the last winch, over the drum.
static func start(profile: Profile, world_seed: int) -> MineSim:
	var world: MineWorld = MineWorld.generate_drum(world_seed)
	var sim: MineSim = MineSim.new(world_seed, profile.levels, world, profile.cable, profile.shift)
	sim.goal_layer = DemoRules.LAST_LAYER
	sim.relics_open = RelicShelf.open(profile)
	GreatWinch.open(profile, sim)
	sim.begin_at_station(MineWorld.STATIONS.size())
	PatentRules.lay_out_skipped(sim)
	sim.tally["lift"] = MineWorld.STATIONS.size()
	TripDealer.begin(sim, profile)
	return sim


## He has cut a turn: what is wound beside it comes off too, and it is cable he can use.
static func unwind(sim: MineSim, at: Vector2i) -> void:
	for side: int in [-1, 1]:
		for step: int in range(1, TURN + 1):
			var beside: Vector2i = at + Vector2i(side * step, 0)
			if sim.world.tile(beside.x, beside.y) != Tiles.WOUND:
				break
			sim.world.set_tile(beside.x, beside.y, Tiles.EMPTY)
			sim.damage.erase(MineWorld.index(beside.x, beside.y))
			sim.dirty_cells.append(beside)
			sim.emit(MineSim.Ev.BREAK, beside, Tiles.WOUND)
			MineDig.loosen_above(sim, beside)
	sim.spare_cable += CABLE
	sim.count("unwound")
	sim.emit(MineSim.Ev.UNWOUND, at)


## The heart it is where he is now.
static func heart(sim: MineSim) -> int:
	var up: int = maxi(sim.heart_home.y - sim.cell.y, 0) / ROWS
	return HEARTS[up % HEARTS.size()]


## It turns into the next one when he has it high enough. What strains the cable stays.
static func turn(sim: MineSim) -> void:
	var now: int = heart(sim)
	if sim.tally.get("drum_heart", -1) == now:
		return
	sim.tally["drum_heart"] = now
	sim.heart = HeartRule.of(sim)
	sim.count("drum_turns")
	sim.emit(MineSim.Ev.HEART_TURN, sim.cell, now)
