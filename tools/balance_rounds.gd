extends SceneTree
## The Old Drum with a bot that knows the hearts and with one that plays all of them like the heavy
## one, and a round of the endless mine with each of its twists and with none.
## Run: tools\balance.cmd rounds [mines]

const BUDGET: int = 60 * 60 * 25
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
	## A twist, -1 for a round without one, 0 and 1 for the Old Drum without and with a plan.
	var what: int = -1
	var through: bool = false
	var minutes: float = 0.0
	var tally: Dictionary[String, int] = {}
	var sold: int = 0
	var dives: int = 0
	var lost: bool = false
	var sticks: int = 0

	func run(number: int) -> void:
		var sim: MineSim = _mine(number * 977)
		sim.blind = true
		var bot: MineBot = MineBot.new()
		bot.knows_hearts = what != 0
		for tick: int in BUDGET:
			if sim.state != MineSim.State.PLAYING or EndlessRules.is_over(sim):
				break
			bot.decide(sim)
			sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
			for event: Vector4i in sim.events:
				sticks += 1 if event.x == MineSim.Ev.BOMB_SET else 0
		through = sim.state == MineSim.State.WON or EndlessRules.is_over(sim)
		lost = sim.state == MineSim.State.LOST
		minutes = float(sim.ticks) / 3600.0
		tally = sim.tally
		sold = sim.banked
		dives = sim.dives

	func times(key: String) -> float:
		var many: int = tally.get(key, 0)
		return float(many)

	func _mine(world_seed: int) -> MineSim:
		var profile: Profile = Profile.new()
		profile.levels = KIT.duplicate()
		profile.first_dives = TaleTable.OPENINGS
		profile.deepest_layer = 6
		profile.hearts = 1
		profile.tales_known = PackedInt32Array(range(TaleTable.COUNT))
		profile.jobs_known = PackedInt32Array(range(JobTable.COUNT))
		if what == 0 or what == 1:
			return DrumRules.start(profile, world_seed)
		var sim: MineSim = EndlessRules.start(world_seed, KIT, CableTable.LINE)
		sim.offer.clear()
		if what > 0:
			TwistRules.take(sim, what)
		TripDealer.begin(sim, profile)
		return sim


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = maxi(args[1].to_int(), 1) if args.size() > 1 else 8
	var kinds: Array = [1, 0, -1]
	kinds.append_array(range(TwistTable.FIRST, TwistTable.FIRST + TwistTable.COUNT))
	print("%-14s through  lost  minutes  dives   sold  bends  pitons  sticks  parted" % "")
	for what: int in kinds:
		var tries: Array[Try] = []
		for number: int in count:
			var one: Try = Try.new()
			one.what = what
			tries.append(one)
		BalancePool.run(func(at: int) -> void: tries[at].run(at + 1), count)
		_tell(what, tries)
	quit(0)


func _tell(what: int, tries: Array[Try]) -> void:
	var name_of_it: String = "no twist"
	if what == 0 or what == 1:
		name_of_it = "drum, own" if what == 1 else "drum, common"
	elif what > 0:
		name_of_it = TwistTable.LIST[what - TwistTable.FIRST]["id"]
	var sums: PackedFloat32Array = PackedFloat32Array()
	sums.resize(9)
	for one: Try in tries:
		var of_one: Array[float] = [
			float(one.through),
			float(one.lost),
			one.minutes,
			float(one.dives),
			float(one.sold),
			one.times("bends_peak"),
			one.times("pitons"),
			float(one.sticks),
			one.times("cuts")
		]
		for at: int in sums.size():
			sums[at] += of_one[at] / (1.0 if at < 2 else float(tries.size()))
	print(
		(
			"%-14s %3d of %d  %3d  %6.1f  %5.1f  %6d  %5.1f  %6.1f  %6.1f  %6.1f"
			% [
				name_of_it,
				int(sums[0]),
				tries.size(),
				int(sums[1]),
				sums[2],
				sums[3],
				int(sums[4]),
				sums[5],
				sums[6],
				sums[7],
				sums[8]
			]
		)
	)
