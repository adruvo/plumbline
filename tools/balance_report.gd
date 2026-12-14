extends SceneTree
## Prints how bot careers go: time to the win, blackouts, and time, cuts and losses per layer.
## Run: tools\balance.cmd [careers] [cable 0-5] [style 0-2] [shift 0-8] [goal 3-6]
## Cable or style below zero means all of them. Goal 5 is the lock, 6 the heart.
## Headless, some seconds per career.


func _init() -> void:
	var numbers: Array[int] = [6, -1, 0, 0, DemoRules.LAST_LAYER]
	var at: int = 0
	for raw: String in OS.get_cmdline_user_args():
		if raw.is_valid_int() and at < numbers.size():
			numbers[at] = raw.to_int()
			at += 1
	for style: int in MineBot.STYLE_IDS.size():
		if numbers[2] >= 0 and numbers[2] != style:
			continue
		for cable: int in CableTable.COUNT:
			if numbers[1] < 0 or numbers[1] == cable:
				_report(cable, style as MineBot.Style, numbers[3], numbers[0], numbers[4])
	quit(0)


func _report(cable: int, style: MineBot.Style, shift: int, count: int, goal: int) -> void:
	var cable_id: String = CableTable.IDS[cable].to_upper()
	print("\n%s %s shift %d" % [cable_id, MineBot.STYLE_IDS[style], shift])
	print("seed won min mines blackouts lost_bag$ given_up dives sale_s L2 L3 L4 L5")
	print("    | min/layer cuts black/layer | burnt frayed spilled money hooked sunk")
	var minutes: float = 0.0
	var wins: int = 0
	var losses: int = 0
	var lost: int = 0
	var slowest_sale: int = 0
	var per_layer: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
	for career_seed: int in count:
		var career: Career = Career.new()
		career.cable = cable
		career.style = style
		career.shift = shift
		career.goal_layer = goal
		career.lifts = goal == DemoRules.LAST_LAYER
		career.run(career_seed + 1, 60 * 60 * 90)
		minutes += career.minutes()
		wins += 1 if career.won else 0
		losses += career.losses
		lost += career.lost_value
		slowest_sale = maxi(slowest_sale, career.first_sale_tick)
		for layer: int in Career.LAYERS:
			per_layer[layer] += career.layer_losses[layer]
		print(
			(
				(
					"%4d %-3s %5.1f %4d %4d %6d %2d %4d %4.0f"
					+ " %4.1f %4.1f %4.1f %4.1f | %s %s %s | %d %d %d %d %d %d"
				)
				% [
					career_seed + 1,
					"yes" if career.won else "no",
					career.minutes(),
					career.descents,
					career.losses,
					career.lost_value,
					career.abandoned,
					career.dives,
					float(career.first_sale_tick) / 60.0,
					float(career.first_layer2_tick) / 3600.0,
					float(career.first_layer3_tick) / 3600.0,
					float(career.first_layer4_tick) / 3600.0,
					float(career.first_layer5_tick) / 3600.0,
					_minutes(career.layer_ticks),
					str(career.layer_cuts),
					str(career.layer_losses),
					career.burnt,
					career.frayed,
					career.spilled,
					career.profile.money,
					career.hooked,
					career.heart_lost,
				]
			)
		)
	print(
		(
			"SUM %s %s s%d: %.1f min, %d/%d won, %d blackouts %s, lost %d, slowest sale %.0f s"
			% [
				CableTable.IDS[cable],
				MineBot.STYLE_IDS[style],
				shift,
				minutes / float(maxi(count, 1)),
				wins,
				count,
				losses,
				str(per_layer),
				lost,
				float(slowest_sale) / 60.0,
			]
		)
	)


static func _minutes(ticks: PackedInt32Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for value: int in ticks:
		parts.append("%.1f" % (float(value) / 3600.0))
	return "/".join(parts)
