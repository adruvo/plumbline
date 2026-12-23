extends "res://tools/autoplay_deep.gd"
## Charts, natures and what came with them: the choice of a mine, the bot in every nature,
## the choice between two relics, the newer rooms, nests, and the cables that live.

const CHART_LEVELS: Dictionary = {
	"cable": 6,
	"drill": 5,
	"tank": 5,
	"bag": 2,
	"winch": 4,
	"grease": 3,
	"lamp": 4,
	"jacket": 2,
	"sheath": 1
}


func _old_hand(cable: int = CableTable.LINE) -> Profile:
	var profile: Profile = _veteran(cable)
	profile.money = 9000
	profile.deepest_layer = 5
	profile.hearts = 1
	profile.orders_done = 3
	profile.levels = CHART_LEVELS.duplicate()
	profile.hints_seen.assign(["TIP_START", "TIP_ORE", "TIP_CABLE"])
	return profile


## The charts in both languages, one picked by hand, and the start of its mine.
func _charts() -> void:
	var profile: Profile = _old_hand()
	Save.data["mine"] = profile.to_dict()
	Save.data["run"] = {}
	Save.data["trial"] = {}
	await _focus_menu("Play")
	await _key(KEY_ENTER)
	await _wait(1.8)
	var game: Game = _game()
	if game == null or not game.overlay() is ChartScreen:
		_fail("the charts are on the table")
		return
	var screen: ChartScreen = game.overlay()
	_check(screen.is_drawn(), "the charts are drawn")
	await _shot("charts")
	Settings.set_language("sk")
	screen.redraw()
	await _wait(1.0)
	await _shot("charts_slovak")
	Settings.set_language("en")
	_check(screen.is_drawn(), "the other charts are drawn")
	_check(profile.money - game.profile.money == PaidHelp.REDRAW_PRICE, "other charts cost money")
	await _key(KEY_RIGHT)
	var picked: Chart = screen.charts[1]
	await _key(KEY_ENTER)
	await _wait(0.8)
	_check(game.overlay() is CableScreen, "the cable is chosen after the chart")
	await _shot("charts_cable")
	await _key(KEY_ENTER)
	await _wait(0.8)
	_check(game.sim.order == picked.order, "the order of the chart is in the mine")
	await _shot("charts_order")
	await _leave_to_menu()
	for nature: int in range(1, NatureTable.COUNT):
		await _nature(nature)


## The bot goes through one mine of a nature from the Ember Hall down.
func _nature(nature: int) -> void:
	var cable: int = [0, 1, 5, 4, 2, 3, 4][nature]
	var id: String = NatureTable.IDS[nature]
	print("AUTOPLAY: the %s mine on the %s" % [id, CableTable.IDS[cable]])
	var world: MineWorld = MineWorld.generate_charted(70 + nature, nature)
	var start: MineSim = MineSim.new(70 + nature, CHART_LEVELS, world, cable)
	start.goal_layer = 5
	start.order = NatureTable.ORDERS[nature][0]
	start.relics_open = 10
	if nature != NatureTable.FAULTED:
		start.begin_at_station()
	var game: Game = await _continue_with(start, _old_hand(cable))
	if game == null:
		return
	var shots: Dictionary[String, bool] = {}
	Engine.time_scale = 2.0
	var first: int = game.sim.depth()
	# The bot sells on the way: 46 rows take it up to four minutes of game time.
	await _bot_play(
		func() -> bool:
			return game.sim.state != MineSim.State.PLAYING or game.sim.depth() > first + 46,
		130.0,
		func() -> void: _nature_shots(game, shots, id, first)
	)
	Engine.time_scale = 1.0
	if game.sim.state == MineSim.State.PLAYING:
		await _leave_to_menu()
		return
	await _wait(2.4)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(1.5)
	await _expect_scene("MainMenu")


func _nature_shots(game: Game, shots: Dictionary[String, bool], id: String, first: int) -> void:
	var sim: MineSim = game.sim
	var wanted: String = ""
	if sim.depth() > first + 14:
		wanted = "nature_%s" % id
	if sim.depth() > first + 32 and sim.rope.total_corners() >= 4:
		wanted = "nature_%s_deep" % id
	if sim.strand.rooted() >= 2:
		wanted = "nature_%s_roots" % id
	if sim.strand.stress > 0.3:
		wanted = "nature_%s_stress" % id
	if not sim.strand.gnaw.is_empty() and sim.strand.gnaw.values().max() > MineStrand.GNAW_WARN:
		wanted = "nature_%s_gnaw" % id
	for event: Vector4i in sim.events:
		if event.x == MineSim.Ev.ROOM and event.w >= 16:
			wanted = "nature_%s_room_%d" % [id, event.w]
	_want(wanted, shots)


## Every newer room, seen from its upper edge by a miner with a good lamp.
func _rooms(kinds: Array = range(RoomTable.SHAFT, RoomTable.KEEPSAKE)) -> void:
	for kind: int in kinds:
		var sim: MineSim = _at_room(kind)
		if sim == null:
			_fail("no mine holds the room %s" % RoomTable.name_key(kind))
			continue
		var game: Game = await _continue_with(sim, _old_hand())
		if game == null:
			return
		await _wait(0.8)
		await _shot("room_%s" % RoomTable.name_key(kind).trim_prefix("ROOM_").to_lower())
		await _leave_to_menu()


func _at_room(kind: int) -> MineSim:
	var began: int = Time.get_ticks_usec()
	var found: MineSim = null
	for world_seed: int in range(1, 60):
		var world: MineWorld = MineWorld.generate_charted(
			world_seed, NatureTable.PLAIN, PackedInt32Array([kind])
		)
		for room: Vector4i in world.rooms:
			if room.x != kind or found != null:
				continue
			var size: Vector2i = RoomTable.size(kind)
			var goal: Vector2i = Vector2i(room.y + size.x / 2, room.z - 1)
			found = _brought_to(world, goal, CableTable.LINE)
		if found != null:
			break
	FrameWatch.exclude(began)
	return found


## Digs a way to a cell from the nearest hall above it and lets the miner walk there.
func _brought_to(world: MineWorld, goal: Vector2i, cable: int) -> MineSim:
	var sim: MineSim = MineSim.new(world.seed_value, CHART_LEVELS, world, cable)
	sim.goal_layer = 9
	var number: int = 0
	for at: int in MineWorld.STATIONS.size():
		if MineWorld.STATIONS[at].y < goal.y:
			number = at + 1
	if number > 0:
		sim.begin_at_station(number)
	for y: int in range(maxi(sim.cell.y, 0), goal.y + 1):
		world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
	for x: int in range(mini(goal.x, MineWorld.SHAFT_X), maxi(goal.x, MineWorld.SHAFT_X) + 1):
		world.set_tile(x, goal.y, Tiles.EMPTY)
	for tick: int in 9000:
		if sim.cell == goal and sim.move_left == 0:
			break
		sim.air = float(sim.gear.air_ticks)
		sim.heat = 0.0
		var side: int = signi(goal.x - sim.cell.x)
		var way: Vector2i = Vector2i.DOWN if sim.cell.y < goal.y else Vector2i(side, 0)
		sim.step(way, false, false, false)
	sim.rocks.clear()
	sim.wobbles.clear()
	return sim


## A root line, a glass line with too many bends, and grubs at a cable that lies still.
func _strands() -> void:
	for cable: int in [CableTable.ROOT, CableTable.GLASS]:
		var began: int = Time.get_ticks_usec()
		var world: MineWorld = MineWorld.generate_charted(91)
		var sim: MineSim = MineSim.new(91, CHART_LEVELS, world, cable)
		sim.goal_layer = 9
		var row: int = 8
		for y: int in range(0, row + 1):
			world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
		var column: int = MineWorld.SHAFT_X
		var path: Array[Vector2i] = []
		for step: int in row + 1:
			path.append(Vector2i.DOWN)
		# A staircase: every step leaves a bend on the cable.
		for stair: int in 6 if cable == CableTable.ROOT else 2:
			var side: int = 1 if stair % 2 == 0 else -1
			for move: int in 3:
				path.append(Vector2i(side, 0))
				column += side
				world.set_tile(column, row, Tiles.EMPTY)
			for move: int in 2:
				path.append(Vector2i.DOWN)
				row += 1
				world.set_tile(column, row, Tiles.EMPTY)
		world.set_tile(column + 1, row, Tiles.NEST)
		for step: Vector2i in path:
			var from: Vector2i = sim.cell
			for tick: int in 90:
				sim.step(step if sim.cell == from else Vector2i.ZERO, false, false, false)
				sim.air = float(sim.gear.air_ticks)
				if sim.cell != from and sim.move_left == 0:
					break
		FrameWatch.exclude(began)
		var game: Game = await _continue_with(sim, _old_hand(cable))
		if game == null:
			return
		var id: String = CableTable.IDS[cable]
		await _wait(2.6 if cable == CableTable.ROOT else 0.2)
		await _shot("strand_%s" % id)
		await _wait(3.0)
		await _shot("strand_%s_gnawed" % id)
		await _leave_to_menu()
	var popup: RelicPopup = RelicPopup.new()
	popup.relics = PackedInt32Array([RelicTable.TROLLEY, RelicTable.AIRHOSE])
	get_tree().current_scene.add_child(popup)
	await _wait(0.6)
	await _shot("relic_choice")
	Settings.set_language("sk")
	await _wait(0.3)
	await _shot("relic_choice_slovak")
	Settings.set_language("en")
	popup.queue_free()
	await _wait(0.2)
