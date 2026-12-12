extends SceneTree
## Prints how bot careers go: time to the first win, descents, losses, income.
## Run: tools\balance.cmd [careers]     (headless, a few seconds per career)


func _init() -> void:
	var count: int = 6
	for raw: String in OS.get_cmdline_user_args():
		if raw.is_valid_int():
			count = raw.to_int()
	print("seed  won  minutes  descents  losses  dives  first_sale_s  layer2_min  income")
	for career_seed: int in count:
		var started: int = Time.get_ticks_msec()
		var career: Career = Career.new()
		career.run(career_seed + 1, 60 * 60 * 60)
		print(
			(
				"%4d  %-3s  %7.1f  %8d  %6d  %5d  %12.0f  %10.1f  %s  (%d ms)"
				% [
					career_seed + 1,
					"yes" if career.won else "no",
					career.minutes(),
					career.descents,
					career.losses + career.abandoned * 1000,
					career.dives,
					float(career.first_sale_tick) / 60.0,
					float(career.first_layer2_tick) / 3600.0,
					str(career.income),
					Time.get_ticks_msec() - started,
				]
			)
		)
		print("      depths %s levels %s" % [str(career.depths), str(career.profile.levels)])
	quit(0)
