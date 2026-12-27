extends SceneTree
## When a new player meets what: the minute of every new rule, tool, enemy and place in bot careers,
## the longest time without anything new, and how the slips on the board were chosen and done.
## Arguments: careers, taste (JobCraft.Taste), first seed.

const BUDGET: int = 60 * 60 * 90
const EARLY: float = 10.0
## Minutes without anything new that are worth a line.
const LONG_GAP: float = 4.0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty() and args[0] == "timeline":
		args.remove_at(0)
	var count: int = args[0].to_int() if args.size() > 0 else 16
	var taste: int = args[1].to_int() if args.size() > 1 else 0
	var first: int = args[2].to_int() if args.size() > 2 else 1
	var careers: Array[TimelineCareer] = []
	for number: int in count:
		var career: TimelineCareer = TimelineCareer.new()
		career.lifts = true
		career.taste = taste as JobCraft.Taste
		careers.append(career)
	BalancePool.run(func(at: int) -> void: careers[at].run(at + first, BUDGET), count)
	_print_career(careers[0], first)
	_print_firsts(careers)
	_print_length(careers)
	_print_jobs(careers)
	_print_beasts(careers)
	_print_sets(careers)
	quit(0)


func _print_career(career: TimelineCareer, number: int) -> void:
	print("Career %d, %.1f minutes, %d trips:" % [number, career.minutes(), career.dives])
	var line: PackedStringArray = PackedStringArray()
	for what: String in career.seen:
		line.append("%.1f %s" % [career.seen[what], what])
	print("  " + ", ".join(line))
	print("  longest gap %.1f minutes, before %s" % [career.longest_gap(), career.gap_end])


func _print_firsts(careers: Array[TimelineCareer]) -> void:
	var minutes: Dictionary[String, PackedFloat32Array] = {}
	for career: TimelineCareer in careers:
		for what: String in career.seen:
			if not minutes.has(what):
				minutes[what] = PackedFloat32Array()
			minutes[what].append(career.seen[what])
	var names: Array[String] = []
	names.assign(minutes.keys())
	names.sort_custom(
		func(a: String, b: String) -> bool:
			return BalancePool.middle(minutes[a]) < BalancePool.middle(minutes[b])
	)
	print("Middle minute of every first, and in how many of %d careers:" % careers.size())
	for what: String in names:
		print("  %5.1f  %-28s %d" % [BalancePool.middle(minutes[what]), what, minutes[what].size()])


func _print_length(careers: Array[TimelineCareer]) -> void:
	var minutes: PackedFloat32Array = PackedFloat32Array()
	var shale: PackedFloat32Array = PackedFloat32Array()
	var gaps: PackedFloat32Array = PackedFloat32Array()
	var early: PackedFloat32Array = PackedFloat32Array()
	var won: int = 0
	var trips: int = 0
	var lost: int = 0
	for career: TimelineCareer in careers:
		minutes.append(career.minutes())
		won += 1 if career.won else 0
		trips += career.dives
		lost += career.losses
		gaps.append(career.longest_gap())
		early.append(career.longest_gap(EARLY))
		if career.first_layer3_tick > 0:
			var ticks: int = career.first_layer3_tick - career.first_layer2_tick
			shale.append(float(ticks) / float(Loadout.TICKS_PER_SECOND) / 60.0)
	print("Won %d of %d, %d trips, %d blackouts" % [won, careers.size(), trips, lost])
	print("Minutes to the heart     %s" % _span(minutes))
	print("From layer 2 to layer 3  %s" % _span(shale))
	print("Longest gap              %s" % _span(gaps))
	print("  in the first ten       %s" % _span(early))
	for career: TimelineCareer in careers:
		var gap: float = career.longest_gap()
		if gap > LONG_GAP:
			var number: int = careers.find(career)
			print("  career %d: %.1f minutes before %s" % [number, gap, career.gap_end])


func _span(values: PackedFloat32Array) -> String:
	if values.is_empty():
		return "never"
	var sorted: PackedFloat32Array = values.duplicate()
	sorted.sort()
	var middle: float = BalancePool.middle(sorted)
	return "%.1f (%.1f to %.1f)" % [middle, sorted[0], sorted[sorted.size() - 1]]


func _print_jobs(careers: Array[TimelineCareer]) -> void:
	print("Job       offered  taken  done   pay  seconds")
	var again: int = 0
	for career: TimelineCareer in careers:
		again += career.repeated
	for kind: int in JobTable.COUNT:
		var sums: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
		for career: TimelineCareer in careers:
			sums[0] += career.hung[kind]
			sums[1] += career.took[kind]
			sums[2] += career.done[kind]
			sums[3] += career.paid[kind]
			sums[4] += career.spent[kind]
		print(
			(
				"%-9s %7d %5d%% %4d%% %5d %8d"
				% [
					JobTable.id_of(kind),
					sums[0],
					100 * sums[1] / maxi(sums[0], 1),
					100 * sums[2] / maxi(sums[1], 1),
					sums[3] / maxi(sums[2], 1),
					sums[4] / Loadout.TICKS_PER_SECOND / maxi(sums[1], 1)
				]
			)
		)
	print("The same kind twice in a row: %d" % again)


func _print_beasts(careers: Array[TimelineCareer]) -> void:
	var sums: Dictionary[String, int] = {}
	var hooked: int = 0
	var dropped: int = 0
	for career: TimelineCareer in careers:
		hooked += career.hooked
		dropped += 1 if career.heart_lost > 0 else 0
		for key: String in career.beasts:
			sums[key] = sums.get(key, 0) + career.beasts[key]
	print("The heart hooked %d times, lost at least once in %d careers" % [hooked, dropped])
	var names: Array[String] = []
	names.assign(sums.keys())
	names.sort()
	for key: String in names:
		print("  %-24s %6d" % [key, sums[key]])


## Which patents the bot chose, and how many different miners stood at the heart in the end.
func _print_sets(careers: Array[TimelineCareer]) -> void:
	var sets: Dictionary[String, int] = {}
	var ends: Dictionary[String, int] = {}
	var kits: Dictionary[String, int] = {}
	for career: TimelineCareer in careers:
		sets[career.set_name()] = sets.get(career.set_name(), 0) + 1
		ends[career.end_state(true)] = 1
		kits[career.end_state(false)] = 1
	var line: PackedStringArray = PackedStringArray()
	for name: String in sets:
		line.append("%s %d%%" % [name, 100 * sets[name] / careers.size()])
	print("Patents: %s" % ", ".join(line))
	print("Different ends: %d by parts and patents, %d with relics" % [kits.size(), ends.size()])
