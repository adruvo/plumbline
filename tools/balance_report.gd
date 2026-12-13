extends SceneTree
## Prints how bot careers go for every cable type: time to the first win, descents, losses,
## and time, cuts and ore per layer.
## Run: tools\balance.cmd [careers] [cable]     (headless, some seconds per career)


func _init() -> void:
	var count: int = 6
	var only: int = -1
	var numbers: Array[int] = []
	for raw: String in OS.get_cmdline_user_args():
		if raw.is_valid_int():
			numbers.append(raw.to_int())
	if not numbers.is_empty():
		count = numbers[0]
	if numbers.size() > 1:
		only = numbers[1]
	for cable: int in CableTable.COUNT:
		if only < 0 or only == cable:
			_report(cable, count)
	quit(0)


func _report(cable: int, count: int) -> void:
	print("\n%s" % CableTable.IDS[cable].to_upper())
	print(
		"seed won minutes descents lost given_up dives sale_s L2_min L3_min  min/layer  cuts  ore"
	)
	var minutes: float = 0.0
	var wins: int = 0
	for career_seed: int in count:
		var career: Career = Career.new()
		career.cable = cable
		career.run(career_seed + 1, 60 * 60 * 90)
		minutes += career.minutes()
		wins += 1 if career.won else 0
		print(
			(
				"%4d %-3s %7.1f %8d %4d %8d %5d %6.0f %6.1f %6.1f  %s %s %s lost in %s"
				% [
					career_seed + 1,
					"yes" if career.won else "no",
					career.minutes(),
					career.descents,
					career.losses,
					career.abandoned,
					career.dives,
					float(career.first_sale_tick) / 60.0,
					float(career.first_layer2_tick) / 3600.0,
					float(career.first_layer3_tick) / 3600.0,
					str(_minutes(career.layer_ticks)),
					str(career.layer_cuts),
					str(career.layer_ore),
					str(career.layer_losses),
				]
			)
		)
		print("      income %s depths %s" % [str(career.income), str(career.depths)])
	print("average %.1f min, %d of %d won" % [minutes / float(maxi(count, 1)), wins, count])


static func _minutes(ticks: PackedInt32Array) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	for value: int in ticks:
		result.append(snappedf(float(value) / 3600.0, 0.1))
	return result
