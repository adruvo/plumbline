extends SceneTree
## What the first trips of a new miner bring: money, depth and time of each, the trip that
## comes to the second layer, and the trips and minutes to the first heart.
## Run: tools\\balance.cmd dives [careers] [cable 0-5] [style 0-2]

const TRIPS: int = 8
const BUDGET: int = 60 * 60 * 90


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var count: int = maxi(args[1].to_int(), 1) if args.size() > 1 else 32
	var cable: int = args[2].to_int() if args.size() > 2 else CableTable.LINE
	var style: int = args[3].to_int() if args.size() > 3 else MineBot.Style.CAREFUL
	var careers: Array[Logged] = []
	for number: int in count:
		var career: Logged = Logged.new()
		career.cable = cable
		career.style = style as MineBot.Style
		career.lifts = true
		careers.append(career)
	BalancePool.run(func(at: int) -> void: careers[at].run(at + 1, BUDGET), count)
	print("%s %s, %d careers" % [CableTable.IDS[cable], MineBot.STYLE_IDS[style], count])
	print("trip   money  middle   depth  seconds")
	for trip: int in TRIPS:
		var money: PackedFloat32Array = PackedFloat32Array()
		var depth: PackedFloat32Array = PackedFloat32Array()
		var seconds: PackedFloat32Array = PackedFloat32Array()
		for career: Logged in careers:
			if trip < career.trips.size():
				money.append(career.trips[trip].x)
				depth.append(career.trips[trip].y)
				seconds.append(career.trips[trip].z)
		print(
			(
				"%4d %7.0f %7.0f %7.1f %8.1f"
				% [
					trip + 1,
					BalancePool.mean(money),
					BalancePool.middle(money),
					BalancePool.mean(depth),
					BalancePool.mean(seconds)
				]
			)
		)
	var shale: PackedFloat32Array = PackedFloat32Array()
	var trips: PackedFloat32Array = PackedFloat32Array()
	var minutes: PackedFloat32Array = PackedFloat32Array()
	var losses: int = 0
	var early: int = 0
	for career: Logged in careers:
		shale.append(career.shale_trip)
		trips.append(career.trips.size())
		minutes.append(career.minutes())
		losses += career.losses
		early += career.early_losses
	print("trip into the shale %.1f" % BalancePool.mean(shale))
	print(
		(
			"to the first heart: %.1f trips, %.1f minutes (middle %.1f)"
			% [BalancePool.mean(trips), BalancePool.mean(minutes), BalancePool.middle(minutes)]
		)
	)
	print("blackouts %.2f a career, %d of them in the first trips" % [float(losses) / count, early])
	quit(0)


## A career that writes down every trip: money, depth and seconds.
class Logged:
	extends Career

	var trips: Array[Vector3] = []
	var shale_trip: int = 0
	var early_losses: int = 0

	var _money: int = 0
	var _depth: int = 0
	var _began: int = 0

	func _on_event(sim: MineSim, event: Vector4i) -> void:
		super(sim, event)
		var now: int = total_ticks + sim.ticks
		match event.x:
			MineSim.Ev.STEP:
				_depth = maxi(_depth, sim.depth())
			MineSim.Ev.SOLD:
				_money += event.w
			MineSim.Ev.LAYER:
				if event.w == 2 and shale_trip == 0:
					shale_trip = trips.size() + 1
			MineSim.Ev.SURFACE, MineSim.Ev.BLACKOUT, MineSim.Ev.WIN:
				if event.x == MineSim.Ev.BLACKOUT and trips.size() < 5:
					early_losses += 1
				trips.append(Vector3(_money, _depth, float(now - _began) / 60.0))
				_money = 0
				_depth = 0
				_began = now
