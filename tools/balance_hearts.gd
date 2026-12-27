extends SceneTree
## Every heart from the last winch on, with a bot that knows its plan and with one that brings up
## each heart like the heavy one of a common mine. Run: tools\balance.cmd hearts [mines] [heart]

const BUDGET: int = 60 * 60 * 10
const KIT: Dictionary = {
	"cable": 5,
	"drill": 5,
	"tank": 5,
	"bag": 4,
	"winch": 4,
	"pitons": 3,
	"dynamite": 3,
	"fork": 2,
	"rig": 3,
	"runner": 2,
	"lamp": 3
}


class Try:
	extends RefCounted
	var nature: int = 0
	var knows: bool = true
	var won: bool = false
	var minutes: float = 0.0
	var hooked: int = 0
	var parted: int = 0

	func run(number: int) -> void:
		var world: MineWorld = MineWorld.generate_career(number * 977 + nature, nature)
		var sim: MineSim = MineSim.new(world.seed_value, KIT, world, CableTable.LINE)
		sim.goal_layer = DemoRules.LAST_LAYER
		sim.blind = true
		sim.gifts = PackedInt32Array([HeartTable.Gift.UNDER])
		sim.begin_at_station(3)
		var bot: MineBot = MineBot.new()
		bot.knows_hearts = knows
		for tick: int in BUDGET:
			if sim.state != MineSim.State.PLAYING:
				break
			bot.decide(sim)
			sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
		won = sim.state == MineSim.State.WON
		minutes = float(sim.ticks) / 3600.0
		hooked = sim.tally.get("hooked", 0)
		parted = sim.tally.get("heart_lost", 0)


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = maxi(args[1].to_int(), 1) if args.size() > 1 else 8
	print("%-10s %-22s %s" % ["heart", "own plan", "common plan"])
	for nature: int in HeartTable.COUNT:
		if args.size() > 2 and args[2].to_int() != nature:
			continue
		var tries: Array[Try] = []
		for number: int in count * 2:
			var one: Try = Try.new()
			one.nature = nature
			one.knows = number < count
			tries.append(one)
		BalancePool.run(func(at: int) -> void: tries[at].run(at % count + 1), tries.size())
		var cells: PackedStringArray = PackedStringArray()
		for part: Array[Try] in [tries.slice(0, count), tries.slice(count)]:
			var won: int = 0
			var first: int = 0
			var parted: int = 0
			var minutes: PackedFloat32Array = PackedFloat32Array()
			for one: Try in part:
				won += 1 if one.won else 0
				first += 1 if one.won and one.parted == 0 else 0
				parted += one.parted
				minutes.append(one.minutes)
			var mean: float = BalancePool.mean(minutes)
			cells.append(
				"%2d of %d, %d at once, %2d lost, %4.1f min" % [won, count, first, parted, mean]
			)
		print("%-10s %s | %s" % [HeartTable.IDS[nature], cells[0], cells[1]])
	quit(0)
