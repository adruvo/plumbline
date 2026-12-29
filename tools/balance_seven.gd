extends SceneTree
## Careers up to the seventh heart: when each one hangs in the Great Winch, and the longest time
## without anything new in the first three hours, and how many of the tries to bring a heart up
## fail. Run: tools\balance.cmd seven [careers] [style of MineBot, 3 for each in turn] [first seed]

const BUDGET: int = 60 * 60 * 60 * 5
const EARLY: float = 180.0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = maxi(args[1].to_int(), 1) if args.size() > 1 else 8
	var first: int = args[3].to_int() if args.size() > 3 else 1
	var style: int = args[2].to_int() if args.size() > 2 else 0
	var careers: Array[TimelineCareer] = []
	for number: int in count:
		var career: TimelineCareer = TimelineCareer.new()
		career.lifts = true
		career.hearts = HeartTable.COUNT
		career.style = (style if style < 3 else number % 3) as MineBot.Style
		careers.append(career)
	BalancePool.run(func(at: int) -> void: careers[at].run(at + first, BUDGET), count)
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
		for end: String in career.ends:
			print("   blackout: %s" % end)
		var gap: float = career.longest_gap(EARLY)
		print("   longest gap %.1f, before %s" % [gap, career.gap_end])
		print("   gaps: %s" % ", ".join(career.gaps(4.0, EARLY)))
	print(
		(
			"middle %.0f minutes, heart on the cable %.1f %%, a heart lost in %d of %d careers"
			% [BalancePool.middle(total), BalancePool.middle(hung), parted, count]
		)
	)
	_print_own(careers)
	_print_kits(careers)
	_print_tries(careers)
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


## The least of each part anybody had in a mine that is a journey: the kit of WayCheck.
func _print_kits(careers: Array[TimelineCareer]) -> void:
	var least: Dictionary[int, Vector2i] = {}
	for career: TimelineCareer in careers:
		for row: int in career.poorest:
			var had: Vector2i = least.get(row, career.poorest[row])
			least[row] = had.min(career.poorest[row])
	print("poorest cable and drill below each winch of a journey: %s" % least)


## Of every heart, first to seventh: how often it was hooked, how often it was lost, and why.
func _print_tries(careers: Array[TimelineCareer]) -> void:
	for hung: int in HeartTable.COUNT:
		var many: int = 0
		var why: PackedStringArray = PackedStringArray()
		for career: TimelineCareer in careers:
			for one: Dictionary in career.tries:
				if one["hung"] != hung:
					continue
				many += 1
				if one["why"] != "":
					var nature: int = one["nature"]
					why.append("%s %s" % [NatureTable.IDS[nature].left(4), one["why"]])
		print(
			(
				"heart %d: %d tries, %d lost (%.0f %%): %s"
				% [
					hung + 1,
					many,
					why.size(),
					100.0 * float(why.size()) / float(maxi(many, 1)),
					", ".join(why)
				]
			)
		)
