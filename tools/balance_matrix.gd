extends SceneTree
## Many careers for every cable and style, side by side, from no gear to the heart.
## Run: tools\balance.cmd matrix [careers] [shifts 048] [cables 012345] [styles 01]

const BUDGET: int = 60 * 60 * 90


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = maxi(args[1].to_int(), 1) if args.size() > 1 else 16
	var shifts: String = args[2] if args.size() > 2 else "048"
	var cables: String = args[3] if args.size() > 3 else "012345"
	var styles: String = args[4] if args.size() > 4 else "01"
	print("cable style shift       mean median won   black  left still_s  purse at L2 L3 L4 L5 end")
	for shift: String in shifts:
		for cable: String in cables:
			for style: String in styles:
				var careers: Array[Career] = []
				for number: int in count:
					var career: Career = Career.new()
					career.cable = cable.to_int()
					career.style = style.to_int() as MineBot.Style
					career.shift = shift.to_int()
					career.goal_layer = DemoRules.LAST_LAYER
					career.lifts = true
					careers.append(career)
				BalancePool.run(
					func(at: int) -> void: careers[at].run(at + 1, BUDGET), careers.size()
				)
				var id: String = CableTable.IDS[cable.to_int()]
				var label: String = "%s %s s%s" % [id, MineBot.STYLE_IDS[style.to_int()], shift]
				print(BalancePool.line(label, careers))
	quit(0)
