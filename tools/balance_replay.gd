extends SceneTree
## What the next careers are like, and what every relic is worth. Both play with the bot.
## Run: tools\balance.cmd again [careers]    careers 1 to 5 of one profile, shift by shift
##      tools\balance.cmd relics [mines] [cable, -1 mixed] ["9,22"]
## The second lends the same mines one relic after the other.

const BUDGET: int = 60 * 60 * 90
const ROUNDS: int = 6
## What somebody owns who comes to the Ember Hall for the first time.
const KIT: Dictionary = {
	"cable": 4, "drill": 3, "tank": 2, "bag": 2, "winch": 2, "lamp": 2, "pitons": 1, "dynamite": 1
}


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = args[1].to_int() if args.size() > 1 else 4
	if not args.is_empty() and args[0] == "relics":
		var wanted: PackedInt32Array = PackedInt32Array()
		if args.size() > 3:
			for relic: String in args[3].split(","):
				wanted.append(relic.to_int())
		_relics(maxi(count, 1), args[2].to_int() if args.size() > 2 else -1, wanted)
	else:
		_again(maxi(count, 1))
	quit(0)


## Every profile plays one mine after the other to the heart, each on the next cable and the
## next shift. Cables are bought, as a player has to.
func _again(profiles: int) -> void:
	var rows: Array[Array] = []
	for number: int in profiles:
		rows.append([])
	BalancePool.run(func(number: int) -> void: rows[number] = _play_profile(number), profiles)
	var offered: PackedInt32Array = PackedInt32Array()
	var taken: PackedInt32Array = PackedInt32Array()
	offered.resize(RelicTable.COUNT)
	taken.resize(RelicTable.COUNT)
	print("career  won  min  black | relics orders bends | start  purse at L2 L3 L4 L5 end | spent")
	for round_number: int in ROUNDS:
		var careers: Array[Career] = []
		var sums: PackedFloat32Array = PackedFloat32Array()
		sums.resize(8)
		for number: int in profiles:
			var career: ReplayCareer = rows[number][round_number]
			careers.append(career)
			sums[0] += 1.0 if career.won else 0.0
			sums[1] += career.minutes()
			sums[2] += float(career.losses)
			sums[3] += float(career.taken.size())
			sums[4] += float(career.orders)
			sums[5] += career.bends_per_step()
			sums[6] += float(career.money_before)
			sums[7] += float(career.spent())
			for relic: int in career.chosen:
				offered[relic] += 1
				taken[relic] += 1
			for relic: int in career.left:
				offered[relic] += 1
		for at: int in sums.size():
			sums[at] /= float(profiles)
		print(
			(
				"%d       %.2f %5.1f %4.1f | %4.1f %4.1f %4.1f | %6d %s | %6d"
				% [
					round_number + 1,
					sums[0],
					sums[1],
					sums[2],
					sums[3],
					sums[4],
					sums[5],
					int(sums[6]),
					BalancePool.purse(careers),
					int(sums[7])
				]
			)
		)
	for relic: int in RelicTable.COUNT:
		print(
			(
				"%-10s picked %2d of %2d"
				% [RelicTable.record(relic)["id"], taken[relic], offered[relic]]
			)
		)


func _play_profile(number: int) -> Array[ReplayCareer]:
	var played: Array[ReplayCareer] = []
	var profile: Profile = Profile.new()
	for round_number: int in ROUNDS:
		var career: ReplayCareer = ReplayCareer.new()
		career.profile = profile
		career.money_before = profile.money
		var earned_before: int = profile.total_sold
		career.lifts = true
		career.shift = round_number
		if round_number > 0 and not profile.take_cable((number + round_number) % CableTable.COUNT):
			profile.take_cable(CableTable.LINE)
		career.cable = profile.cable
		career.run((number + 1) * 100 + round_number, BUDGET)
		career.earned = profile.total_sold - earned_before
		played.append(career)
	return played


## The same mines from the Ember Hall to the Living Hall, every time with another relic lent.
## Only mines in which the relic could lie in a chest count, each against itself without it.
func _relics(mines: int, cable: int, wanted: PackedInt32Array) -> void:
	var plain: Array[Career] = _with(-1, mines, cable)
	print("%d mines: wins, minutes, money without and with it, and what it is worth" % mines)
	for relic: int in RelicTable.COUNT:
		if not wanted.is_empty() and not wanted.has(relic):
			continue
		var lent: Array[Career] = _with(relic, mines, cable)
		var before: Vector3 = Vector3.ZERO
		var after: Vector3 = Vector3.ZERO
		var count: int = 0
		for at: int in mines:
			if lent[at] == null:
				continue
			count += 1
			before += _result(plain[at])
			after += _result(lent[at])
		if count == 0:
			print("%-10s fits none of them" % RelicTable.record(relic)["id"])
			continue
		before /= float(count)
		after /= float(count)
		var change: Vector3 = Vector3(
			(after.x - before.x) * 100.0,
			(1.0 - after.y / before.y) * 100.0,
			(after.z / before.z - 1.0) * 100.0
		)
		print(
			(
				(
					"%-10s %3d mines | %.2f %4.1f %6d | %.2f %4.1f %6d | %s"
					+ " wins %+4.0f quicker %+4.0f%% money %+4.0f%%"
				)
				% [
					RelicTable.record(relic)["id"],
					count,
					before.x,
					before.y,
					int(before.z),
					after.x,
					after.y,
					int(after.z),
					"worth %+4.0f  " % ((change.x + change.y + change.z) / 2.0),
					change.x,
					change.y,
					change.z
				]
			)
		)


func _result(career: Career) -> Vector3:
	return Vector3(1.0 if career.won else 0.0, career.minutes(), float(career.profile.total_sold))


## The careers with this relic, null where it would never be offered.
func _with(relic: int, mines: int, only_cable: int) -> Array[Career]:
	var careers: Array[Career] = []
	careers.resize(mines)
	BalancePool.run(
		func(number: int) -> void:
			var cable: int = only_cable if only_cable >= 0 else number % CableTable.COUNT
			careers[number] = _lent(relic, number, cable),
		mines
	)
	return careers


func _lent(relic: int, number: int, cable: int) -> Career:
	var nature: int = number % NatureTable.COUNT
	var fits: bool = relic < 0
	for layer: int in range(3, 6):
		fits = fits or RelicTable.is_useful(relic, layer, cable, nature)
	if not fits:
		return null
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
	return career


## A career with a profile that has played before. Counts the bends and the money.
class ReplayCareer:
	extends Career

	var money_before: int = 0
	var earned: int = 0
	var _steps: int = 0
	var _bends: int = 0

	func bends_per_step() -> float:
		return float(_bends) / float(maxi(_steps, 1))

	func spent() -> int:
		return money_before + earned - purse[LAYERS - 1]

	func _on_event(sim: MineSim, event: Vector4i) -> void:
		super(sim, event)
		if event.x == MineSim.Ev.STEP:
			_steps += 1
			_bends += sim.rope.total_corners()
