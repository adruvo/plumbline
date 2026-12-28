class_name HunterPack
extends RefCounted
## What hunts on a trip: the beast of the layer, a neighbor of another kind, what they do to each
## other, and all that the rest of the mine asks about them. Static functions on a MineSim; the two
## are in MineSim.tales. See docs/hunters.md.

## Tiles from which one of them minds the other.
const NEAR: int = 2
const FLEES_FROM: int = 4
## Ticks between two beasts that come for the heart.
const RIDE_TICKS: int = 1700
const RIDE_KINDS: Array[int] = [
	HunterTable.Kind.WARDEN, HunterTable.Kind.CRAB, HunterTable.Kind.MOLE
]
const RIDE_GAPS: Vector2i = Vector2i(5, 8)
## Rows over the miner in which the answer to a beast he meets for the first time lies.
const ANSWERS: Dictionary[int, int] = {
	HunterTable.Kind.MOLE: RoomTable.Item.PITONS,
	HunterTable.Kind.CRAB: RoomTable.Item.DYNAMITE,
	HunterTable.Kind.WARDEN: RoomTable.Item.PITONS,
}


static func both(sim: MineSim) -> Array[MineHunter]:
	return [sim.tales.hunter, sim.tales.rival]


static func update(sim: MineSim) -> void:
	var tales: MineTales = sim.tales
	if sim.carries_heart:
		_ride(sim)
	for beast: MineHunter in both(sim):
		if beast.mood == MineHunter.Mood.NONE:
			continue
		beast.update(sim)
		if beast.habit is HuntEel and beast.is_about() and beast.lure.x < 0:
			if (beast.habit as HuntEel).lies_dry(sim, beast):
				beast.perish(sim, "dry")
				continue
		# It is met with the first sign of it.
		if beast.mood > MineHunter.Mood.SLEEP and not sim.at_base():
			var tale: int = TaleTable.hunter_of(beast.kind)
			if not tales.seen.has(tale):
				tales.meet(tale)
	if tales.hunter.mood > MineHunter.Mood.SLEEP and tales.rival.mood > MineHunter.Mood.SLEEP:
		_mind(sim, tales.hunter, tales.rival)
		_mind(sim, tales.rival, tales.hunter)


## What the first does to the second.
static func _mind(sim: MineSim, one: MineHunter, other: MineHunter) -> void:
	if not one.hunts() or not other.hunts():
		return
	var gap: Vector2i = (one.at - other.at).abs()
	var far: int = maxi(gap.x, gap.y)
	match one.kind:
		HunterTable.Kind.SALAMANDER:
			if other.kind == HunterTable.Kind.CRAB and far <= NEAR:
				sim.count("pair_salamander_crab")
				other.end(sim, "rival", MineHunter.Sign.FENDED)
				one.end(sim, "rival")
			elif other.kind == HunterTable.Kind.MOLE and far <= FLEES_FROM:
				sim.count("pair_salamander_mole")
				other.end(sim, "rival", MineHunter.Sign.FENDED)
		HunterTable.Kind.WARDEN:
			if other.kind == HunterTable.Kind.CRAB and far <= NEAR:
				var crab: HuntCrab = other.habit as HuntCrab
				if not crab.sewn and other.mood == MineHunter.Mood.HOLD:
					crab.sewn = true
					sim.count("pair_warden_crab")
					other.tell(sim, MineHunter.Sign.STIR)
			elif other.kind == HunterTable.Kind.MOLE and far <= FLEES_FROM:
				sim.count("pair_warden_mole")
				other.end(sim, "rival", MineHunter.Sign.FENDED)


## While the heart hangs on the cable something is always on its way to it.
static func _ride(sim: MineSim) -> void:
	var beast: MineHunter = sim.tales.hunter
	if beast.is_about() or sim.ticks % RIDE_TICKS != 0:
		return
	var rng: SimRng = SimRng.new(sim.world.seed_value ^ sim.ticks)
	var kind: int = RIDE_KINDS[rng.pick_index(RIDE_KINDS.size())]
	for attempt: int in MineHunter.TRIES:
		var side: int = 1 if rng.chance(0.5) else -1
		var aside: int = side * rng.range_int(RIDE_GAPS.x, RIDE_GAPS.y)
		var den: Vector2i = sim.cell + Vector2i(aside, -rng.range_int(2, 9))
		if sim.world.is_solid(den.x, den.y) and MineHunter.passes(sim, den):
			beast.sleep_at(den, kind, TaleRules.layer_here(sim))
			sim.count("ride_beasts")
			return


## The beast of the layer again, once he knows it, and a neighbor that he knows as well.
static func deal(sim: MineSim, layer: int, rng: SimRng) -> void:
	var tales: MineTales = sim.tales
	var kinds: Array[int] = [layer]
	if tales.deeper:
		# The mine without a bottom has them all.
		kinds = [HunterTable.Kind.MOLE, HunterTable.Kind.SALAMANDER, HunterTable.Kind.EEL]
		kinds.append_array([HunterTable.Kind.CRAB, HunterTable.Kind.WARDEN])
		rng.shuffle(kinds)
	var pair: bool = TwistRules.comes_in_pairs(sim)
	if not tales.hunter.is_about() and _knows(sim, kinds[0]) and (pair or tales.more.is_empty()):
		if pair or rng.chance(HunterTable.AGAIN[layer - 1]):
			tales.hunter.settle(sim, kinds[0], layer, rng)
	if not tales.hunter.is_about() or not _knows(sim, tales.hunter.kind):
		return
	var others: Array = kinds.slice(1) if tales.deeper else HunterTable.NEIGHBORS[layer - 1]
	if others.is_empty() or not (pair or rng.chance(HunterTable.NEIGHBOR)):
		return
	var neighbor: int = others[0]
	if neighbor != tales.hunter.kind and _knows(sim, neighbor):
		tales.rival.settle(sim, neighbor, layer, rng)


static func _knows(sim: MineSim, kind: int) -> bool:
	return sim.tales.known.has(TaleTable.hunter_of(kind))


## The first one of its kind sleeps beside what helps against it.
static func meet_first(sim: MineSim, kind: int, home: int, rng: SimRng) -> bool:
	var beast: MineHunter = sim.tales.hunter
	if not beast.settle(sim, kind, home, rng):
		return false
	if _knows(sim, kind):
		return true
	if kind == HunterTable.Kind.SALAMANDER:
		_lay_puddle(sim, beast.at)
		return true
	if not ANSWERS.has(kind):
		return true
	var rows: Vector2i = TaleTable.ROWS[home - 1]
	for over: int in range(2, 9):
		for side: int in [1, -1]:
			var at: Vector2i = Vector2i(sim.anchor.x + side, beast.at.y - over)
			if sim.items.has(MineWorld.index(at.x, at.y)) or not LateRoom.splits(sim, at, rows):
				continue
			sim.world.set_tile(at.x, at.y, Tiles.EMPTY)
			LateRoom.touch(sim, at)
			sim.items[MineWorld.index(at.x, at.y)] = ANSWERS[kind]
			sim.light.chart(at.x, at.y)
			return true
	return true


static func _lay_puddle(sim: MineSim, den: Vector2i) -> void:
	var size: Vector2i = RoomTable.size(RoomTable.PUDDLE)
	var corners: Array[Vector2i] = []
	for over: int in range(3, 12):
		for aside: int in [-3, -2, -4]:
			corners.append(Vector2i(sim.anchor.x + aside, den.y - over))
	var at: Vector2i = LateRoom.first_free(sim, corners, size)
	if at.x >= 0:
		LateRoom.build(sim, RoomTable.PUDDLE, at, TaleRules.lowest(sim))


## He drives the drill into this cell. True when one of them was there and got it.
static func fend(sim: MineSim, cell: Vector2i) -> bool:
	return sim.tales.hunter.fend(sim, cell) or sim.tales.rival.fend(sim, cell)


## A tone is in the cable at this cell. True when one of them heard it.
static func hear(sim: MineSim, cell: Vector2i, reach: float) -> bool:
	var torn: Dictionary[int, bool] = sim.tales.stitches
	if torn.erase(MineWorld.index(cell.x, cell.y)):
		sim.count("stitches_rung")
		sim.emit(MineSim.Ev.STITCH, cell, 1)
	var one: bool = sim.tales.hunter.hear(sim, cell, reach)
	return sim.tales.rival.hear(sim, cell, reach) or one


## The winch has him at the place one of them holds: it lets go. True when there was one.
static func lets_by(sim: MineSim) -> bool:
	if CableHold.held(sim.rope) < 0:
		return false
	for beast: MineHunter in both(sim):
		if beast.mood == MineHunter.Mood.HOLD:
			if beast.habit is HuntMole or beast.habit is HuntCrab:
				beast.end(sim, "reached", MineHunter.Sign.FENDED)
	CableHold.release(sim)
	return true


## He tied his cable off or stepped onto a line. Only the mole has nothing left to haul then: the
## crab goes on sitting on its bend, the salamander and the warden go on along the line.
static func shake_off(sim: MineSim) -> void:
	for beast: MineHunter in both(sim):
		if beast.mood != MineHunter.Mood.HOLD:
			continue
		if beast.habit is HuntMole:
			beast.end(sim, "line", MineHunter.Sign.FENDED)
		elif beast.habit is HuntCrab:
			(beast.habit as HuntCrab).on_line = true
	CableHold.release(sim)


static func leave(sim: MineSim) -> void:
	for beast: MineHunter in both(sim):
		beast.leave(sim)


static func slow(sim: MineSim) -> float:
	var times: float = 1.0
	for beast: MineHunter in both(sim):
		if beast.mood == MineHunter.Mood.HOLD:
			times *= beast.habit.slows()
	return times


## Tiles of cable they keep from him.
static func keeps(sim: MineSim) -> float:
	var tiles: float = 0.0
	for beast: MineHunter in both(sim):
		if beast.mood == MineHunter.Mood.HOLD:
			tiles += beast.habit.keeps()
	return tiles


## The heart goes onto the cable: what sat there before holds on no longer than what comes now.
static func hook(sim: MineSim) -> void:
	for beast: MineHunter in both(sim):
		beast.steps = mini(beast.steps, HunterTable.RIDE_HOLD)


## Something holds the cable he hangs on.
static func holds(sim: MineSim) -> bool:
	for beast: MineHunter in both(sim):
		if beast.mood == MineHunter.Mood.HOLD:
			return true
	return false


## What they add to the strain of the heart in a second.
static func strain(sim: MineSim) -> float:
	var more: float = 0.0
	for beast: MineHunter in both(sim):
		if beast.mood == MineHunter.Mood.HOLD:
			more += HunterTable.STRAIN
	return more


## While the warden sews, the rock leaves its other holes alone.
static func sews(sim: MineSim) -> bool:
	for beast: MineHunter in both(sim):
		if beast.mood == MineHunter.Mood.HOLD and beast.kind == HunterTable.Kind.WARDEN:
			return true
	return false
