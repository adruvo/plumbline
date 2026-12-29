class_name BotCraft
extends RefCounted
## What MineBot knows about the tools in its bag: when a piton or a stick of dynamite helps,
## what a relic about them asks for, and when a hall is close enough to go for it. Static
## functions on the bot and a MineSim.

## Bends since the last piton after which a piton makes the way home noticeably faster.
const PIN_BENDS: int = 5
## What a tile costs him that only a stick opens, in ticks.
const STICK_WORK: int = 401
## Cable left at which the Pulley has to let out more.
const PULLEY_FROM: float = 12.0
const AIRPIN_FROM: float = 0.8
const FUSE_BENDS: int = 3
## Ticks of drilling a blast must save: the fuse burns 150 and the way back costs some too.
const BLAST_WORK: int = 260
## Rows above a hall from which it is worth going for, whatever the bag and the heat say.
const DOOR_ROWS: int = 6
## Tiles of cable the bot keeps before it knots a piton from it with the Splicing knife.
const KNOT_FROM: float = 10.0
## The share of the cable that has to be left before the bot knots a piton from it.
const KNOT_SHARE: float = 0.3
## What somebody unmet, or a light behind the rock, is worth going to, how far off he goes for
## what the keeper told him about, and the air he wants to have for it.
const WONDER: float = 420.0
const WONDER_REACH: Vector2i = Vector2i(13, 15)
const WONDER_AIR: float = 0.4
const DOOR_AIR: float = 0.25
## How full the bag is when he sends it up, in percent, the air he wants to have over what the way
## home costs, and what a place beside a skin is worth to him.
const SEND_FULL: int = 90
const SEND_AIR: float = 0.2
const SKIN: float = 500.0
const DOOR_HEAT: float = 0.88


## A brittle cable is pinned before it has too many bends, a long way home gets a fresh
## start, and whoever found a relic about pitons does what it says.
static func wants_a_piton(bot: MineBot, sim: MineSim) -> bool:
	if sim.cable_cut or sim.at_base():
		return false
	if bot.fear > 0.0 and sim.pitons_left > 0 and FoeCraft.calls_for_iron(sim):
		return true
	if bot.is_returning():
		return false
	if sim.pitons_left <= 0 and not _would_knot(sim):
		return false
	if sim.gear.has_relic(RelicTable.PULLEY) and sim.cable_left() < PULLEY_FROM:
		return true
	if sim.gear.has_relic(RelicTable.AIRPIN) and sim.air_fraction() < AIRPIN_FROM:
		if not MineAir.near_piton(sim) and ore_around(sim, RelicTable.AIRPIN_REACH) >= 2:
			return true
	if PatentCraft.wants_a_piton(sim):
		return true
	if not bot.sees_the_winch:
		# He does not count bends, but he hears the cable crack.
		return sim.strand.stress >= MineStrand.CRACK_WARN
	var bends: int = sim.rope.corner_count()
	if sim.gear.has_relic(RelicTable.KNIFE) and sim.pitons_left > 0:
		# Every piton is spare cable with the knife: pin early.
		return bends >= PIN_BENDS - 2 or (sim.gear.brittle > 0 and bends >= sim.gear.brittle)
	return bends >= PIN_BENDS or (sim.gear.brittle > 0 and bends >= sim.gear.brittle)


## With the Splicing knife a piton costs cable: worth it only with a good part of it to spare.
static func _would_knot(sim: MineSim) -> bool:
	var spare: float = maxf(KNOT_FROM, MineCable.limit(sim) * KNOT_SHARE)
	return MineDig.can_knot(sim) and sim.cable_left() > spare


static func ore_around(sim: MineSim, reach: int) -> int:
	var found: int = 0
	for y: int in range(sim.cell.y - reach, sim.cell.y + reach + 1):
		for x: int in range(sim.cell.x - reach, sim.cell.x + reach + 1):
			found += 1 if Tiles.ore_index(sim.world.tile(x, y)) >= 0 else 0
	return found


## Dynamite goes where its relic makes it clever: into hard rock straight below, or to the
## last bend. A plain stick next to the own cable is more trouble than it is worth.
static func wants_a_blast(bot: MineBot, sim: MineSim) -> bool:
	if sim.dynamite_left <= 0 or bot.is_returning() or sim.cable_cut or sim.at_base():
		return false
	if not sim.bombs.is_empty():
		return false
	if sim.gear.has_relic(PatentTable.FUSELINE) and sim.rope.piton_count() > 0:
		return PatentCraft.wants_a_blast(sim)
	if sim.gear.has_relic(RelicTable.FUSE):
		var rock: Vector2i = PerkRules.charges(sim)[0]
		var gap: Vector2i = (rock - sim.cell).abs()
		var far: bool = maxi(gap.x, gap.y) > 2
		return far and sim.rope.corner_count() >= FUSE_BENDS
	if sim.gear.has_relic(RelicTable.CHARGE):
		return sim.rope.length() > 3.0 and _work_below(sim) >= BLAST_WORK
	return false


## Ticks to get through a tile, -1 when he cannot. With sticks for a drill he blasts what it does
## not bite.
static func work(sim: MineSim, kind: int) -> int:
	if Tiles.hp(kind) <= 0:
		return -1
	var hit: int = Tiles.hit_damage(kind, sim.gear.drill_power + JobRules.edge(sim, kind))
	if hit > 0:
		return ceili(float(Tiles.hp(kind)) / float(hit)) * MineSim.HIT_TICKS
	var has_sticks: bool = sim.gear.has_relic(TwistTable.POWDER)
	return STICK_WORK if has_sticks and not MineHazards.BLAST_PROOF.has(kind) else -1


## The next cell of his way is one of those, and he has a stick for it.
static func blasts(bot: MineBot, sim: MineSim) -> bool:
	if bot.move == Vector2i.ZERO or not sim.gear.has_relic(TwistTable.POWDER):
		return false
	var next: Vector2i = sim.cell + bot.move
	var kind: int = sim.world.tile(next.x, next.y)
	if kind == Tiles.EMPTY or work(sim, kind) != STICK_WORK:
		return false
	bot.move = Vector2i.ZERO
	return sim.dynamite_left > 0 and sim.bombs.is_empty()


## Ticks the drill needs for the rock a shaped charge would open under the miner, 0 when
## something below should rather stay closed.
static func _work_below(sim: MineSim) -> int:
	if sim.world.is_solid(sim.cell.x, sim.cell.y - 1):
		return 0
	var ticks: int = 0
	for step: int in range(1, RelicTable.CHARGE_ROWS + 1):
		var kind: int = sim.world.tile(sim.cell.x, sim.cell.y + step)
		if [Tiles.MAGMA, Tiles.GAS, Tiles.RELIC].has(kind) or MineHazards.BLAST_PROOF.has(kind):
			return 0
		if kind == Tiles.EMPTY:
			continue
		var hit: int = Tiles.hit_damage(kind, sim.gear.drill_power)
		var hits: int = 20 if hit <= 0 else ceili(float(Tiles.hp(kind)) / float(hit))
		ticks += hits * MineSim.HIT_TICKS
	return ticks


## True while a stick burns too close: the miner lets the winch take him and the cable out
## of the way, then waits.
static func takes_cover(sim: MineSim) -> bool:
	if sim.bombs.is_empty() or not PerkRules.spares_cable(sim):
		return not sim.bombs.is_empty()
	return sim.gear.has_relic(PatentTable.FUSELINE) and is_in_the_blast(sim)


static func is_in_the_blast(sim: MineSim) -> bool:
	for bomb: Vector3i in sim.bombs:
		for cell: Vector2i in MineHazards.blast_cells(sim, Vector2i(bomb.x, bomb.y)):
			var tears: bool = not sim.cable_cut and not PerkRules.spares_cable(sim)
			if cell == sim.cell or (tears and sim.rope.crosses_cell(cell)):
				return true
	return false


## The way to push when something in the rock beside it is about to strike. A careless miner
## does not see it coming.
static func foe(bot: MineBot, sim: MineSim) -> Vector2i:
	if bot.fear <= 0.0:
		return Vector2i.ZERO
	for beast: MineHunter in HunterPack.both(sim):
		var way: Vector2i = beast.at - sim.cell
		var ready: bool = beast.mood == MineHunter.Mood.HOLD
		ready = ready or (beast.mood == MineHunter.Mood.LUNGE and FoeCraft.sees(sim, beast))
		if ready and absi(way.x) + absi(way.y) == 1:
			return way
	return Vector2i.ZERO


## Pieces of ore it carries before it turns around.
static func room_for_ore(sim: MineSim) -> int:
	# Ore on the cable slows the winch like ore in the bag: it is a bonus, not a bigger bag.
	return sim.gear.bag_size


## The next hall is a few rows below and the drill bites its floor: a new winch, a whole
## cable and somebody who buys the bag. Nobody turns around there.
static func is_at_the_door(sim: MineSim) -> bool:
	if sim.anchor == MineWorld.HEART_STATION or sim.cable_cut or sim.carries_heart:
		return false
	var hall: int = MineWorld.range_below(sim.anchor).y
	var rows: int = hall - sim.cell.y
	if rows <= 0 or rows > DOOR_ROWS or sim.cable_left() < float(rows) + 3.0:
		return false
	var door: int = sim.world.tile(sim.cell.x, hall - 1)
	if Tiles.hp(door) > 0 and work(sim, door) <= 0:
		return false
	return (
		sim.air_fraction() > DOOR_AIR
		and maxf(sim.heat, sim.fray) < DOOR_HEAT
		and sim.strand.stress < DOOR_HEAT
		and not sim.in_gas()
	)


## What a thing in a room is worth going to.
static func worth_of(bot: MineBot, sim: MineSim, item: int) -> float:
	match item:
		RoomTable.Item.HEART:
			return 0.0 if sim.cable_cut or not HeartCraft.is_ready(bot, sim) else 9000.0
		RoomTable.Item.STRONGBOX:
			return 2000.0
		RoomTable.Item.IRONS:
			return RigCraft.irons_worth(sim)
		RoomTable.Item.CHEST, RoomTable.Item.MAN, RoomTable.Item.BELL:
			# Heavy: only with air for a slow way home, and never without a cable.
			return 0.0 if sim.cable_cut or sim.air_fraction() < 0.5 else 200.0
		RoomTable.Item.CRUCIBLE:
			return 0.5 * float(sim.cargo_value())
	var tale: int = TaleTable.of_item(item)
	return WONDER if tale >= 0 and not sim.tales.known.has(tale) else 120.0


## The place the keeper spoke of, when it is near by now and he has not been there: (-1, -1)
## for none.
static func wonder(sim: MineSim) -> Vector2i:
	var job: Vector2i = JobCraft.aim(sim)
	if job.x >= 0:
		return job
	var tales: MineTales = sim.tales
	if tales.met or tales.now < 0 or TaleTable.room_of(tales.now) < 0 or tales.spot.x < 0:
		return Vector2i(-1, -1)
	var gap: Vector2i = tales.spot - sim.cell
	var near: bool = absi(gap.x) <= WONDER_REACH.x and gap.y >= -3 and gap.y <= WONDER_REACH.y
	return tales.spot if near and sim.air_fraction() > WONDER_AIR else Vector2i(-1, -1)


## Rooms with a light in them that nobody has looked into: the cells of their middles.
static func lights(sim: MineSim) -> Dictionary[int, float]:
	var found: Dictionary[int, float] = {}
	if sim.rigging.old != null and not sim.cable_cut:
		var top: Vector2i = sim.rigging.old.way[0]
		found[MineWorld.index(top.x, top.y)] = RigCraft.IRONS_WORTH
	for room: Vector4i in sim.rooms:
		if room.x < RoomTable.SMITHY or room.w != 0:
			continue
		var tale: int = TaleTable.of_room(room.x)
		if tale < 0 or sim.tales.known.has(tale) or RoomTable.items(room.x).x >= 0:
			continue
		var size: Vector2i = RoomTable.size(room.x)
		for y: int in size.y:
			for x: int in size.x:
				if RoomTable.mark(room.x, x, y) == ".":
					found[MineWorld.index(room.y + x, room.z + y)] = WONDER
	JobCraft.lights(sim, found)
	return found


## A full bag goes up by itself while there is air for more, on a cable that will hold.
static func wants_to_send(bot: MineBot, sim: MineSim) -> bool:
	if sim.gear.runner <= 0 or bot.is_returning() or not MineRunner.refusal(sim).is_empty():
		return false
	if sim.cargo_count() < sim.gear.bag_size * SEND_FULL / 100:
		return false
	return not bot.must_go(sim, SEND_AIR)


## He strikes for a skin beside the cable, to shake off what hunts him, and before a beat of
## the heart when it hangs on the cable.
static func wants_to_strike(bot: MineBot, sim: MineSim) -> bool:
	if sim.gear.fork <= 0.0 or not MineFork.refusal(sim).is_empty():
		return false
	if sim.carries_heart:
		return sim.tension > 0.45
	if bot.fear > 0.0 and FoeCraft.calls_for_a_tone(sim):
		return true
	return not bot.is_returning() and opens_a_skin(sim, sim.cell)


## True for a place from which a strike tears a skin open.
static func opens_a_skin(sim: MineSim, cell: Vector2i) -> bool:
	if sim.gear.fork <= 0.0 or not sim.world.has_skin or sim.fork.rest > 0:
		return false
	# From where the cable begins: under a deep winch that is a few rows below its drum.
	var off: Vector2 = Vector2(cell) - Vector2(sim.rope.points[0]) / float(CableRope.UNIT)
	if off.length() < MineFork.LEAST + 1.0:
		# So near the winch the hammer does not sound.
		return false
	for dy: int in range(-MineFork.REACH, MineFork.REACH + 1):
		for dx: int in range(-MineFork.REACH, MineFork.REACH + 1):
			if sim.world.tile(cell.x + dx, cell.y + dy) == Tiles.SKIN:
				return true
	return false


## Ticks the way back along the cable takes him. sees: he counts what holds the winch up too.
static func way_back(sim: MineSim, sees: bool) -> float:
	var per_tile: int = sim.gear.reel_ticks(0)
	if sees:
		per_tile = MineCable.reel_ticks(sim)
	var ticks: float = sim.rope.length() * float(per_tile) + sim.rigging.ticks_home(sim)
	if sees:
		# Roots that stood long grip hard, the winch has to tear every one of them loose.
		ticks += float(sim.strand.tear_ahead())
	if sees and not sim.valves.is_empty() and sim.cell.y >= MineWorld.LAYER5_ROW:
		# Every valve above can hold the winch once.
		ticks += float(MineLiving.VALVE_SHUT) * 2.0
	return ticks


## What a pile of ore on the ground is worth to him.
static func worth_of_pile(pile: PackedInt32Array) -> float:
	var total: float = 0.0
	for ore: int in Tiles.ORE_COUNT:
		total += float(pile[ore] * Tiles.ORE_VALUE[ore])
	return total


static func is_magnetic(sim: MineSim, x: int, y: int) -> bool:
	return sim.world.beside(x, y, Tiles.MAGNET) or sim.world.beside(x, y, Tiles.SPARK)


## Down under the winch, or in the next column when the wall of a room lies right under it.
static func leaves(sim: MineSim) -> Vector2i:
	for aside: int in [0, 1, -1, 2, -2]:
		var x: int = MineWorld.SHAFT_X + aside
		var below: int = sim.world.tile(x, sim.cell.y + 1)
		if below == Tiles.EMPTY or Tiles.hit_damage(below, sim.gear.drill_power) > 0:
			return Vector2i.DOWN if x == sim.cell.x else Vector2i(signi(x - sim.cell.x), 0)
	return Vector2i.DOWN


## The cell furthest down that is not too far off the middle, -1 when there is none.
static func deepest(sim: MineSim, cost: PackedInt32Array, low: Vector2i, high: Vector2i) -> int:
	var deepest: int = -1
	var deepest_score: float = -1000000.0
	for y: int in range(maxi(low.y, sim.cell.y + 1), high.y + 1):
		for x: int in range(low.x, high.x + 1):
			var at: int = y * MineWorld.WIDTH + x
			if cost[at] >= MineBot.UNREACHED or cost[at] == 0:
				continue
			var down: float = (
				float(y - sim.cell.y) * 30.0
				- float(cost[at]) * 0.25
				- float(absi(x - MineWorld.SHAFT_X)) * 6.0
			)
			if down > deepest_score:
				deepest_score = down
				deepest = at
	return deepest
