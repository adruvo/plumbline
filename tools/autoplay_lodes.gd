extends "res://tools/autoplay_rigging.gd"
## The lodes of the rigging: a lump of every layer as it is seen from the shaft, tied and on its way
## up, a seam, and a hunter that goes for the line under a lump.


func _rigging(only: String) -> void:
	await super(only)
	if only.is_empty() or only == "lodes":
		for layer: int in range(LodeTable.FIRST_LAYER, 6):
			await _lump_shots(layer)
		await _seam_shots()
	if only.is_empty() or only == "hunter":
		await _hunter_shots()


## A mine with a lode in it, and the miner in the shaft beside it. The corner of the room comes back
## in spot.
func _mine_with_a_lode(layer: int, is_seam: bool, spot: Array[Vector2i]) -> MineSim:
	for number: int in range(1, 30):
		var levels: Dictionary = RIG_LEVELS.duplicate()
		levels["cable"] = 3
		var sim: MineSim = MineSim.new(number, levels, MineWorld.generate_charted(number))
		sim.goal_layer = 9
		if layer > 2:
			sim.begin_at_station(layer - 2)
		sim.max_depth = maxi(sim.anchor.y, 0) + 34
		if not RigLodes.lay_out(sim, is_seam, sim.max_depth):
			continue
		var room: Vector4i = sim.rooms[-1]
		if _walk_to(sim, Vector2i(sim.anchor.x, room.z + 1)):
			spot.append(Vector2i(room.y, room.z))
			return sim
	_check(false, "a mine with a lode in layer %d" % layer)
	return null


func _lump_shots(layer: int) -> void:
	var spot: Array[Vector2i] = []
	var sim: MineSim = _mine_with_a_lode(layer, false, spot)
	if sim == null:
		return
	var game: Game = await _continue_with(sim, _rig_owner(CableTable.LINE))
	if game == null:
		return
	await _wait(1.0)
	await _shot("lode_%d_shaft" % layer)
	var cell: Vector2i = game.sim.rigging.lodes.lumps[0].cell
	_go_in(game.sim, spot[0], cell)
	_check(game.sim.cell == cell, "he stands at the lump of layer %d" % layer)
	await _wait(0.5)
	await _shot("lode_%d_there" % layer)
	await _key(KEY_SHIFT)
	await _wait(0.4)
	await _key(KEY_SHIFT)
	await _wait(0.6)
	_check(game.sim.rigging.loads.all.size() == 1, "the lump of layer %d hangs" % layer)
	await _shot("lode_%d_hangs" % layer)
	await _wait(1.6)
	await _shot("lode_%d_climbs" % layer)
	await _leave_to_menu()


## Over the room to its door and through its open cells to a place in it.
func _go_in(sim: MineSim, corner: Vector2i, goal: Vector2i) -> void:
	var from: Dictionary[Vector2i, Vector2i] = {goal: goal}
	var queue: Array[Vector2i] = [goal]
	var top: Vector2i = goal
	for at: Vector2i in queue:
		if at.y == corner.y:
			top = at
			break
		for way: Vector2i in MineSim.DIRS:
			var next: Vector2i = at + way
			if not from.has(next) and not sim.world.is_solid(next.x, next.y):
				from[next] = at
				queue.append(next)
	var over: Vector2i = Vector2i(top.x, corner.y - 1)
	for x: int in range(mini(sim.cell.x, over.x), maxi(sim.cell.x, over.x) + 1):
		sim.world.set_tile(x, over.y, Tiles.EMPTY)
	while sim.cell.y > over.y:
		_step_to(sim, sim.cell + Vector2i.UP)
	while sim.cell.x != over.x:
		_step_to(sim, sim.cell + Vector2i(signi(over.x - sim.cell.x), 0))
	var at: Vector2i = top
	_step_to(sim, at)
	for step: int in 60:
		if at == goal:
			break
		at = from[at]
		_step_to(sim, at)
	sim.air = float(sim.gear.air_ticks)


func _seam_shots() -> void:
	var spot: Array[Vector2i] = []
	var sim: MineSim = _mine_with_a_lode(2, true, spot)
	if sim == null:
		return
	var game: Game = await _continue_with(sim, _rig_owner(CableTable.LINE))
	if game == null:
		return
	await _wait(1.0)
	await _shot("lode_seam_shaft")
	_go_in(game.sim, spot[0], spot[0] + Vector2i(2, 3))
	await _wait(0.6)
	await _shot("lode_seam_in")
	await _leave_to_menu()


## It sleeps beside the line, hears the lump, comes and gnaws. He stands at the lower end.
func _hunter_shots() -> void:
	var sim: MineSim = _rig_mine(CableTable.LINE)
	sim.rigging.lodes.put(sim.cell, RigLoads.pieces([0, 0, 6, 8]))
	var game: Game = await _continue_with(sim, _rig_owner(CableTable.LINE))
	if game == null:
		return
	await _wait(0.6)
	await _key(KEY_SHIFT)
	await _wait(0.3)
	await _key(KEY_SHIFT)
	game.sim.tales.hunter.sleep_at(game.sim.cell + Vector2i(4, -3), HunterTable.Kind.MOLE, 2)
	# After it, up the line, to see it come.
	_set_action(&"action_primary", true)
	for frame: int in 2000:
		if game.sim.cell.y <= 17:
			break
		await get_tree().process_frame
	_release_all()
	for step: int in 10:
		await _wait(0.4)
		await _shot("rig_hunter_%d" % step)
	await _leave_to_menu()
