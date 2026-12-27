class_name EndlessRules
extends RefCounted
## The mine under the heart. Every round is the Kiln, the Vault and the Living Rock again,
## newly dug, deeper, on less cable and with the dangers of one layer leaking into the
## others. The depth goes on counting, and it is what the best list keeps. Static.

const SEED_STEP: int = 7919
## Tiles of cable that are gone for good in every round after the first, up to a point.
const CABLE_LOSS: float = 4.0
const MOST_LOSS: float = 20.0
const BOARD: String = "endless_depth"
## Share of soft rock that turns into a stranger per round, and the most it can be.
const MIX_SHARE: float = 0.012
const MIX_MOST: float = 0.05
## Counters of a descent: what the last bag of this miner is worth, and that he found it.
const PACK: String = "pack"
const PACK_FOUND: String = "pack_found"
## Paid for the pack at least: it holds his good lamp.
const PACK_LEAST: int = 400
const PACK_ROWS: int = 7


## The first round, right under the place where the heart was. It starts in the Ember Hall.
static func start(
	world_seed: int,
	levels: Dictionary,
	cable: int,
	shift: int = 0,
	relics: PackedInt32Array = PackedInt32Array()
) -> MineSim:
	var sim: MineSim = MineSim.new(
		world_seed, levels, MineWorld.generate_endless(world_seed, 0), cable, shift
	)
	sim.goal_layer = DemoRules.ENDLESS
	sim.depth_offset = MineWorld.HEART_ROW - MineWorld.LAYER3_ROW
	sim.relics = relics.duplicate()
	sim.gear = Loadout.from_levels(levels, relics, cable, shift)
	sim.begin_at_station(1)
	return sim


## The nature of a round: none in the first, then one after the other.
static func nature(number: int) -> int:
	return 0 if number <= 0 else 1 + (number - 1) % (NatureTable.COUNT - 1)


## The round after this one. The miner keeps his relics, his bag and what he sold.
static func next(sim: MineSim, dug: MineWorld = null) -> MineSim:
	var number: int = sim.round_number + 1
	var world_seed: int = sim.world.seed_value + SEED_STEP
	var world: MineWorld = dug if dug != null else dig_next(sim.world.seed_value, number)
	var deeper: MineSim = MineSim.new(world_seed, sim.levels, world, sim.cable, sim.shift)
	deeper.goal_layer = DemoRules.ENDLESS
	deeper.round_number = number
	deeper.depth_offset = sim.depth_offset + MineWorld.HEART_ROW - MineWorld.LAYER3_ROW
	deeper.cut_loss = maxf(sim.cut_loss, cable_loss(number))
	deeper.relics = sim.relics.duplicate()
	deeper.gear = Loadout.from_levels(sim.levels, deeper.relics, sim.cable, sim.shift)
	deeper.relics_open = sim.relics_open.duplicate()
	deeper.bell_used = sim.bell_used
	deeper.spare_cable = sim.spare_cable
	deeper.cargo = sim.cargo.duplicate()
	deeper.banked = sim.banked
	deeper.dives = sim.dives
	deeper.ticks = sim.ticks
	deeper.tally = sim.tally.duplicate()
	deeper.blind = sim.blind
	deeper.begin_at_station(1)
	deeper.restock()
	deeper.air = float(deeper.gear.air_ticks)
	MineItems.sell(deeper)
	deeper.banked += sim.tales.deliver()
	if sim.tales.open:
		TripDealer.fall(sim, deeper)
	return deeper


## Where the last descent of this miner ended lies what he had with him: his lamp, his pack and
## the ore of that bag. Laid into the round that goes as deep as that.
static func lay_pack(sim: MineSim, pack: Vector2i) -> bool:
	var row: int = pack.x - 1 - sim.depth_offset
	if pack.y <= 0 or row < MineWorld.KILN_ROW or row >= MineWorld.HEART_ROW:
		return false
	if sim.tally.has(PACK_FOUND):
		return false
	var rng: SimRng = SimRng.new(sim.world.seed_value ^ 0x1A57)
	var size: Vector2i = RoomTable.size(RoomTable.LAST_LAMP)
	var low: int = clampi(row, MineWorld.KILN_ROW + 5 + PACK_ROWS, MineWorld.LOCK_ROW - 4)
	for reach: int in [PACK_ROWS, PACK_ROWS * 2, PACK_ROWS * 4]:
		var rows: Vector2i = Vector2i(maxi(low - reach, MineWorld.KILN_ROW + 5), low + 2)
		var at: Vector2i = RoomSpot.find(sim.world, rng, size, rows)
		if at.x >= 0:
			LateRoom.build(sim, RoomTable.LAST_LAMP, at, MineWorld.layer_of(at.y))
			sim.tally[PACK] = pack.y
			return true
	return false


## What a descent that ended here leaves behind: metres and copper. A pack nobody has fetched
## yet stays where it is unless this one is worth more.
static func leave_pack(profile: Profile, sim: MineSim) -> void:
	fetch_pack(profile, sim)
	var worth: int = maxi(sim.cargo_value() + sim.tales.purse, PACK_LEAST)
	if worth >= profile.pack.y:
		profile.pack = Vector2i(sim.cell.y + 1 + sim.depth_offset, worth)


static func fetch_pack(profile: Profile, sim: MineSim) -> void:
	if runs(sim) and sim.tally.has(PACK_FOUND):
		profile.pack = Vector2i.ZERO


## The mine of round number, under the one with this seed. Takes a frame or two, so the game
## digs it on another thread while the miner is still on his way.
static func dig_next(seed_above: int, number: int) -> MineWorld:
	return MineWorld.generate_endless(seed_above + SEED_STEP, number)


## True for a mine without a bottom.
static func runs(sim: MineSim) -> bool:
	return sim.goal_layer == DemoRules.ENDLESS


static func cable_loss(number: int) -> float:
	return minf(CABLE_LOSS * float(number), MOST_LOSS)


## True when the miner has fallen through the bottom of this round.
static func is_over(sim: MineSim) -> bool:
	return (
		runs(sim) and sim.state == MineSim.State.PLAYING and sim.cell.y >= MineWorld.HEART_ROW + 1
	)


## Strangers in the rock: hot rock and glands in the Vault, magnets and sparks in the
## Living Rock, glands in the Kiln. None in the first round.
static func mix(world: MineWorld, number: int) -> void:
	if number <= 0:
		return
	var rng: SimRng = SimRng.new(world.seed_value ^ 0x33D1E5)
	var share: float = minf(MIX_SHARE * float(number), MIX_MOST)
	for y: int in range(MineWorld.KILN_ROW + 4, MineWorld.HEART_ROW - 4):
		for x: int in range(2, MineWorld.WIDTH - 2):
			if not rng.chance(share):
				continue
			match world.tile(x, y):
				Tiles.BASALT, Tiles.SLAG:
					world.set_tile(x, y, Tiles.GLAND)
				Tiles.FERRITE, Tiles.RUST:
					world.set_tile(x, y, Tiles.HOTROCK if rng.chance(0.6) else Tiles.GLAND)
				Tiles.BONE, Tiles.MARROW:
					world.set_tile(x, y, Tiles.MAGNET if rng.chance(0.6) else Tiles.SPARK)
