class_name HeartCraft
extends RefCounted
## How MineBot brings up each heart when it knows what the plate said (MineBot.knows_hearts).
## Without that it plays the Heavy heart everywhere. Static functions.

## Share of the bag it has filled before it hooks the Floating heart.
const BALLAST: float = 0.72
const NEAR: int = 50
const NAIL_AT: float = 0.55
const LAVA_NEAR: float = 7.0
## Rows of the lava under him from which on he leads it off.
const LED_FROM: float = 8.0
const HURRY: float = 0.85
## Share of the pulls the careful one is late for, see MineBot.slips.
const SURE: float = 0.12
## Ticks until he has seen that it is going to tug.
const SEES: int = 24


## Heavy heart: pull until the limit or to the mark on the dial, rest until most of it is gone.
static func rests(bot: MineBot, sim: MineSim) -> bool:
	# Who slips more often also looks at the mark later.
	var most: float = minf(bot.strain_limit, MineHeart.edge(sim) + maxf(bot.slips - SURE, 0.0))
	if sim.tension > most:
		bot.resting = true
	elif sim.tension < most * 0.35:
		bot.resting = false
	return bot.resting


## Nobody sees every pull come. at: the tick this one began, so that he is late for all of it.
static func _slips(bot: MineBot, at: int) -> bool:
	return SimRng.new(at).chance(bot.slips)


## The next move with the heart on the cable. False: as with any other bag.
static func act(bot: MineBot, sim: MineSim) -> bool:
	if not sim.carries_heart or not bot.knows_hearts:
		return false
	var rule: HeartRule = sim.heart
	if rule is HeartSwinging:
		var long: bool = HeartSwinging.hangs_free(sim) > HeartTable.CALM_LENGTH
		bot.piton = long and rests(bot, sim) and sim.pitons_left > 0 and sim.move_left == 0
		var way: JourneySwing = sim.journey as JourneySwing
		var dares: bool = way == null or _slips(bot, sim.cell.y) or not way.ball_is_near(sim)
		bot.reel = not rests(bot, sim) and dares
	elif rule is HeartClinging:
		bot.reel = not rests(bot, sim)
		if not bot.reel and HeartClinging.walls(sim) > 0:
			bot.move = _wall(sim)
			# Rock no drill bites holds it: a rest helps nothing here.
			bot.reel = bot.move == Vector2i.ZERO
	elif rule is HeartLeaning:
		var iron: HeartLeaning = rule as HeartLeaning
		bot.reel = not rests(bot, sim)
		var sees: bool = not _slips(bot, sim.ticks - iron.clock)
		if sees and iron.is_drawn() and iron.clock > iron.every() - HeartLeaning.WARNS + SEES:
			bot.reel = false
			bot.move = Vector2i(-iron.side, 0)
	elif rule is HeartTowing:
		var tug: HeartTowing = rule as HeartTowing
		var sees: bool = not _slips(bot, sim.ticks + tug.left())
		var late: bool = sees and tug.is_tugging() and tug.left() < HeartTowing.WARNS - SEES
		bot.reel = false
		bot.move = Vector2i.DOWN if late or rests(bot, sim) else Vector2i.ZERO
	elif rule is HeartFloating:
		bot.piton = sim.tension > NAIL_AT and sim.pitons_left > 0 and sim.move_left == 0
		bot.reel = true
	elif rule is HeartListening:
		bot.reel = HeartListening.next_beat(sim) > MineCable.reel_ticks(sim) + 2
	elif rule is HeartKiln:
		_brings_up_the_hot_one(bot, sim, rule as HeartKiln)
	elif rule is HeartHearing:
		_answers(bot, sim, rule as HeartHearing)
	elif rule is HeartWaking:
		bot.reel = not rests(bot, sim)
		bot.reel = bot.reel or (rule.lava_row() - float(sim.cell.y) < 3.0 and sim.tension < HURRY)
		var near: bool = rule.lava_row() - float(sim.cell.y) < LAVA_NEAR
		bot.dynamite = near and sim.dynamite_left > 0 and sim.bombs.is_empty()
	else:
		return false
	return true


## He rests while it flares and breaks the plates when the lava is near enough to be led off.
static func _brings_up_the_hot_one(bot: MineBot, sim: MineSim, heart: HeartKiln) -> void:
	var sees: bool = not _slips(bot, sim.ticks - heart.clock)
	var flares: bool = heart.burns() or heart.clock >= HeartKiln.EVERY - HeartKiln.BURNS - 18
	bot.reel = not rests(bot, sim) and not (sees and flares)
	if heart.holds > 0:
		# It takes him a moment to see on which side the next one is.
		var finds: bool = heart.broken > 0 or sim.ticks % SEES == 0
		var errs: bool = _slips(bot, sim.ticks / SEES)
		bot.reel = false
		bot.move = Vector2i(-heart.side if errs else heart.side, 0) if finds else Vector2i.ZERO
		return
	var near: bool = heart.lava_row() - float(sim.cell.y) < LED_FROM
	if near and heart.is_at_plate(sim) and not _slips(bot, heart.plate):
		bot.reel = false
		bot.move = Vector2i(heart.side, 0)


## He stands still before it beats, and gives its row back.
static func _answers(bot: MineBot, sim: MineSim, heart: HeartHearing) -> void:
	if heart.asks:
		bot.reel = false
		var side: int = heart.row.answer()
		var errs: bool = _slips(bot, sim.rng.get_seed() + heart.past * 97 + heart.tries * 13)
		if side >= 0 and errs and heart.row.knocked.size() == heart.past:
			side = 1 - side
		bot.move = Vector2i.ZERO if side < 0 else Vector2i(-1 if side == 0 else 1, 0)
		return
	var sees: bool = not _slips(bot, sim.ticks + heart.left)
	var still: bool = heart.hears > 0 or heart.left <= MineCable.reel_ticks(sim) + 2
	bot.reel = not rests(bot, sim) and not (sees and still)


## Rock beside him that he can dig away.
static func _wall(sim: MineSim) -> Vector2i:
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		if Tiles.hp(sim.world.tile(sim.cell.x + side.x, sim.cell.y)) > 0:
			return side
	return Vector2i.ZERO


## He is ready for this heart: it is worth going to.
static func is_ready(bot: MineBot, sim: MineSim) -> bool:
	if bot.knows_hearts and MineHeart.kind(sim) == NatureTable.DROWNED:
		return HeartFloating.ballast(sim) >= BALLAST or sim.empty_dives > 0
	if bot.knows_hearts and MineHeart.kind(sim) == NatureTable.HOLLOW:
		return sim.pitons_left > 0 or sim.gear.pitons == 0
	return true


## He turns for nothing else: a door is near, or he has what this heart needs.
static func heads_down(bot: MineBot, sim: MineSim) -> bool:
	if BotCraft.is_at_the_door(sim):
		return true
	if not bot.knows_hearts or MineHeart.kind(sim) != NatureTable.DROWNED or sim.carries_heart:
		return false
	return sim.anchor == MineWorld.HEART_STATION and is_ready(bot, sim)


## The cell of the heart when that is what he goes down for and a way to it is known, else -1.
static func goal(bot: MineBot, sim: MineSim, cost: PackedInt32Array) -> int:
	var at: int = MineWorld.index(sim.heart_home.x, sim.heart_home.y)
	if BotCraft.is_at_the_door(sim) or not heads_down(bot, sim) or not sim.items.has(at):
		return -1
	return at if cost[at] > 0 and cost[at] < MineBot.UNREACHED else -1


## A full bag is what this heart needs: he does not turn round for it.
static func keeps_the_bag(bot: MineBot, sim: MineSim) -> bool:
	if not bot.knows_hearts or MineHeart.kind(sim) != NatureTable.DROWNED or sim.cable_cut:
		return false
	return sim.anchor == MineWorld.HEART_STATION and sim.heart_home.y - sim.cell.y < NEAR


## Whoever walks over a heart has it on his hook: not before he is ready.
static func shuns(bot: MineBot, sim: MineSim, x: int, y: int) -> bool:
	if y != sim.heart_home.y or x != sim.heart_home.x:
		return false
	return sim.items.has(MineWorld.index(x, y)) and not is_ready(bot, sim)
