extends SceneTree
## What the next careers are like, and what every relic is worth. Both play with the bot.
## Run: tools\balance.cmd again [careers]    careers 1 to 5 of one profile, shift by shift
##      tools\balance.cmd relics [mines] [cable] [relic]   the same mines with a lent relic

const BUDGET: int = 60 * 60 * 90
const KIT: Dictionary = {
	"cable": 5,
	"drill": 4,
	"tank": 4,
	"bag": 2,
	"winch": 3,
	"grease": 2,
	"lamp": 3,
	"jacket": 1,
	"pitons": 1,
	"dynamite": 1
}


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = args[1].to_int() if args.size() > 1 else 4
	if not args.is_empty() and args[0] == "relics":
		var only: int = args[3].to_int() if args.size() > 3 else -1
		_relics(maxi(count, 1), args[2].to_int() if args.size() > 2 else CableTable.LINE, only)
	else:
		_again(maxi(count, 1))
	quit(0)


## One profile plays five mines to the heart, every time on the next shift and cable.
func _again(profiles: int) -> void:
	print("profile career cable shift | won min blackouts | nature relics orders bends layers")
	var offered: PackedInt32Array = PackedInt32Array()
	var taken: PackedInt32Array = PackedInt32Array()
	offered.resize(RelicTable.COUNT)
	taken.resize(RelicTable.COUNT)
	for number: int in profiles:
		var career: ReplayCareer = ReplayCareer.new()
		career.lifts = true
		for round_number: int in 5:
			career.start_over()
			career.cable = (number + round_number) % CableTable.COUNT
			career.shift = round_number
			career.run((number + 1) * 100 + round_number, BUDGET)
			var last: int = career.natures[career.natures.size() - 1]
			print(
				(
					"%2d %d %-6s s%d | %-3s %5.1f %2d | %-8s %2d %d %4.1f %s"
					% [
						number + 1,
						round_number + 1,
						CableTable.IDS[career.cable],
						career.shift,
						"yes" if career.won else "no",
						career.minutes(),
						career.losses,
						NatureTable.IDS[last],
						career.taken.size(),
						career.orders,
						career.bends_per_step(),
						str(career.layers_played())
					]
				)
			)
			for relic: int in career.offered:
				offered[relic] += 1
			for relic: int in career.taken:
				taken[relic] += 1
	for relic: int in RelicTable.COUNT:
		print("%-10s taken %2d of %2d" % [RelicTable.IDS[relic], taken[relic], offered[relic]])


## The same mines from the Ember Hall to the Living Hall, once for every relic (or only one).
func _relics(mines: int, cable: int, only: int) -> void:
	var plain: Vector3 = _with(-1, mines, cable)
	print("cable %s, %d mines: share of wins, minutes, money" % [CableTable.IDS[cable], mines])
	print("%-10s %.2f %5.1f %6d" % ["none", plain.x, plain.y, int(plain.z)])
	for relic: int in RelicTable.COUNT:
		if only >= 0 and relic != only:
			continue
		var got: Vector3 = _with(relic, mines, cable)
		print(
			(
				"%-10s %.2f %5.1f %6d   time %+4.0f%% money %+4.0f%%"
				% [
					RelicTable.IDS[relic],
					got.x,
					got.y,
					int(got.z),
					(got.y / plain.y - 1.0) * 100.0,
					(got.z / plain.z - 1.0) * 100.0
				]
			)
		)


func _with(relic: int, mines: int, cable: int) -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for number: int in mines:
		var nature: int = number % NatureTable.COUNT
		var world: MineWorld = MineWorld.generate_charted(900 + number, nature)
		for at: int in world.tiles.size():
			# No chest: only the lent relic counts.
			if world.tiles[at] == Tiles.RELIC:
				world.tiles[at] = Tiles.BASALT
		var sim: MineSim = MineSim.new(900 + number, KIT, world, cable)
		sim.goal_layer = 5
		sim.blind = true
		if relic >= 0:
			MineItems.grant_relic(sim, relic)
		sim.begin_at_station(1)
		var career: Career = Career.new()
		career.profile.levels = KIT.duplicate()
		career.play_descent(sim, MineBot.new(), 60 * 60 * 15)
		sum += Vector3(1.0 if career.won else 0.0, career.minutes(), float(sim.banked))
	return sum / float(mines)


## A career that starts over with everything the profile owns, and counts the bends.
class ReplayCareer:
	extends Career

	var _steps: int = 0
	var _bends: int = 0

	func start_over() -> void:
		won = false
		total_ticks = 0
		losses = 0
		orders = 0
		_steps = 0
		_bends = 0
		natures.clear()
		offered.clear()
		taken.clear()
		layer_ticks.fill(0)

	func bends_per_step() -> float:
		return float(_bends) / float(maxi(_steps, 1))

	func layers_played() -> Array[int]:
		var played: Array[int] = []
		for layer: int in LAYERS:
			if layer_ticks[layer] > 20 * 60:
				played.append(layer + 1)
		return played

	func _on_event(sim: MineSim, event: Vector4i) -> void:
		super(sim, event)
		if event.x == MineSim.Ev.STEP:
			_steps += 1
			_bends += sim.rope.total_corners()
