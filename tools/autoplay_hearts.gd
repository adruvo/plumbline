extends "res://tools/autoplay_patents.gd"
## The seven hearts, each in its chamber and on its way up, the Great Winch in the menu, in the yard
## and on its page, and the charts of a miner who has the first heart. "hearts_4" shows one of them.

const HEART_KIT: Dictionary = {
	"cable": 7, "drill": 5, "tank": 4, "winch": 3, "bag": 4, "lamp": 3, "pitons": 3, "dynamite": 3
}
const HEART_UP: int = 9


func _halls_and_hearts(part: String) -> void:
	if part == "patents":
		await _patents()
	if part.begins_with("hearts"):
		await _hearts(part.trim_prefix("hearts").trim_prefix("_"))


func _hearts(which: String) -> void:
	if which.is_empty():
		await _winch_pages()
	for heart: int in HeartTable.COUNT:
		if which.is_empty() or which == str(heart):
			await _heart_of(heart)


func _heart_owner(hearts: int) -> Profile:
	var profile: Profile = _veteran()
	profile.deepest_layer = 6
	profile.best_depth = 220
	profile.hearts = hearts
	profile.descents = 12
	profile.first_dives = TaleTable.OPENINGS
	for heart: int in hearts:
		profile.record_heart(CableTable.LINE, 0, heart)
	return profile


func _winch_pages() -> void:
	print("AUTOPLAY: the Great Winch")
	var profile: Profile = _heart_owner(4)
	var sim: MineSim = MineSim.new(HUNT_SEED, HEART_KIT)
	GreatWinch.open(profile, sim)
	sim.offer.clear()
	sim.cell = Vector2i(2, -1)
	var game: Game = await _continue_with(sim, profile)
	if game == null:
		return
	await _wait(1.0)
	await _shot("winch_yard")
	game.open_shop()
	await _wait(0.8)
	await _shot("winch_shop")
	(game.overlay() as ShopScreen).close()
	await _wait(0.4)
	await _leave_to_menu()
	await _wait(0.5)
	await _shot("winch_menu")
	await _focus_menu("GreatWinch")
	await _key(KEY_ENTER)
	await _wait(0.6)
	_expect_node("GreatWinchScreen")
	await _shot("winch_page")
	await _key(KEY_ESCAPE)
	await _wait(0.6)


func _heart_of(heart: int) -> void:
	print("AUTOPLAY: the %s heart" % HeartTable.IDS[heart])
	var world: MineWorld = MineWorld.generate_career(HUNT_SEED + heart, heart)
	var sim: MineSim = MineSim.new(world.seed_value, HEART_KIT, world)
	sim.goal_layer = DemoRules.LAST_LAYER
	sim.gifts = PackedInt32Array([HeartTable.Gift.UNDER])
	sim.begin_at_station(3)
	var home: Vector2i = sim.heart_home
	for y: int in range(sim.anchor.y, home.y):
		sim.world.set_tile(home.x, y, Tiles.EMPTY)
	sim.cell = home + Vector2i(0, -3)
	sim.prev_cell = sim.cell
	sim.water.clear()
	MineCable.restring(sim, MineWorld.HEART_STATION)
	if heart == NatureTable.DROWNED:
		sim.cargo[2] = sim.gear.bag_size
	var game: Game = await _hunt_with(sim)
	if game == null:
		return
	await _wait(1.6)
	await _shot("heart_%d_chamber" % heart)
	for tick: int in 300:
		if game.sim.tally.has("hooked"):
			break
		_heart_step(game, Vector2i.DOWN, false)
		await get_tree().process_frame
	_check(game.sim.tally.has("hooked"), "the %s heart is taken" % HeartTable.IDS[heart])
	await _wait(0.6)
	await _shot("heart_%d_taken" % heart)
	for tick: int in 1500:
		if game.sim.cell.y <= home.y - HEART_UP or not game.sim.carries_heart:
			break
		_heart_step(game, Vector2i.ZERO, game.sim.tension < 0.6)
		await get_tree().process_frame
	await _shot("heart_%d_way_up" % heart)
	await _leave_to_menu()


func _heart_step(game: Game, way: Vector2i, reel: bool) -> void:
	game.sim.air = game.sim.gear.air_ticks
	game.sim.step(way, reel, false, false)
	for event: Vector4i in game.sim.events:
		game._on_event(event)
