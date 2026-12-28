extends "res://tools/autoplay_journeys.gd"
## The two tools for the cable at work: a bag on its way up, a bag that falls with the cut, a
## bunker, the tone on the cable, a drum that opens and closes, and the shelf in the shop.

const TOOL_LEVELS: Dictionary = {
	"cable": 5, "drill": 5, "tank": 5, "bag": 3, "lamp": 3, "winch": 3, "runner": 3, "fork": 3
}


func _tools(only: String) -> void:
	if only.is_empty() or only == "runner":
		await _runner_shots()
	if only.is_empty() or only == "fork":
		await _fork_shots()
	if only.is_empty() or only == "shop":
		await _tool_shop()


func _runner_shots() -> void:
	var game: Game = await _continue_with(_beside(RoomTable.BUNKER), _tool_owner())
	if game == null:
		return
	await _wait(0.6)
	await _shot("tools_bunker")
	game.sim.cargo[Tiles.ore_index(Tiles.GOLD)] = 9
	game.sim.cargo[Tiles.ore_index(Tiles.OPAL)] = 6
	await _key(KEY_R)
	await _wait(0.25)
	await _shot("tools_runner_sent")
	_check(game.sim.runner.count() > 0, "the runner has the bag")
	await _wait(0.5)
	await _shot("tools_runner_way")
	game.sim.cut_cable(game.sim.cell)
	await _wait(0.3)
	await _shot("tools_runner_lost")
	_check(game.sim.runner.count() == 0, "a cut drops the bag")
	await _leave_to_menu()


func _fork_shots() -> void:
	var game: Game = await _continue_with(_beside(RoomTable.DRUM), _tool_owner())
	if game == null:
		return
	await _wait(0.6)
	await _shot("tools_drum")
	await _key(KEY_F)
	for step: int in 3:
		await _wait(0.12)
		await _shot("tools_fork_%d" % step)
	await _wait(0.6)
	await _shot("tools_drum_open")
	_check(not game.sim.fork.open.is_empty(), "the skin is open")
	await _leave_to_menu()


func _tool_shop() -> void:
	var sim: MineSim = _beside(RoomTable.BUNKER)
	sim.cell = sim.anchor
	sim.prev_cell = sim.cell
	MineCable.restring(sim, sim.anchor)
	var game: Game = await _continue_with(sim, _tool_owner())
	if game == null:
		return
	await _wait(0.4)
	game.open_shop()
	await _wait(0.6)
	for id: StringName in UpgradeTable.TOOLS:
		var shop: ShopScreen = game.overlay() as ShopScreen
		shop.card(id).grab_focus()
		await _wait(1.3)
		await _shot("tools_shop_%s" % id)
	(game.overlay() as ShopScreen).close()
	await _wait(0.4)
	await _leave_to_menu()


func _tool_owner() -> Profile:
	var profile: Profile = _veteran()
	profile.first_dives = TaleTable.OPENINGS
	profile.deepest_layer = 5
	profile.hearts = 1
	profile.money = 4000
	profile.levels.merge({"runner": 1, "fork": 1}, true)
	return profile


## A mine with a room of this kind, and the miner at the end of a tunnel that leads past it.
func _beside(kind: int) -> MineSim:
	var began: int = Time.get_ticks_usec()
	for world_seed: int in range(1, 60):
		var world: MineWorld = MineWorld.generate_charted(world_seed)
		for room: Vector4i in world.rooms:
			if room.x != kind:
				continue
			var size: Vector2i = RoomTable.size(kind)
			var over: bool = kind == RoomTable.DRUM
			var goal: Vector2i = Vector2i(room.y - 1, room.z + 2)
			if over:
				goal = Vector2i(room.y + size.x - 1, room.z - 1)
			var winch: int = 0
			for at: int in MineWorld.STATIONS.size():
				winch = at + 1 if MineWorld.STATIONS[at].y < goal.y else winch
			var sim: MineSim = MineSim.new(world_seed, TOOL_LEVELS, world, CableTable.LINE)
			sim.goal_layer = 9
			if winch > 0:
				sim.begin_at_station(winch)
			if not _walk_to(sim, goal):
				continue
			FrameWatch.exclude(began)
			return sim
	_check(false, "a mine with a %s" % RoomTable.IDS[kind])
	return MineSim.new(1)


## Straight down from the winch and then to the side, digging what is in the way.
func _walk_to(sim: MineSim, goal: Vector2i) -> bool:
	var side: int = signi(goal.x - sim.cell.x)
	for y: int in range(sim.cell.y + 1, goal.y + 1):
		sim.world.set_tile(sim.cell.x, y, Tiles.EMPTY)
	for x: int in range(sim.cell.x, goal.x + side, side) if side != 0 else []:
		if sim.world.is_solid(x, goal.y):
			sim.world.set_tile(x, goal.y, Tiles.EMPTY)
	for tick: int in 6000:
		if sim.cell == goal and sim.move_left == 0:
			break
		var way: Vector2i = Vector2i.DOWN if sim.cell.y < goal.y else Vector2i(side, 0)
		sim.air = float(sim.gear.air_ticks)
		sim.heat = 0.0
		sim.step(way, false, false, false)
	sim.air = float(sim.gear.air_ticks)
	sim.events.clear()
	return sim.cell == goal and not sim.cable_cut
