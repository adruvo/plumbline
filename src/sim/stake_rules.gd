class_name StakeRules
extends RefCounted
## What a blackout costs besides the bag, the mine and the job: a third of what was sold in this
## mine. It is not gone. It lies with his pack in the next mine, about as deep as he fell but where
## his cable goes, and whoever fetches it has all of it back. Upgrades are never touched. In the
## mine without a bottom EndlessRules.leave_pack does the same. Static functions.

const SHARE: float = 1.0 / 3.0
## Money nobody takes: the next small part is always in reach.
const KEPT: int = 60
## Less than this is not worth a lamp.
const LEAST: int = 25
const GAPS: Vector2i = Vector2i(2, 6)
const NEAR_END: int = 8
## Tiles of cable he should have left where the pack lies.
const SPARE: int = 8


## The mine is over. Takes the share out of the purse and leaves the pack behind; a pack that still
## lies somewhere is given up for a heavier one only. Returns the coins that are gone for now.
static func note(profile: Profile, sim: MineSim) -> int:
	if not sim.tales.open or EndlessRules.runs(sim):
		return 0
	if sim.tally.has(EndlessRules.PACK_FOUND):
		profile.lost_pack = Vector2i.ZERO
	if sim.state != MineSim.State.LOST:
		return 0
	var coins: int = share_of(profile, sim)
	var worth: int = coins + sim.cargo_value() + sim.tales.purse
	if worth < LEAST:
		return 0
	profile.money -= coins
	if worth >= profile.lost_pack.y:
		profile.lost_pack = Vector2i(sim.cell.y + 1, worth)
	return coins


static func share_of(profile: Profile, sim: MineSim) -> int:
	return clampi(int(float(sim.banked) * SHARE), 0, maxi(profile.money - KEPT, 0))


## Lays the pack into a fresh mine. False when there is none, or no place for it.
static func lay(sim: MineSim, profile: Profile) -> bool:
	var pack: Vector2i = profile.lost_pack
	if pack.y <= 0 or EndlessRules.runs(sim) or sim.tally.has(EndlessRules.PACK):
		return false
	var size: Vector2i = RoomTable.size(RoomTable.LAST_LAMP)
	var reach: int = maxi(sim.anchor.y, 0) + int(MineCable.limit(sim)) - SPARE
	# Never over the winch he begins at.
	var top: int = maxi(sim.anchor.y, 0)
	var low: int = maxi(mini(pack.x, reach), top + 9)
	var rng: SimRng = SimRng.new(sim.world.seed_value ^ 0x1A57)
	for near: int in [NEAR_END, NEAR_END * 3]:
		var rows: Vector2i = Vector2i(maxi(low - near, top + 4), low)
		var at: Vector2i = LateRoom.spot(sim, size, rng, rows, GAPS, near)
		if at.x >= 0:
			LateRoom.build(sim, RoomTable.LAST_LAMP, at, MineWorld.layer_of(at.y))
			sim.tally[EndlessRules.PACK] = pack.y
			for y: int in size.y:
				for x: int in size.x:
					sim.light.chart(at.x + x, at.y + y)
			return true
	return false
