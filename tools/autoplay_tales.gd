extends "res://tools/autoplay_yard.gd"
## The trips after the first five: for every tale of TaleTable what the keeper says about it,
## the thing itself as the miner comes near, and what comes of it. "tales_mole,flood" are only
## some of them.

const TALE_SEED: int = 43
## Winch the trip begins at, by layer.
const TALE_WINCH: PackedInt32Array = [0, 0, 1, 2, 3]
## Tiles the miner stands away from the thing.
const TALE_GAP: int = 3
## Two rows over the place where the ground starts to do something.
const TALE_ROWS: Dictionary[int, int] = {
	TaleTable.Tale.FLOOD: MineWorld.LAYER2_ROW - 1,
	TaleTable.Tale.ERUPTION: MineWorld.KILN_ROW + 3,
	TaleTable.Tale.STILL: MineWorld.VAULT_ROW,
	TaleTable.Tale.DRIFT: MineWorld.VAULT_ROW + GroundRules.DRIFT_ROWS - 2,
	TaleTable.Tale.GUIDE: MineWorld.LIVING_ROW + 3,
	TaleTable.Tale.BREATH: MineWorld.LIVING_ROW + GroundRules.BREATH_ROWS - 2,
}


func _tales(only: String) -> void:
	for tale: int in range(TaleTable.OPENINGS, TaleTable.COUNT):
		var id: String = TaleTable.id_of(tale)
		if not only.is_empty() and not only.split(",").has(id):
			continue
		print("AUTOPLAY: tale %s" % id)
		var game: Game = await _continue_with(_tale_mine(tale), _tale_profile(tale))
		if game == null:
			return
		await _wait(0.9)
		await _shot("tale_%s_keeper" % id)
		await _leave_to_menu()
		var there: MineSim = _tale_mine(tale)
		_go_near(there, tale)
		game = await _continue_with(there, _tale_profile(tale))
		if game == null:
			return
		await _wait(0.3)
		await _shot("tale_%s_near" % id)
		await _meet_tale(game, tale)
		await _leave_to_menu()


func _tale_profile(tale: int) -> Profile:
	var profile: Profile = _veteran()
	profile.first_dives = TaleTable.OPENINGS
	profile.deepest_layer = TaleTable.layer_of(tale)
	profile.total_sold = 900
	return profile


## A mine whose next trip tells this tale, the miner at the winch.
func _tale_mine(tale: int) -> MineSim:
	var began: int = Time.get_ticks_usec()
	var layer: int = TaleTable.layer_of(tale)
	var levels: Dictionary = {"cable": 3, "drill": 1} if layer < 3 else LATE_LEVELS
	var sim: MineSim = MineSim.new(TALE_SEED, levels, null, CableTable.LINE)
	sim.goal_layer = 9
	if TALE_WINCH[layer - 1] > 0:
		sim.begin_at_station(TALE_WINCH[layer - 1])
	sim.tales.open = true
	sim.tales.trip = 7
	var rng: SimRng = SimRng.new(TALE_SEED + tale)
	_check(TaleRules.lay_out(sim, tale, layer, rng), "%s has room" % TaleTable.id_of(tale))
	sim.tales.now = tale
	sim.tales.told.append(tale)
	FrameWatch.exclude(began)
	return sim


## Digs his way to the thing and lets him walk it, without drawing.
func _go_near(sim: MineSim, tale: int) -> void:
	var began: int = Time.get_ticks_usec()
	var shaft: int = MineWorld.SHAFT_X
	var top: int = maxi(sim.anchor.y, 0)
	var goal: Vector2i = Vector2i(shaft, top + 9)
	if sim.tales.spot.x >= 0:
		goal = sim.tales.spot
		for room: Vector4i in sim.rooms:
			if room.x == TaleTable.room_of(tale):
				goal = TaleView.heart_of(room)
		goal.x -= signi(goal.x - shaft) * TALE_GAP
	elif TaleTable.is_hunter(tale):
		goal.y = maxi(sim.tales.hunter.at.y - 1, top + 3)
	elif TALE_ROWS.has(tale):
		goal.y = TALE_ROWS[tale]
	for y: int in range(top, goal.y + 1):
		sim.world.set_tile(shaft, y, Tiles.EMPTY)
	var side: int = signi(goal.x - shaft)
	for x: int in range(shaft, goal.x + side, side) if side != 0 else []:
		if sim.world.is_solid(x, goal.y):
			sim.world.set_tile(x, goal.y, Tiles.EMPTY)
	for tick: int in 6000:
		var arrived: bool = sim.cell == goal
		if arrived and sim.move_left == 0:
			break
		var way: Vector2i = Vector2i.DOWN if sim.cell.y < goal.y else Vector2i(side, 0)
		if arrived:
			way = Vector2i.ZERO
		sim.air = float(sim.gear.air_ticks)
		sim.heat = 0.0
		sim.step(way, false, false, false)
		sim.events.clear()
	sim.air = float(sim.gear.air_ticks)
	FrameWatch.exclude(began)


func _meet_tale(game: Game, tale: int) -> void:
	var sim: MineSim = game.sim
	var id: String = TaleTable.id_of(tale)
	if TaleTable.is_hunter(tale):
		await _meet_hunter(game, id)
		return
	var side: Vector2i = Vector2i(signi(sim.tales.spot.x - MineWorld.SHAFT_X), 0)
	var action: StringName = &"move_down"
	if sim.tales.spot.x >= 0:
		action = &"move_right" if side.x > 0 else &"move_left"
	if tale == TaleTable.Tale.FOUNDRY:
		sim.cargo[Tiles.ore_index(Tiles.COPPER)] = sim.gear.bag_size
	_set_action(action, true)
	await _bot_wait(func() -> bool: return sim.tales.met)
	await _wait(1.2 if TALE_ROWS.has(tale) else 0.25)
	_release_all()
	await _shot("tale_%s_met" % id)
	await _wait(2.7)
	await _shot("tale_%s_after" % id)


## He drills down until it hears him, and it comes.
func _meet_hunter(game: Game, id: String) -> void:
	var hunter: MineHunter = game.sim.tales.hunter
	_set_action(&"move_down", true)
	await _bot_wait(func() -> bool: return hunter.mood > MineHunter.Mood.SLEEP)
	_check(hunter.mood > MineHunter.Mood.SLEEP, "%s hears the drill" % id)
	await _wait(0.4)
	await _shot("tale_%s_wakes" % id)
	await _bot_wait(func() -> bool: return hunter.mood == MineHunter.Mood.LUNGE)
	_release_all()
	await _wait(0.4)
	await _shot("tale_%s_ready" % id)
	await _bot_wait(func() -> bool: return hunter.mood == MineHunter.Mood.FLEE)
	await _wait(0.15)
	await _shot("tale_%s_bites" % id)
