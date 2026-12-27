extends "res://tools/autoplay_tales.gd"
## The board at the winch: for every kind of job the two slips, the bot on its way with it, and what
## comes of it. "jobs_star,bell" are only some of them, "jobs_film_star" takes a picture every
## quarter of a second from the choice to the pay, "jobs_landing" is the winch over the shale.

const JOB_SEED: int = 11
const JOB_SECONDS: float = 150.0
const JOB_FILM_STEP: float = 0.25
const JOB_LEVELS: Dictionary = {
	"cable": 4, "drill": 3, "tank": 4, "winch": 2, "lamp": 1, "pitons": 2, "runner": 1, "fork": 1
}

var _film_left: float = 0.0


func _jobs(only: String) -> void:
	if only.is_empty() or only == "landing":
		await _landing()
	var film: bool = only.begins_with("film_")
	var wanted: PackedStringArray = only.trim_prefix("film_").split(",", false)
	for kind: int in JobTable.COUNT:
		var id: String = JobTable.id_of(kind)
		if not wanted.is_empty() and not wanted.has(id):
			continue
		print("AUTOPLAY: job %s" % id)
		await _one_job(kind, film)


func _one_job(kind: int, film: bool) -> void:
	var id: String = JobTable.id_of(kind)
	var began: int = Time.get_ticks_usec()
	var sim: MineSim = _job_mine(kind)
	FrameWatch.exclude(began)
	_check(sim != null, "a mine has a place for %s" % id)
	if sim == null:
		return
	var profile: Profile = _veteran()
	profile.first_dives = TaleTable.OPENINGS
	profile.total_sold = 900
	profile.jobs_known = PackedInt32Array(range(JobTable.COUNT))
	var game: Game = await _continue_with(sim, profile)
	if game == null:
		return
	await _wait(0.8)
	await _shot("job_%s_board" % id)
	var slip: JobSlip = game.sim.board.slips[0]
	# A real key: an action pressed from here would come too late in its frame to be seen.
	await _key(KEY_R)
	await _wait(0.3)
	_check(game.sim.board.job() == slip, "the slip of %s is taken" % id)
	await _shot("job_%s_taken" % id)
	var signs: Dictionary[int, bool] = {}
	var watch: Callable = func() -> void:
		for event: Vector4i in game.sim.events:
			if event.x == MineSim.Ev.JOB and not signs.has(event.w):
				signs[event.w] = true
				_pending_shot = "job_%s_%s" % [id, str(JobRules.Sign.keys()[event.w]).to_lower()]
		_film_left -= get_process_delta_time()
		if film and _film_left <= 0.0:
			_film_left = JOB_FILM_STEP
			_pending_shot = "film_%s" % id
	# On his way, before he is there.
	await _bot_play(func() -> bool: return game.sim.cell.y >= 5, 20.0, watch)
	await _shot("job_%s_way" % id)
	await _bot_play(func() -> bool: return game.sim.board.job() == null, JOB_SECONDS, watch)
	await _climb_out(game)
	await _wait(0.4)
	await _shot("job_%s_home" % id)
	var end: String = "done" if game.sim.board.last_won else "not done"
	print("AUTOPLAY: job %s %s, paid %d" % [id, end, game.sim.board.last_pay])
	await _leave_to_menu()


## The first mine that can hold this job, on its board beside another one.
func _job_mine(kind: int) -> MineSim:
	var kit: Dictionary = JOB_LEVELS.duplicate()
	if kind >= JobTable.Kind.LUMP:
		kit[String(RigTable.ID)] = RigTable.HOIST
	for number: int in 20:
		var world: MineWorld = MineWorld.generate_career(JOB_SEED + number, NatureTable.PLAIN)
		var sim: MineSim = MineSim.new(world.seed_value, kit, world, CableTable.LINE)
		sim.goal_layer = 9
		sim.tales.open = true
		sim.tales.trip = 7
		var rng: SimRng = SimRng.new(world.seed_value)
		for step: int in [0, 4, 5, 6, 7]:
			var one: int = posmod(kind + step, JobTable.COUNT)
			var slip: JobSlip = JobPlaces.prepare(sim, one, 2, rng)
			if slip == null:
				slip = JobPlaces.prepare(sim, one, 1, rng)
			var more: bool = sim.board.slips.size() < JobTable.SLIPS
			if slip != null and more and not sim.board.meets(slip):
				sim.board.slips.append(slip)
		if sim.board.slips.size() == JobTable.SLIPS and sim.board.slips[0].kind == kind:
			return sim
	return null


func _landing() -> void:
	var began: int = Time.get_ticks_usec()
	var world: MineWorld = MineWorld.generate_career(JOB_SEED, NatureTable.PLAIN)
	var sim: MineSim = MineSim.new(JOB_SEED, {"cable": 2, "tank": 2}, world, CableTable.LINE)
	sim.goal_layer = 9
	sim.tales.open = true
	sim.tales.trip = 7
	for y: int in MineWorld.LANDING.y - 3:
		sim.world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
	for tick: int in 3000:
		if sim.cell.y >= MineWorld.LANDING.y - 4:
			break
		sim.step(Vector2i.DOWN, false, false, false)
		sim.events.clear()
	sim.air = float(sim.gear.air_ticks)
	sim.cargo[0] = 4
	FrameWatch.exclude(began)
	var game: Game = await _continue_with(sim, _veteran())
	if game == null:
		return
	await _shot("landing_over")
	_set_action(&"move_down", true)
	await _bot_wait(func() -> bool: return game.sim.landing)
	await _wait(0.5)
	_release_all()
	_check(game.sim.landing, "the landing is reached")
	await _shot("landing_reached")
	await _wait(3.0)
	await _shot("landing_board")
	await _leave_to_menu()
