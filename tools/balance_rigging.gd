extends SceneTree
## Bot careers in mines without the rigging, and with it never used, used well and badly, on the
## same seeds. Prints what
## the measures in docs/rigging.md ask for: the time of the three, how many careers used each
## piece, and how many pairs of the table met.
## Run: tools\balance.cmd rigging [careers] [cable 0-5] [first seed]

const BUDGET: int = 60 * 60 * 90
const PIECES: PackedStringArray = ["rig_tied", "rig_hoists", "rig_weights"]
const NAMES: PackedStringArray = ["never", "well", "badly"]


func _init() -> void:
	var numbers: Array[int] = [32, CableTable.LINE, 1]
	var at: int = 0
	for raw: String in OS.get_cmdline_user_args():
		if raw.is_valid_int() and at < numbers.size():
			numbers[at] = raw.to_int()
			at += 1
	var base: float = 0.0
	for use: int in range(-1, RigCraft.Use.size()):
		var careers: Array[Career] = []
		for number: int in numbers[0]:
			var career: Career = Career.new()
			career.rigs = maxi(use, 0) as RigCraft.Use
			career.bare = use < 0
			career.cable = numbers[1]
			career.lifts = true
			careers.append(career)
		var first: int = numbers[2]
		BalancePool.run(func(who: int) -> void: careers[who].run(who + first, BUDGET), numbers[0])
		var middle: float = _report("without" if use < 0 else NAMES[use], careers)
		base = middle if use < 0 else base
		print("   against without: %+.1f %%" % (100.0 * (middle / maxf(base, 0.01) - 1.0)))
	quit(0)


func _report(label: String, careers: Array[Career]) -> float:
	var minutes: PackedFloat32Array = PackedFloat32Array()
	var trips: int = 0
	var won: int = 0
	var losses: int = 0
	var used: PackedInt32Array = [0, 0, 0]
	var pairs: PackedInt32Array = PackedInt32Array()
	var totals: Dictionary[String, int] = {}
	var met: Dictionary[String, int] = {}
	for career: Career in careers:
		minutes.append(career.minutes())
		trips += career.dives
		won += 1 if career.won else 0
		losses += career.losses
		var mine: int = 0
		for piece: int in PIECES.size():
			used[piece] += 1 if career.rigged.has(PIECES[piece]) else 0
		for key: String in career.rigged:
			if key.begins_with(RigRules.PAIR):
				mine += 1
				var before: int = met.get(key, 0)
				met[key] = before + 1
			else:
				var before: int = totals.get(key, 0)
				totals[key] = before + career.rigged[key]
		pairs.append(mine)
		if not career.won:
			print(
				(
					"   not won: %d trips, %d mines, depths %s, money %d, idle at most %.1f min, %s"
					% [
						career.dives,
						career.descents,
						str(career.depths),
						career.profile.money,
						float(career.longest_still) / 3600.0,
						str(career.rigged)
					]
				)
			)
	pairs.sort()
	minutes.sort()
	var middle: float = BalancePool.middle(minutes)
	print(
		(
			"%s: middle %.1f min, mean %.1f [%.1f..%.1f], won %d of %d, %.1f trips, %.2f blackouts"
			% [
				label.to_upper(),
				middle,
				BalancePool.mean(minutes),
				minutes[0],
				minutes[-1],
				won,
				careers.size(),
				float(trips) / float(careers.size()),
				float(losses) / float(careers.size())
			]
		)
	)
	print(
		(
			"   used: hitch %d, hoist %d, weight %d; pairs least %d middle %d"
			% [used[0], used[1], used[2], pairs[0], pairs[pairs.size() / 2]]
		)
	)
	for piece: int in range(1, RigTable.LAST + 1):
		var when: PackedFloat32Array = PackedFloat32Array()
		for career: Career in careers:
			if career.rig_ticks[piece] > 0:
				when.append(float(career.rig_ticks[piece]) / 3600.0)
		when.sort()
		if not when.is_empty():
			print(
				(
					"   piece %d after %.1f min [%.1f..%.1f]"
					% [piece, BalancePool.middle(when), when[0], when[-1]]
				)
			)
	print("   pairs, careers that met them: ", met)
	print("   per career: ", _per_career(totals, careers.size()))
	return middle


static func _per_career(totals: Dictionary[String, int], count: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for key: String in totals:
		parts.append("%s %.1f" % [key.trim_prefix("rig_"), float(totals[key]) / float(count)])
	return ", ".join(parts)
