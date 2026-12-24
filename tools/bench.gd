extends Node
## Performance bench of the real game at its heaviest: a fully upgraded descent in the Vault
## played by the bot, with a dynamite blast next to the miner every BLAST_EVERY frames
## (light update, chunk redraws, hundreds of particles, shake, a long bent cable).
## Prints average, p95 and worst frame time. Vsync is off for the run.
##
## Run: tools\bench.cmd 900           (or: godot --path . -- --bench=900)
## The number is how many frames are measured. "--simple-effects" measures the light setting.

const WARMUP_FRAMES: int = 180
const BLAST_EVERY: int = 40
const WARM_TICKS: int = 60000
const DEEP_ENOUGH: int = 140
const SAVE_PATH: String = "user://bench_save.json"
const SETTINGS_PATH: String = "user://bench_settings.cfg"
const DIRECTIONS: Dictionary[Vector2i, StringName] = {
	Vector2i.UP: &"move_up",
	Vector2i.DOWN: &"move_down",
	Vector2i.LEFT: &"move_left",
	Vector2i.RIGHT: &"move_right",
}

## Measured frame count from --bench=N.
var argument: String = "900"

var _bot: MineBot = MineBot.new()
var _frame: int = 0
var _frame_usec: PackedInt64Array = PackedInt64Array()
var _last_usec: int = 0
var _blasts: int = 0
var _most_particles: int = 0
var _started: bool = false
## Time the bot spent thinking, taken out of the frame time: a player costs nothing.
var _bot_usec: int = 0
var _bot_total: int = 0
## What drawing costs, summed over the measured frames: on the processor and on the card.
var _draw_msec: Vector2 = Vector2.ZERO
## The parts of the frame, summed over the measured frames, see FrameWatch.last_parts.
var _parts_usec: Vector4 = Vector4.ZERO
## Says what was going on in the worst frame.
var _watch: FrameWatch = FrameWatch.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_watch)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for path: String in [SAVE_PATH, SAVE_PATH + ".bak", SETTINGS_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Settings.use_path(SETTINGS_PATH)
	Settings.set_vsync(false)
	if not DevTools.argument(DevTools.user_arguments(), "--simple-effects").is_empty():
		Settings.set_simple_effects(true)
	Save.use_path(SAVE_PATH)
	var profile: Profile = Profile.new()
	for id: StringName in UpgradeTable.IDS:
		profile.levels[String(id)] = UpgradeTable.max_level(id)
	for hint: String in ["TIP_START", "TIP_HEAT"]:
		profile.claim_hint(hint)
	profile.first_dives = TaleTable.OPENINGS
	Save.data["mine"] = profile.to_dict()
	Game.forced_seed = 4
	get_tree().change_scene_to_file.call_deferred(SceneRouter.GAME)


func _process(_delta: float) -> void:
	var scene: Node = get_tree().current_scene
	if not scene is Game:
		return
	var game: Game = scene
	if not _started:
		_started = true
		_descend(game.sim)
		_last_usec = Time.get_ticks_usec()
	var measured: int = maxi(argument.to_int(), 60)
	if game.sim.state != MineSim.State.PLAYING:
		_report(game)
		return
	if game.overlay() is RelicPopup:
		var popup: RelicPopup = game.overlay()
		popup.close()
	_drive(game)
	var now: int = Time.get_ticks_usec()
	_frame += 1
	if _frame == WARMUP_FRAMES:
		_watch.slowest_msec = 0.0
	if _frame > WARMUP_FRAMES:
		_frame_usec.append(now - _last_usec - _bot_usec)
		_bot_total += _bot_usec
		_most_particles = maxi(_most_particles, game.view.fx.alive_count())
		var screen: RID = get_viewport().get_viewport_rid()
		_draw_msec += Vector2(
			RenderingServer.viewport_get_measured_render_time_cpu(screen),
			RenderingServer.viewport_get_measured_render_time_gpu(screen)
		)
		_parts_usec += _watch.last_parts
	_last_usec = now
	if _frame >= WARMUP_FRAMES + measured:
		_report(game)


## Plays the sim ahead without drawing until the miner is deep in the Magnet Vault on a long cable.
func _descend(sim: MineSim) -> void:
	sim.goal_layer = 9
	sim.begin_at_station(2)
	for tick: int in WARM_TICKS:
		if sim.depth() >= DEEP_ENOUGH or sim.state != MineSim.State.PLAYING:
			break
		sim.air = float(sim.gear.air_ticks)
		_bot.decide(sim)
		sim.step(_bot.move, _bot.reel, false, false)


## The bot holds the same input actions a player would; the blasts are forced.
func _drive(game: Game) -> void:
	var sim: MineSim = game.sim
	sim.air = float(sim.gear.air_ticks)
	var before: int = Time.get_ticks_usec()
	_bot.decide(sim)
	_bot_usec = Time.get_ticks_usec() - before
	FrameWatch.exclude(before)
	for direction: Vector2i in DIRECTIONS:
		_hold(DIRECTIONS[direction], direction == _bot.move)
	_hold(&"action_primary", _bot.reel)
	if _frame > WARMUP_FRAMES and _frame % BLAST_EVERY == 0 and not sim.at_surface():
		sim.bombs.append(Vector3i(sim.cell.x, sim.cell.y, 1))
		_blasts += 1


func _hold(action: StringName, pressed: bool) -> void:
	if pressed and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not pressed and Input.is_action_pressed(action):
		Input.action_release(action)


func _report(game: Game) -> void:
	set_process(false)
	for direction: Vector2i in DIRECTIONS:
		_hold(DIRECTIONS[direction], false)
	_hold(&"action_primary", false)
	if _frame_usec.is_empty():
		printerr("BENCH: the descent ended before anything was measured")
		get_tree().quit(1)
		return
	var sorted: Array = Array(_frame_usec)
	sorted.sort()
	var total: int = 0
	for value: int in _frame_usec:
		total += value
	var average_ms: float = float(total) / float(_frame_usec.size()) / 1000.0
	var p95: int = sorted[int(float(sorted.size()) * 0.95)]
	var worst: int = sorted[sorted.size() - 1]
	var window: Vector2i = get_window().size
	print(
		(
			"BENCH frames=%d window=%dx%d blasts=%d depth=%d corners=%d most_particles=%d"
			% [
				_frame_usec.size(),
				window.x,
				window.y,
				_blasts,
				game.sim.depth(),
				game.sim.rope.total_corners(),
				_most_particles
			]
		)
	)
	print("BENCH frame ms: avg=%.3f p95=%.3f max=%.3f" % [average_ms, p95 / 1000.0, worst / 1000.0])
	var over: int = 0
	for value: int in _frame_usec:
		if value > 16667:
			over += 1
	print("BENCH frames over 16.7 ms: %d (worst at frame %d)" % [over, _frame_usec.find(worst)])
	print("BENCH worst frame: %s" % _watch.slowest_frame)
	print(
		(
			"BENCH bot thinking, not counted: %.3f ms a frame"
			% (_bot_total / 1000.0 / _frame_usec.size())
		)
	)
	var drawing: Vector2 = _draw_msec / float(_frame_usec.size())
	print("BENCH drawing: %.2f ms processor, %.2f ms card" % [drawing.x, drawing.y])
	var parts: Vector4 = _parts_usec / 1000.0 / float(_frame_usec.size())
	print(
		(
			"BENCH parts: scripts %.2f, to draw %.2f, draw %.2f, after %.2f ms"
			% [parts.x, parts.y, parts.z, parts.w]
		)
	)
	print("BENCH avg fps: %.1f" % (1000.0 / maxf(average_ms, 0.001)))
	print(
		(
			"BENCH monitors: process_ms=%.3f nodes=%d draw_calls=%d static_mem_mb=%.1f"
			% [
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			]
		)
	)
	get_tree().quit(0)
