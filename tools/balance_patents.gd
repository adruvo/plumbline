extends SceneTree
## The same careers to the heart with each of the eight sets of patents, for every cable.
## Run: tools\balance.cmd patents [careers] [cables 012345]

const BUDGET: int = 60 * 60 * 90
const SETS: int = 8


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = maxi(args[1].to_int(), 1) if args.size() > 1 else 6
	var cables: String = args[2] if args.size() > 2 else "012345"
	print("%-8s %s   within 15%%" % ["minutes", "    ".join(_names())])
	for cable: String in cables:
		var careers: Array[Career] = []
		for number: int in count * SETS:
			var career: Career = Career.new()
			career.cable = cable.to_int()
			career.lifts = true
			career.patents = _sides(number / count)
			careers.append(career)
		BalancePool.run(
			func(at: int) -> void: careers[at].run(at % count + 1, BUDGET), careers.size()
		)
		var cells: PackedStringArray = PackedStringArray()
		var means: PackedFloat32Array = PackedFloat32Array()
		for of: int in SETS:
			var minutes: PackedFloat32Array = PackedFloat32Array()
			var lost: int = 0
			for career: Career in careers.slice(of * count, (of + 1) * count):
				minutes.append(career.minutes())
				lost += career.losses
			means.append(BalancePool.mean(minutes))
			cells.append("%4.1f/%d" % [means[of], lost])
		var best: float = means[0]
		for mean: float in means:
			best = minf(best, mean)
		var near: int = 0
		for mean: float in means:
			near += 1 if mean <= best * 1.15 else 0
		print("%-8s %s   %d" % [CableTable.IDS[cable.to_int()], " ".join(cells), near])
	quit(0)


static func _sides(of: int) -> PackedInt32Array:
	return PackedInt32Array([of >> 2 & 1, of >> 1 & 1, of & 1])


static func _names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for of: int in SETS:
		var name: String = ""
		for side: int in _sides(of):
			name += "AB"[side]
		names.append(name)
	return names
