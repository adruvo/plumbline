extends SceneTree
## Renders every theme of MusicBook into out/music so people can listen to it, and measures it:
##   <theme>.wav   the bed alone, then the layers one after the other as in the game
##   <theme>.png   waveform and spectrogram of that
## Run: tools\music_export.cmd [theme]

const OUT_DIR: String = "res://out/music"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var only: PackedStringArray = OS.get_cmdline_user_args()
	var memory: int = 0
	var time: int = 0
	for theme: MusicTheme in MusicBook.themes():
		if not only.is_empty() and not only.has(String(theme.id)):
			continue
		for problem: String in theme.problems():
			printerr(problem)
		var started: int = Time.get_ticks_msec()
		var stems: Array[MusicStem] = MusicRenderer.new().render(theme)
		var spent: int = Time.get_ticks_msec() - started
		var bytes: int = 0
		for stem: MusicStem in stems:
			bytes += stem.to_stream(theme.loops).data.size()
		spent = Time.get_ticks_msec() - started
		memory += bytes
		time += spent
		_report(theme, stems, spent, bytes)
		_export(theme, stems)
	print("TOTAL render %d ms, memory %.1f MB" % [time, float(memory) / 1048576.0])
	quit()


func _report(theme: MusicTheme, stems: Array[MusicStem], spent: int, bytes: int) -> void:
	print(
		(
			"%s: %.1f s, %d layers, %.1f min until all meet again, rendered in %d ms, %.2f MB"
			% [
				theme.id,
				theme.seconds(),
				stems.size(),
				float(theme.round_bars()) * theme.bar_seconds / 60.0,
				spent,
				float(bytes) / 1048576.0
			]
		)
	)
	_measure("all", MusicAnalysis.mix(stems), false)
	if stems.size() > 1:
		for stem: MusicStem in stems:
			_measure(String(stem.id), stem.left, theme.loops)


func _measure(title: String, samples: PackedFloat32Array, loops: bool) -> void:
	var rate: int = MusicVoices.RATE
	print(
		(
			"  %-9s rms %6.1f dB  loudest %6.1f dB  peak %5.1f dB  dc %.5f  quiet %.2f s%s"
			% [
				title,
				linear_to_db(MusicAnalysis.rms(samples)),
				linear_to_db(MusicAnalysis.loudest_moment(samples, rate)),
				linear_to_db(MusicAnalysis.peak(samples)),
				MusicAnalysis.offset(samples),
				MusicAnalysis.longest_quiet(samples, 0.0005, rate),
				"  seam %.2f" % MusicAnalysis.seam_roughness(samples) if loops else "",
			]
		)
	)


## The theme as somebody hears it who stays with it: the bed alone, then the other layers come
## in one after the other, then all of them until every layer went round at least once.
func _export(theme: MusicTheme, stems: Array[MusicStem]) -> void:
	var path: String = OUT_DIR.path_join(String(theme.id))
	var rate: float = float(MusicVoices.RATE)
	var frames: int = 0
	for stem: MusicStem in stems:
		frames = maxi(frames, stem.frames())
	if stems.size() > 2 and theme.loops:
		frames = int(maxf(float(frames) * 1.5, 100.0 * rate))
	var full: MusicStem = MusicStem.new()
	full.left = _tour(theme, stems, frames, false)
	full.right = _tour(theme, stems, frames, true)
	full.to_stream(false, false).save_to_wav(path + ".wav")
	MusicAnalysis.picture(full.left, MusicVoices.RATE).save_png(path + ".png")


func _tour(
	theme: MusicTheme, stems: Array[MusicStem], frames: int, right: bool
) -> PackedFloat32Array:
	var sum: PackedFloat32Array = PackedFloat32Array()
	sum.resize(frames)
	var fade: float = theme.layer_fade * float(MusicVoices.RATE)
	for index: int in stems.size():
		var stem: MusicStem = stems[index]
		var samples: PackedFloat32Array = stem.right if right and stem.is_stereo() else stem.left
		var own: int = samples.size()
		var enters: int = int(float(frames) * 0.17 * float(index))
		for frame: int in range(enters, frames):
			var level: float = minf(float(frame - enters) / fade, 1.0) if index > 0 else 1.0
			sum[frame] += samples[frame % own] * level
	return sum
