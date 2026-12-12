class_name Career
extends RefCounted
## Plays descent after descent with the bot and one profile until the first win, the way
## a new player's first hour goes. The balance test and tools/balance_report read the
## numbers to catch tuning regressions.

## Empty dives in a row after which the bot gives the mine up and starts a new one.
const GIVE_UP_DIVES: int = 3

var profile: Profile = Profile.new()
var total_ticks: int = 0
var descents: int = 0
var losses: int = 0
var abandoned: int = 0
var dives: int = 0
var won: bool = false
var first_sale_tick: int = -1
var first_layer2_tick: int = -1
## Money earned in each descent, in order.
var income: PackedInt32Array = PackedInt32Array()
var depths: PackedInt32Array = PackedInt32Array()


## Runs until a win or until max_ticks of play. Returns true when the bot won.
func run(career_seed: int, max_ticks: int, caution: float = 1.0) -> bool:
	var seeds: SimRng = SimRng.new(career_seed)
	while not won and total_ticks < max_ticks:
		var sim: MineSim = MineSim.new(seeds.next_int(), profile.levels)
		var bot: MineBot = MineBot.new()
		bot.caution = caution
		play_descent(sim, bot, max_ticks - total_ticks)
	return won


## One descent to its end (or until the tick budget is used up).
func play_descent(sim: MineSim, bot: MineBot, budget: int) -> void:
	var used: int = 0
	while sim.state == MineSim.State.PLAYING and used < budget:
		if sim.empty_dives >= GIVE_UP_DIVES:
			abandoned += 1
			break
		bot.decide(sim)
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
		used += 1
		for event: Vector4i in sim.events:
			_on_event(sim, event)
	total_ticks += used
	descents += 1
	income.append(sim.banked)
	depths.append(sim.max_depth)
	dives += sim.dives
	if sim.state == MineSim.State.WON:
		won = true
	elif sim.state == MineSim.State.LOST:
		losses += 1
	profile.record_descent(sim.max_depth, sim.banked, sim.state == MineSim.State.WON)


func minutes() -> float:
	return float(total_ticks) / float(Loadout.TICKS_PER_SECOND) / 60.0


func _on_event(sim: MineSim, event: Vector4i) -> void:
	match event.x:
		MineSim.Ev.SOLD:
			profile.earn(event.w)
			if first_sale_tick < 0:
				first_sale_tick = total_ticks + sim.ticks
		MineSim.Ev.WIN:
			profile.earn(event.w)
		MineSim.Ev.SURFACE:
			if not MineBot.shop(profile).is_empty():
				sim.set_levels(profile.levels)
		MineSim.Ev.LAYER:
			if event.w == 2 and first_layer2_tick < 0:
				first_layer2_tick = total_ticks + sim.ticks
