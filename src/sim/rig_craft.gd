class_name RigCraft
extends RefCounted
## What MineBot knows about the rigging. Static functions on the bot and a MineSim.

## NONE does without it. WELL ties his cable where he turns round and pulls it in when it binds too
## much. BADLY ties it anywhere, in hot rock and beside glands too, and never pulls it in.
enum Use { NONE, WELL, BADLY }

## Live cable worth a line, the share of the drum he wants to keep free, and the bends that make a
## weight worth its ore.
const WORTH_TYING: float = 9.0
const KEEP_FREE: float = 0.34
const WEIGHT_BENDS: int = 2
const WEIGHT_LENGTH: float = 14.0
## Air he wants to have over the way home when he hangs his bag on the hoist, and rows between two
## lines of somebody who uses it badly.
const HOIST_AIR: float = 0.3
const BAD_ROWS: int = 9
## How far off he sees the old line, and what the irons are worth to him.
const OLD_REACH: Vector2i = Vector2i(14, 18)
const IRONS_WORTH: float = 460.0


## He stands at a winch: everything that binds too much of the drum is pulled in.
static func pulls_in(bot: MineBot, sim: MineSim) -> bool:
	if bot.rigs != Use.WELL or sim.rigging.is_empty():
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
		return true
	if does == RigHands.Press.WEIGHT:
		return _wants_a_weight(bot, sim)
	if does != RigHands.Press.PITON or sim.pitons_left <= 0:
		return false
	if sim.rope.points[-1] == sim.rope.end or sim.rope.length() < RigTable.LEAST:
		return false
	if bot.rigs == Use.BADLY:
		return sim.cell.y % BAD_ROWS == 0
	return turns and _ties_well(sim)


static func _ties_well(sim: MineSim) -> bool:
	if sim.rope.length() < WORTH_TYING or sim.first.haul > 0:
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
	return hot <= int(RigTable.HEAT_FREE)


static func _wants_a_weight(bot: MineBot, sim: MineSim) -> bool:
	if bot.rigs == Use.BADLY:
		return true
	var line: FixedLine = sim.rigging.line_at(sim.cell)
	return line.bends.size() >= WEIGHT_BENDS or line.length >= WEIGHT_LENGTH


## On the line, with a full bag and air to spare: up with it, and on.
static func hoists(bot: MineBot, sim: MineSim) -> bool:
	if bot.rigs == Use.NONE or not RigLoads.refusal(sim).is_empty():
		return false
	if sim.cargo_count() < sim.gear.bag_size * BotCraft.SEND_FULL / 100:
		return false
	return not bot.must_go(sim, HOIST_AIR)


## The irons at the end of the old line: he goes in from the top, where the line begins.
static func irons_worth(sim: MineSim) -> float:
	if sim.gear.rig > 0 or sim.cable_cut or sim.rigging.old != null:
		return 0.0
	return IRONS_WORTH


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
