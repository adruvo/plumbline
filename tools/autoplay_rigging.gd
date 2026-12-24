extends "res://tools/autoplay_tools.gd"
## The rigging: the old line in the hoist room and the first own hitch, the hoist, a weight that
## saws, a line that parts, and twelve lines at once.

const RIG_LEVELS: Dictionary = {
	"cable": 5, "drill": 5, "tank": 5, "bag": 3, "lamp": 3, "winch": 3, "pitons": 3, "rig": 3
}


func _rigging(only: String) -> void:
	if only.is_empty() or only == "old":
		await _old_line_shots()
	if only.is_empty() or only == "tie":
		for cable: int in CableTable.COUNT if only.is_empty() else 1:
			await _tie_shots(cable)
	if only.is_empty() or only == "weight":
		await _weight_shots()
	if only.is_empty() or only == "many":
		await _many_lines()
	if only == "film":
		await _rig_film()


## The room of the old line: walk in, the lines join, slide down it.
func _old_line_shots() -> void:
	var sim: MineSim = _mine_with_the_old_line()
	if sim == null:
		_check(false, "a mine with the old line and a way to it")
		return
	var digger: Profile = _tool_owner()
	digger.feats.assign(AchievementTable.IDS)
	var game: Game = await _continue_with(sim, digger)
	if game == null:
		return
	await _shot("rig_old_line")
	await _hold(&"move_down", 0.35)
	await _wait(0.4)
	await _shot("rig_old_joined")
	_check(game.sim.rigging.old == null, "the old line has joined")
	_set_action(&"move_down", true)
	for step: int in 3:
		await _wait(0.5)
		await _shot("rig_old_ride_%d" % step)
	_release_all()
	_set_action(&"action_primary", true)
	await _wait(2.4)
	await _shot("rig_old_up")
	await _wait(1.6)
	_release_all()
	await _leave_to_menu()


func _mine_with_the_old_line() -> MineSim:
	var levels: Dictionary = RIG_LEVELS.duplicate()
	levels["rig"] = 0
	for number: int in range(1, 30):
		var world: MineWorld = MineWorld.generate_charted(number)
		var sim: MineSim = MineSim.new(number, levels, world, CableTable.LINE)
		sim.goal_layer = 9
		RigFinds.lay_out(sim)
		var deep: bool = sim.rigging.old != null and sim.rigging.old.way[0].y >= 12
		if deep and _walk_to(sim, sim.rigging.old.way[0] + Vector2i.UP):
			return sim
	return null


func _rig_mine(cable: int) -> MineSim:
	var sim: MineSim = MineSim.new(43, RIG_LEVELS, null, cable)
	sim.goal_layer = 9
	var way: Array[Vector2i] = []
	for y: int in range(1, 13):
		way.append(Vector2i(MineWorld.SHAFT_X, y))
	for x: int in range(1, 6):
		way.append(Vector2i(MineWorld.SHAFT_X + x, 12))
	for y: int in range(13, 21):
		way.append(Vector2i(MineWorld.SHAFT_X + 5, y))
	for cell: Vector2i in way:
		sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	for cell: Vector2i in way:
		_step_to(sim, cell)
	sim.events.clear()
	return sim


## Lets him walk to the cell beside him without drawing.
func _step_to(sim: MineSim, cell: Vector2i) -> void:
	for tick: int in 300:
		if sim.cell == cell and sim.move_left == 0:
			return
		sim.air = float(sim.gear.air_ticks)
		sim.heat = 0.0
		sim.step((cell - sim.cell).sign(), false, false, false)


## Piton, tie, weight, untie: the four presses, and a bag on the hoist.
func _tie_shots(cable: int) -> void:
	var id: String = CableTable.IDS[cable]
	var game: Game = await _continue_with(_rig_mine(cable), _rig_owner(cable))
	if game == null:
		return
	await _wait(0.6)
	await _key(KEY_SHIFT)
	await _wait(0.7)
	await _shot("rig_%s_piton" % id)
	await _key(KEY_SHIFT)
	await _wait(0.5)
	_check(game.sim.rigging.lines.size() == 1, "%s: the line is tied" % id)
	await _shot("rig_%s_tied" % id)
	await _hold(&"move_right", 1.3)
	await _shot("rig_%s_off_the_line" % id)
	await _back_to_the_line(game)
	game.sim.cargo[Tiles.ore_index(Tiles.GOLD)] = 9
	if cable != CableTable.GLASS:
		await _key(KEY_R)
		await _shot("rig_%s_hoist" % id)
		_check(game.sim.cargo_count() == 0, "%s: the hoist has the bag" % id)
	game.sim.cargo[Tiles.ore_index(Tiles.COPPER)] = 9
	await _wait(0.4)
	await _key(KEY_SHIFT)
	await _wait(0.6)
	await _shot("rig_%s_weight" % id)
	_set_action(&"action_primary", true)
	await _wait(0.8)
	await _shot("rig_%s_ride_up" % id)
	_release_all()
	await _leave_to_menu()


func _back_to_the_line(game: Game) -> void:
	_set_action(&"move_left", true)
	for frame: int in 2000:
		if game.sim.rigging.is_rail(game.sim.cell):
			break
		await get_tree().process_frame
	_release_all()
	await _wait(0.4)


## A line that saws through what it lies on, and one that parts.
func _weight_shots() -> void:
	var sim: MineSim = _rig_mine(CableTable.LINE)
	for x: int in range(1, 5):
		sim.world.set_tile(MineWorld.SHAFT_X + x, 13, Tiles.CLAY)
	sim.cargo[Tiles.ore_index(Tiles.COPPER)] = 12
	var game: Game = await _continue_with(sim, _rig_owner(CableTable.LINE))
	if game == null:
		return
	for press: int in 3:
		await _key(KEY_SHIFT)
		await _wait(0.6)
	_check(game.sim.rigging.lines[0].has_weight(), "the ore hangs on the line")
	# Up the line to where it lies on the rock: there it saws.
	_set_action(&"action_primary", true)
	for frame: int in 2000:
		if game.sim.cell.y <= 16:
			break
		await get_tree().process_frame
	_release_all()
	for step: int in 8:
		await _shot("rig_saw_%d" % step)
		await _wait(0.45)
	var sawn: int = game.sim.tally.get("rig_sawn", 0)
	_check(sawn > 0, "the weight saws")
	await _hold(&"move_down", 0.8)
	await _shot("rig_sack")
	var line: FixedLine = game.sim.rigging.lines[0]
	RigRules.part(game.sim, line, line.way[9], MineRigging.Sign.PARTED)
	await _wait(0.3)
	await _shot("rig_parted")
	await _leave_to_menu()


## Twelve lines, and how long a frame takes with them and without.
func _many_lines() -> void:
	var sim: MineSim = twelve_lines()
	var game: Game = await _continue_with(sim, _rig_owner(CableTable.LINE))
	if game == null:
		return
	await _wait(0.8)
	await _shot("rig_twelve")
	print("AUTOPLAY: twelve lines %s" % await _frame_time(game))
	print("AUTOPLAY: %s" % await _cost_of_the_picture(game))
	for line: FixedLine in game.sim.rigging.lines.duplicate():
		game.sim.rigging.lines.erase(line)
	game.sim.rigging.renew(game.sim)
	await _wait(0.8)
	print("AUTOPLAY: no lines %s" % await _frame_time(game))
	await _leave_to_menu()


## What the picture of the lines costs the processor and the card, in microseconds as the renderer
## counts them: with a part of it and without it by turns, so that whatever else the computer does
## falls on both.
func _cost_of_the_picture(game: Game) -> String:
	var rig: RigView = game.find_children("*", "RigView", true, false)[0]
	var said: PackedStringArray = PackedStringArray()
	var port: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(port, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var irons: Array[CanvasItem] = []
	irons.assign(rig.find_children("*", "RigIronView", true, false))
	var lines: Array[CanvasItem] = []
	lines.assign(rig.find_children("*", "RigLineView", true, false))
	var parts: Dictionary[String, Array] = {"all": [rig], "irons": irons, "lines": lines}
	for part: String in parts:
		var gaps: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
		for turn: int in 30:
			var with_it: PackedVector2Array = await _render_times(port, parts[part], true)
			var without: PackedVector2Array = await _render_times(port, parts[part], false)
			gaps[0].append(_half(with_it, 0) - _half(without, 0))
			gaps[1].append(_half(with_it, 1) - _half(without, 1))
		gaps[0].sort()
		gaps[1].sort()
		said.append("%s %.0f + %.0f" % [part, gaps[0][15] * 1000.0, gaps[1][15] * 1000.0])
		for item: CanvasItem in parts[part]:
			item.visible = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	RenderingServer.viewport_set_measure_render_time(port, false)
	var began: int = Time.get_ticks_usec()
	for call: int in 200:
		rig.advance(rig.clock + 0.001)
	said.append("script %.0f" % (float(Time.get_ticks_usec() - began) / 200.0))
	return "twelve lines cost, processor + card in us a frame: %s" % ", ".join(said)


func _render_times(port: RID, items: Array, shown: bool) -> PackedVector2Array:
	for item: CanvasItem in items:
		item.visible = shown
	var took: PackedVector2Array = PackedVector2Array()
	for frame: int in 24:
		await get_tree().process_frame
		if frame < 6:
			continue
		var cpu: float = RenderingServer.viewport_get_measured_render_time_cpu(port)
		var card: float = RenderingServer.viewport_get_measured_render_time_gpu(port)
		took.append(Vector2(cpu, card))
	return took


static func _half(took: PackedVector2Array, axis: int) -> float:
	var row: PackedFloat32Array = PackedFloat32Array()
	for pair: Vector2 in took:
		row.append(pair[axis])
	row.sort()
	return row[row.size() / 2]


func _frame_time(game: Game) -> String:
	var took: PackedInt32Array = PackedInt32Array()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for frame: int in 600:
		var at: int = Time.get_ticks_usec()
		await get_tree().process_frame
		took.append(Time.get_ticks_usec() - at)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	took.sort()
	var spent: int = 0
	for turn: int in 60:
		var began: int = Time.get_ticks_usec()
		for tick: int in 10:
			game.sim.air = float(game.sim.gear.air_ticks)
			game.sim.step(Vector2i.ZERO, false, false, false)
		spent += Time.get_ticks_usec() - began
		await get_tree().process_frame
	return (
		"frame %.2f ms middle, %.2f of the slowest hundredth; sim %.1f us a tick"
		% [float(took[300]) / 1000.0, float(took[594]) / 1000.0, float(spent) / 600.0]
	)


## A shaft with a gallery on both sides every two rows, each with a line of its own.
static func twelve_lines() -> MineSim:
	var levels: Dictionary = RIG_LEVELS.duplicate()
	levels["pitons"] = 9
	var sim: MineSim = MineSim.new(43, levels, null, CableTable.LINE)
	sim.goal_layer = 9
	sim.blind = true
	sim.pitons_left = 40
	sim.gear.cable_length = 900.0
	for number: int in 12:
		var side: int = 1 if number % 2 == 0 else -1
		var row: int = 6 + number / 2 * 3
		for y: int in range(1, row + 1):
			sim.world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
		for x: int in 7:
			sim.world.set_tile(MineWorld.SHAFT_X + side * x, row, Tiles.EMPTY)
		_drive(sim, Vector2i(MineWorld.SHAFT_X, row))
		_drive(sim, Vector2i(MineWorld.SHAFT_X + side * 6, row))
		sim.step(Vector2i.ZERO, false, true, false)
		sim.step(Vector2i.ZERO, false, true, false)
		_drive(sim, Vector2i(MineWorld.SHAFT_X, row))
	sim.events.clear()
	return sim


static func _drive(sim: MineSim, goal: Vector2i) -> void:
	for tick: int in 4000:
		if sim.cell == goal and sim.move_left == 0:
			return
		sim.air = float(sim.gear.air_ticks)
		sim.heat = 0.0
		var off: Vector2i = goal - sim.cell
		var way: Vector2i = Vector2i(signi(off.x), 0) if off.x != 0 else Vector2i(0, signi(off.y))
		if off.y != 0 and sim.world.is_solid(sim.cell.x + signi(off.x), sim.cell.y):
			way = Vector2i(0, signi(off.y))
		sim.step(way, false, false, false)


## One dive at the speed of the game, for godot --write-movie.
func _rig_film() -> void:
	var sim: MineSim = _rig_mine(CableTable.LINE)
	for x: int in range(1, 5):
		sim.world.set_tile(MineWorld.SHAFT_X + x, 13, Tiles.CLAY)
	var game: Game = await _continue_with(sim, _rig_owner(CableTable.LINE))
	if game == null:
		return
	await _wait(0.8)
	await _key(KEY_SHIFT)
	await _wait(1.0)
	await _key(KEY_SHIFT)
	await _wait(1.2)
	await _hold(&"move_right", 2.4)
	await _back_to_the_line(game)
	game.sim.cargo[Tiles.ore_index(Tiles.GOLD)] = 9
	await _wait(0.6)
	await _key(KEY_R)
	await _wait(1.4)
	_set_action(&"action_primary", true)
	await _wait(3.6)
	_release_all()
	await _wait(0.8)
	_set_action(&"move_down", true)
	for frame: int in 2000:
		if game.sim.cell == game.sim.rigging.lines[0].hitch():
			break
		await get_tree().process_frame
	_release_all()
	game.sim.cargo[Tiles.ore_index(Tiles.COPPER)] = 9
	await _wait(1.4)
	await _key(KEY_SHIFT)
	await _wait(1.0)
	await _hold(&"move_right", 0.9)
	await _wait(3.0)
	await _back_to_the_line(game)
	_set_action(&"action_primary", true)
	await _wait(2.6)
	_release_all()
	await _wait(0.6)
	await _leave_to_menu()


func _rig_owner(cable: int) -> Profile:
	var profile: Profile = _tool_owner()
	profile.take_cable(cable)
	# He has earned them all: no banner lies over what is to be seen.
	profile.feats.assign(AchievementTable.IDS)
	return profile
