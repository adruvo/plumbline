class_name RigCraft
extends RefCounted
## What MineBot knows about the rigging. Static functions on the bot and a MineSim.

## NONE does without it. WELL goes for the lodes, ties his cable where he will come back or needs
## the hoist, and pulls it in when it binds too much or lies in the heat. BADLY ties it for no
## reason, in hot rock and beside glands too, and never pulls it in.
enum Use { NONE, WELL, BADLY }

## Live cable worth a line, the share of the drum he wants to keep free, and the bends that make a
## weight worth its ore.
const WORTH_TYING: float = 9.0
const KEEP_FREE: float = 0.34
const WEIGHT_BENDS: int = 2
const WEIGHT_LENGTH: float = 14.0
## Air he wants to have over the way home when he hangs his bag on the hoist.
const HOIST_AIR: float = 0.3
## How far around him he looks for a reason to come back, and how much of his bag it has to be.
const AGAIN_REACH: int = 5
const AGAIN_SHARE: float = 0.7
## Rows between two lines of somebody who uses it badly.
const BAD_ROWS: int = 9
## How far off he sees the old line, and what the irons are worth to him.
const OLD_REACH: Vector2i = Vector2i(14, 18)
const IRONS_WORTH: float = 460.0
## The same for a lump: he has seen it from the shaft, so he sets out for it. What it is worth to
## him, the air and the cable he wants to have for it.
const LUMP_SHARE: float = 0.8
const LUMP_AIR: float = 0.45
const LUMP_SPARE: float = 3.0


## He stands at a winch: everything that binds too much of the drum is pulled in.
static func pulls_in(bot: MineBot, sim: MineSim) -> bool:
	if bot.rigs != Use.WELL or sim.rigging.is_empty() or RigJobs.is_on_its_way(sim):
		return false
	if bot.gave_up:
		# His lines led him nowhere the last time.
		return true
	for line: FixedLine in sim.rigging.net():
		if line.load > RigTable.HEAT_FREE or line.eaten > 0:
			return true
	for each: RigLodes.Lump in sim.rigging.lodes.lumps:
		if sim.rigging.is_rail(each.cell):
			return false
	return sim.cable_left() < MineCable.limit(sim) * KEEP_FREE or sim.empty_dives > 0


## Whether he presses the piton button for the net where he is.
static func presses(bot: MineBot, sim: MineSim, turns: bool) -> bool:
	if bot.rigs == Use.NONE or not bot.uses_tools or sim.carries_heart:
		return false
	if sim.gear.rig <= 0 or sim.cable_cut:
		return false
	var does: RigHands.Press = RigHands.press_does(sim)
	if does == RigHands.Press.TIE:
		var refused: int = MineRigging.Sign.REFUSED
		if sim.events.has(Vector4i(MineSim.Ev.RIG, sim.cell.x, sim.cell.y, refused)):
			bot.no_ring = sim.cell
		return bot.no_ring != sim.cell
	if does == RigHands.Press.WEIGHT:
		return _wants_a_weight(bot, sim)
	if does != RigHands.Press.PITON or sim.pitons_left <= 0:
		return false
	if sim.rigging.lodes.lump_at(sim.cell) != null or RigJobs.wants_a_line(sim):
		return true
	if sim.rope.points[-1] == sim.rope.end or sim.rope.length() < RigTable.LEAST:
		return false
	if bot.rigs == Use.BADLY:
		return sim.cell.y % BAD_ROWS == 0
	return (turns and _comes_back(sim) or _wants_the_hoist(bot, sim)) and _ties_well(sim)


## With a full bag and air for more he ties his cable where he is, to hang the bag on the hoist.
static func _wants_the_hoist(bot: MineBot, sim: MineSim) -> bool:
	if sim.gear.rig < RigTable.HOIST or sim.cable == CableTable.GLASS:
		return false
	if sim.rigging.loads.all.any(func(bag: RigLoads.Load) -> bool: return bag.hoisted):
		return false
	if sim.cargo_count() < sim.gear.bag_size * BotCraft.SEND_FULL / 100:
		return false
	return not bot.must_go(sim, HOIST_AIR)


## There is enough left where he turns round to come back for it: else the line only binds his
## cable.
static func _comes_back(sim: MineSim) -> bool:
	var worth: float = 0.0
	for y: int in range(sim.cell.y - AGAIN_REACH, sim.cell.y + AGAIN_REACH + 1):
		for x: int in range(sim.cell.x - AGAIN_REACH, sim.cell.x + AGAIN_REACH + 1):
			var ore: int = Tiles.ore_index(sim.world.tile(x, y))
			worth += float(Tiles.ORE_VALUE[ore]) if ore >= 0 else 0.0
	return worth >= float(sim.cargo_value()) * AGAIN_SHARE


static func _ties_well(sim: MineSim) -> bool:
	if sim.rope.length() < WORTH_TYING or sim.haul.item > 0:
		return false
	if sim.cable_left() < MineCable.limit(sim) * KEEP_FREE:
		return false
	var hot: int = 0
	for cell: Vector2i in sim.rope.cells():
		hot += 1 if cell.y >= MineWorld.LAYER2_ROW and MineCable.is_hot(sim, cell) else 0
		if sim.world.beside(cell.x, cell.y, Tiles.GLAND):
			return false
		if sim.has_nests and sim.world.beside(cell.x, cell.y, Tiles.NEST):
			return false
	var above: FixedLine = sim.rigging.line_at(MineRigging.ring(sim))
	var warm: float = above.load if above != null else 0.0
	return float(hot) + maxf(warm, 0.0) <= RigTable.HEAT_FREE


static func _wants_a_weight(bot: MineBot, sim: MineSim) -> bool:
	if bot.rigs == Use.BADLY:
		return true
	var line: FixedLine = sim.rigging.line_at(sim.cell)
	return line.bends.size() >= WEIGHT_BENDS or line.length >= WEIGHT_LENGTH


## On the line, with a full bag and air to spare: up with it, and on.
static func hoists(bot: MineBot, sim: MineSim) -> bool:
	if bot.rigs == Use.NONE or not RigLoads.refusal(sim).is_empty():
		return false
	var full: bool = sim.cargo_count() >= sim.gear.bag_size * BotCraft.SEND_FULL / 100
	if not full and not RigJobs.has_a_bag(sim):
		return false
	return not bot.must_go(sim, HOIST_AIR)


## The irons at the end of the old line: he goes in from the top, where the line begins.
static func irons_worth(sim: MineSim) -> float:
	if sim.gear.rig > 0 or sim.cable_cut or sim.rigging.old != null:
		return 0.0
	return IRONS_WORTH


## Where he goes for the rigging: the lump, or the old line that brings the irons.
static func goal(bot: MineBot, sim: MineSim) -> Vector2i:
	var found: Vector2i = lump(bot, sim)
	return found if found.x >= 0 else old_line(bot, sim)


## The lump he can bring up now, (-1, -1) for none.
static func lump(bot: MineBot, sim: MineSim) -> Vector2i:
	for each: RigLodes.Lump in sim.rigging.lodes.lumps:
		if _wants_the_lump(bot, sim, each):
			return each.cell
	return Vector2i(-1, -1)


## A piton button pressed at a hitch would undo the line: who knows them leaves it alone there.
static func may_hammer(bot: MineBot, sim: MineSim) -> bool:
	return bot.rigs != Use.WELL or RigHands.press_does(sim) == RigHands.Press.PITON


## The lumps he can tie a line to are worth their ore to him, a little less for the work.
static func add_lumps(bot: MineBot, sim: MineSim, lights: Dictionary[int, float]) -> void:
	for lump: RigLodes.Lump in sim.rigging.lodes.lumps:
		if _wants_the_lump(bot, sim, lump):
			var worth: float = float(MineItems.value_of(sim, lump.ores)) * LUMP_SHARE
			lights[MineWorld.index(lump.cell.x, lump.cell.y)] = worth


static func _wants_the_lump(bot: MineBot, sim: MineSim, lump: RigLodes.Lump) -> bool:
	if bot.rigs != Use.WELL or not bot.uses_tools or sim.cable_cut or sim.carries_heart:
		return false
	if lump.prize == HeartTable.HALF and not bot.knows_hearts:
		return false
	var rows: Vector2i = MineWorld.range_below(sim.anchor)
	if sim.air_fraction() < LUMP_AIR or lump.cell.y < rows.x or lump.cell.y >= rows.y:
		# One over his winch belongs to the winch above.
		return false
	if sim.rigging.is_rail(lump.cell):
		return true
	if sim.gear.rig <= 0 or sim.pitons_left <= 0:
		return false
	var home: Vector2i = (lump.cell - sim.anchor).abs()
	if float(home.x + home.y) < RigTable.LEAST:
		# Too near the winch for a line: he would hammer there for ever.
		return false
	var gap: Vector2i = (lump.cell - sim.cell).abs()
	return sim.cable_left() > float(gap.x + gap.y) + LUMP_SPARE


## The old line is near, and he has not got the irons: (-1, -1) for no.
static func old_line(bot: MineBot, sim: MineSim) -> Vector2i:
	var nowhere: Vector2i = Vector2i(-1, -1)
	if bot.rigs == Use.NONE or sim.gear.rig > 0 or sim.air_fraction() < BotCraft.WONDER_AIR:
		return nowhere
	var line: FixedLine = sim.rigging.old
	if line == null or line.root != sim.anchor:
		return nowhere
	var gap: Vector2i = line.hitch() - sim.cell
	var near: bool = absi(gap.x) <= OLD_REACH.x and gap.y >= -4 and gap.y <= OLD_REACH.y
	return line.way[0] if near else nowhere
