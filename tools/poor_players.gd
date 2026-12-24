extends SceneTree
## Where a bad player would switch the game off: careers of PoorCareer, some of every kind.
##
##   godot --headless --path . -s res://tools/poor_players.gd -- [careers] [kind] [first seed]

const BUDGET: int = 60 * 60 * 90
const KINDS: int = 5


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = maxi(args[0].to_int(), 1) if args.size() > 0 else 8
	var only: int = PoorMiner.IDS.find(args[1]) if args.size() > 1 else -1
	var first: int = args[2].to_int() if args.size() > 2 else 1
	var careers: Array[PoorCareer] = []
	for kind: int in KINDS:
		if only < 0 or kind == only:
			for number: int in count:
				careers.append(PoorCareer.of_kind(kind as PoorMiner.Kind))
	BalancePool.run(
		func(at: int) -> void: careers[at].run(first + at % count, BUDGET), careers.size()
	)
	for from: int in range(0, careers.size(), count):
		_tell(careers.slice(from, from + count))
	quit(0)


func _tell(careers: Array[PoorCareer]) -> void:
	var many: float = float(careers.size())
	var minutes: PackedFloat32Array = PackedFloat32Array()
	var layers: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0, 0])
	var why: Dictionary[String, int] = {}
	var blows: Dictionary[String, float] = {}
	var won: int = 0
	var lost: float = 0.0
	for career: PoorCareer in careers:
		minutes.append(career.minutes())
		won += int(career.won)
		lost += float(career.losses)
		if career.quit != PoorCareer.Quit.NEVER:
			layers[career.quit_layer] += 1
		var key: String = "won" if career.won else PoorCareer.QUIT_IDS[career.quit]
		if not career.won and career.quit != PoorCareer.Quit.NEVER:
			key += " in layer %d" % career.quit_layer
		var before: int = why.get(key, 0)
		why[key] = before + 1
		for blow: String in career.blows:
			var sum: float = blows.get(blow, 0.0)
			blows[blow] = sum + float(career.blows[blow]) / many
	minutes.sort()
	var kind: String = PoorMiner.IDS[careers[0].kind]
	var middle: float = minutes[minutes.size() / 2]
	print("%-8s won %2d of %2d, plays %4.1f min" % [kind, won, careers.size(), middle])
	print("         ends: %s" % why)
	var told: PackedStringArray = PackedStringArray()
	for blow: String in blows:
		told.append("%s %.1f" % [blow, blows[blow]])
	print("         blows: %s, blackouts %.1f" % [", ".join(told), lost / many])
	if OS.get_environment("POOR_ALL").is_empty():
		return
	for career: PoorCareer in careers:
		print(
			(
				"   %4.1f min, %s, layer %d, row %d, best %d, trips %d, mines %d, %s, coins %d"
				% [
					career.minutes(),
					PoorCareer.QUIT_IDS[career.quit],
					career.quit_layer,
					career.quit_row,
					career.profile.best_depth,
					career.dives,
					career.descents,
					career.blows,
					career.profile.total_sold
				]
			)
		)
