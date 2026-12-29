extends SceneTree
## Counts the mines that cannot be finished, see WayCheck: every nature with every number of hearts
## in the yard, the endless rounds, the daily and the weekly dig.
## Run: tools\balance.cmd ways [mines of each kind] [first seed] [only]
## only: the start of a kind, as in: ways 1565 2970 weekly, all weeks of thirty years.

var _only: String = ""
var _lines: PackedStringArray = PackedStringArray()
var _mutex: Mutex = Mutex.new()


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var many: int = maxi(args[1].to_int(), 1) if args.size() > 1 else 100
	var first: int = args[2].to_int() if args.size() > 2 else 1
	_only = args[3] if args.size() > 3 else ""
	for nature: int in NatureTable.COUNT:
		_count(
			"%s, hearts 0 to 6" % NatureTable.IDS[nature],
			many,
			func(at: int) -> MineSim:
				return WayCheck.career(first + at, nature, _hearts(nature, at), at / 2 % 8)
		)
	_count("endless", many, func(at: int) -> MineSim: return WayCheck.endless(first + at, at % 8))
	_count(
		"daily",
		many,
		func(at: int) -> MineSim:
			return WeeklyRules.start_daily(
				Time.get_date_dict_from_unix_time(
					(20000 + first + at) * WeeklyRules.SECONDS_PER_DAY
				)
			),
		WayCheck.shut_daily
	)
	_count(
		"weekly",
		many,
		func(at: int) -> MineSim: return WeeklyRules.start(first + at),
		WayCheck.shut.bind(true)
	)
	quit(0)


func _hearts(nature: int, at: int) -> int:
	return at % HeartTable.COUNT if nature == NatureTable.PLAIN else 1 + at % (HeartTable.COUNT - 1)


func _count(what: String, many: int, make: Callable, ask: Callable = WayCheck.shut) -> void:
	if not what.begins_with(_only):
		return
	_lines.clear()
	BalancePool.run(_look.bind(make, ask), many)
	print("%s: %d mines, %d cannot be finished" % [what, many, _lines.size()])
	for line: String in _lines.slice(0, 8):
		print("   ", line)


func _look(at: int, make: Callable, ask: Callable) -> void:
	var sim: MineSim = make.call(at)
	var wrong: PackedStringArray = ask.call(sim)
	if wrong.is_empty():
		return
	_mutex.lock()
	_lines.append("number %d: %s" % [at, ", ".join(wrong)])
	_mutex.unlock()
