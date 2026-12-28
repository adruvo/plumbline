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
	var total: PackedFloat32Array = PackedFloat32Array()
	var hung: PackedFloat32Array = PackedFloat32Array()
	var parted: int = 0
	for number: int in count:
		var career: TimelineCareer = careers[number]
		total.append(career.minutes())
		hung.append(100.0 * float(career.hanging) / float(career.total_ticks))
		parted += 1 if career.heart_lost > 0 else 0
		var line: PackedStringArray = PackedStringArray()
		for mine: PackedInt32Array in career.mines:
			line.append(
				(
					"%s %.1f/%.1f/%.1f %dk"
					% [
						NatureTable.IDS[mine[0]].left(4),
						float(mine[1]) / 3600.0,
						float(mine[2]) / 3600.0,
						float(mine[3]) / 3600.0,
						mine[4] / 1000
					]
				)
			)
		print(
			(
				"%d: %d hearts, %.0f min, %d mines, %d blackouts, %d hearts lost, purse %d"
				% [
					number + 1,
					GreatWinch.count(career.profile),
					career.minutes(),
					career.descents,
					career.losses,
					career.heart_lost,
					career.profile.money
				]
			)
		)
		print("   mine all/heart/own minutes, purse: %s" % ", ".join(line))
		var gap: float = career.longest_gap(EARLY)
		print("   longest gap %.1f, before %s" % [gap, career.gap_end])
	print(
		(
			"middle %.0f minutes, heart on the cable %.1f %%, a heart lost in %d of %d careers"
			% [BalancePool.middle(total), BalancePool.middle(hung), parted, count]
		)
	)
	_print_own(careers)
	quit(0)


## Minutes in each kind of mine with a heart of its own, and how many of them are its own doing.
func _print_own(careers: Array[TimelineCareer]) -> void:
	for nature: int in range(1, NatureTable.COUNT):
		var sums: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
		for career: TimelineCareer in careers:
			for mine: PackedInt32Array in career.mines:
				if mine[0] == nature:
					sums[0] += 1.0
					for part: int in 3:
						sums[part + 1] += float(mine[part + 1]) / 3600.0
		var many: float = maxf(sums[0], 1.0)
		print(
			(
				"%-9s %3.0f mines, %5.1f minutes each, heart %.1f, own %.1f"
				% [NatureTable.IDS[nature], sums[0], sums[1] / many, sums[2] / many, sums[3] / many]
			)
		)
