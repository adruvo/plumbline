extends SceneTree
## Lets a bad player of every kind (PoorMiner) play with the log on, as fast as the machine can,
## to try the log and its summary. The files go to out/playtest/<kind>, or to another folder.
##
##   tools\playtest.cmd bots [folder]

const MINUTES: float = 25.0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() > 0 else "res://out/playtest"
	for kind: int in PoorMiner.Kind.size():
		_play(kind as PoorMiner.Kind, folder.path_join(PoorMiner.IDS[kind]))
	quit(0)


func _play(kind: PoorMiner.Kind, folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var file: FileAccess = FileAccess.open(folder.path_join("bot.jsonl"), FileAccess.WRITE)
	var career: PlaytestBot = PlaytestBot.new()
	career.kind = kind
	career.lifts = kind != PoorMiner.Kind.AIMLESS
	career.notes.book = PlaytestLog.new()
	career.notes.book.sink = file.store_line
	career.notes.book.open(
		{
			"round": GameConfig.PLAYTEST_ROUND,
			"unit": GameConfig.PLAYTEST_UNIT,
			"game": "bot",
			"system": OS.get_name(),
			"input": PoorMiner.IDS[kind]
		}
	)
	career.run(3, int(MINUTES * 3600.0))
	career.notes.book.close("bot %s" % PoorCareer.QUIT_IDS[career.quit])
	file.close()
	print("%s: %.1f minutes" % [PoorMiner.IDS[kind], career.minutes()])
