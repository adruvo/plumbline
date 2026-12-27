extends SceneTree
## Careers up to the seventh heart: when each one hangs in the Great Winch, and the longest time
## without anything new in the first three hours. Run: tools\balance.cmd seven [careers]

const BUDGET: int = 60 * 60 * 60 * 5
const EARLY: float = 180.0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = maxi(args[1].to_int(), 1) if args.size() > 1 else 8
	var careers: Array[TimelineCareer] = []
	for number: int in count:
		var career: TimelineCareer = TimelineCareer.new()
		career.lifts = true
		career.hearts = HeartTable.COUNT
		careers.append(career)
	BalancePool.run(func(at: int) -> void: careers[at].run(at + 1, BUDGET), count)
	for career: TimelineCareer in careers:
		var hearts: PackedStringArray = PackedStringArray()
		for tick: int in career.heart_ticks:
			hearts.append("%.0f" % (float(tick) / 3600.0))
		print(
			(
				"%d hearts, %.0f minutes, %d mines, %d blackouts, purse %d, hearts at %s"
				% [
					GreatWinch.count(career.profile),
					career.minutes(),
					career.descents,
					career.losses,
					career.profile.money,
					", ".join(hearts)
				]
			)
		)
		var gap: float = career.longest_gap(EARLY)
		print("   longest gap %.1f, before %s" % [gap, career.gap_end])
	quit(0)
