class_name JourneyCraft
extends RefCounted
## How MineBot does what the journeys ask for, with the eyes and hands of a player: it sees the beam
## tip a moment late, and it goes home when the air says so. Static functions.

## Ticks he looks behind, and the tilt he lets be.
const LATE: int = 24
const CALM: float = 0.06
## Ore he wants to have with him before he goes to a pair of scales.
const ORE: int = 6
const FAR: int = 45
## Rows over and under the great pendulum in which he does not stop, and ticks it is away for.
const NEAR_BALL: int = 3
const CLEAR: float = 3.4
const RESTED: float = 0.15
## Rows he goes up or down without letting go of his swing.
const SLIDES: int = 6


## True when he is busy with the journey: MineBot.move and so on are set.
static func act(bot: MineBot, sim: MineSim) -> bool:
	var way: Journey = sim.journey
	if way.kind() == NatureTable.PLAIN or sim.cable_cut or not bot.knows_hearts:
		return false
	var swing: JourneySwing = way as JourneySwing
	if swing != null and sim.carries_heart and _waits_for_the_ball(sim, swing):
		return true
	if sim.carries_heart:
		return false
	var carries: bool = sim.haul.item == RoomTable.Item.HALF
	if bot.is_returning() and not carries:
		return false
	if bot.must_go(sim) and not carries:
		return false
	var goal: Vector2i = _goal(sim)
	if goal.x < 0:
		return false
	bot.keep_busy(sim)
	bot.reel = false
	if sim.cell == goal:
		bot.move = way.presses(sim)
		bot.reel = way.second != null and way.second.reels(sim, way)
		return true
	return bot.walk_to(sim, goal)


## What it costs him more to dig this clay, in ticks: only a channel of lava minds.
static func toll(sim: MineSim, cell: Vector2i) -> int:
	var forge: JourneyForge = sim.journey as JourneyForge
	return forge.toll(cell) if forge != null else 0


## What he does with the keys in every tick, also between two cells: he swings, or he keeps the beam
## level. False when he does neither.
static func steers(bot: MineBot, sim: MineSim) -> bool:
	if sim.cable_cut or not bot.knows_hearts:
		return false
	var scales: JourneyScales = sim.journey as JourneyScales
	if scales != null and scales.rides:
		bot.reel = false
		bot.move = _balance(sim, scales)
		return true
	var swing: JourneySwing = sim.journey as JourneySwing
	if swing == null or not swing.swings or bot.is_returning() or bot.must_go(sim):
		return false
	var goal: Vector2i = swing.aim(sim)
	if goal.x < 0 or absi(sim.cell.y - goal.y) > SLIDES:
		return false
	bot.keep_busy(sim)
	bot.reel = false
	bot.move = Vector2i.RIGHT if swing.speed >= 0.0 else Vector2i.LEFT
	if swing.second != null:
		bot.move = swing.presses(sim)
	elif swing.place_at(sim.cell) == JourneyBob.PLACE:
		bot.move = Vector2i(swing.bob.lean(swing.speed, swing.bob_side()), 0)
	var step: int = signi(goal.y - sim.cell.y)
	if step != 0 and sim.move_left == 0 and not sim.world.is_solid(sim.cell.x, sim.cell.y + step):
		bot.move = Vector2i(0, step)
	return true


static func _goal(sim: MineSim) -> Vector2i:
	var none: Vector2i = Vector2i(-1, -1)
	var goal: Vector2i = sim.journey.aim(sim)
	if goal.x < 0 or goal.y - sim.cell.y > FAR:
		return none
	var way: Journey = sim.journey
	if way.second != null and way.next_place(sim) == way.second.number:
		return goal
	var scales: JourneyScales = sim.journey as JourneyScales
	var number: int = scales.place_at(sim.cell) if scales != null else -1
	if scales != null and scales.next_place(sim) == JourneyStones.PLACE:
		return goal
	if scales != null and sim.cargo_count() < ORE and sim.haul.item != RoomTable.Item.HALF:
		var weighs: bool = number >= 0 and (sim.cargo_count() > 0 or scales.halves != Vector2i.ZERO)
		var level: bool = number >= 0 and goal.x == MineWorld.SHAFT_X
		return goal if weighs or level else none
	return goal


## Against what presses the beam down, as he saw it a moment ago.
static func _balance(sim: MineSim, scales: JourneyScales) -> Vector2i:
	var load: float = scales.moment(sim) - JourneyScales.MAN * float(sim.cell.x - Journey.SHAFT)
	var lean: float = scales.tilt * 8.0 if absf(scales.tilt) > CALM else 0.0
	var wanted: int = Journey.SHAFT + roundi((-load - lean) / JourneyScales.MAN)
	if absi(wanted - sim.cell.x) <= 1 and sim.ticks % LATE != 0:
		return Vector2i.ZERO
	return Vector2i(signi(wanted - sim.cell.x), 0)


static func _waits_for_the_ball(sim: MineSim, swing: JourneySwing) -> bool:
	if swing.ball < 0:
		return false
	var ball: Vector2 = swing.ball_at()
	var rows: float = float(sim.cell.y) - ball.y
	if rows < 0.5 or rows > float(NEAR_BALL) or sim.move_left > 0:
		return false
	var coming: bool = (
		(
			cos(TAU * float(swing.ball) / float(JourneySwing.PERIOD))
			* (ball.x - float(sim.cell.x) - 0.5)
		)
		< 0.0
	)
	return coming or absf(ball.x - float(sim.cell.x)) < CLEAR or sim.tension > RESTED
