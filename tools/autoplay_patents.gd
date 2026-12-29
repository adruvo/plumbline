extends "res://tools/autoplay_hunters.gd"
## The three halls with both patents, before and after one is taken, the cards of the lift, and the
## wall of the shop with its ten parts.

const PATENT_LEVELS: Dictionary = {
	"cable": 5, "drill": 4, "tank": 3, "winch": 2, "bag": 3, "lamp": 2, "pitons": 2, "dynamite": 1
}


func _patents() -> void:
	for hall: int in PatentTable.HALLS:
		await _patent_hall(hall)
	await _patent_lift()
	await _ten_parts()


func _patent_mine(hall: int) -> MineSim:
	var sim: MineSim = MineSim.new(HUNT_SEED, PATENT_LEVELS)
	sim.goal_layer = DemoRules.LAST_LAYER
	sim.tales.open = true
	sim.begin_at_station(hall + 1)
	for above: int in hall:
		PatentRules.take(sim, PatentTable.of(above, above % 2))
	return sim


func _patent_hall(hall: int) -> void:
	print("AUTOPLAY: patents of hall %d" % hall)
	var game: Game = await _hunt_with(_patent_mine(hall))
	if game == null:
		return
	await _wait(1.0)
	await _shot("patent_hall_%d" % hall)
	var way: Vector2i = Vector2i.LEFT if hall % 2 == 0 else Vector2i.RIGHT
	await _walk(game, way, PatentRules.SIDE)
	await _wait(0.8)
	_check(game.overlay() is RelicPopup, "whoever walks up to a machine is asked")
	await _shot("patent_hall_%d_page" % hall)
	await _key(KEY_ENTER)
	await _wait(0.8)
	_check(PatentRules.taken(game.sim, hall) >= 0, "and has the one he takes")
	await _shot("patent_hall_%d_taken" % hall)
	await _leave_to_menu()


func _walk(game: Game, way: Vector2i, tiles: int) -> void:
	var goal: Vector2i = game.sim.cell + way * tiles
	for tick: int in 400:
		if game.sim.cell == goal:
			return
		game.sim.step(way, false, false, false)
		for event: Vector4i in game.sim.events:
			game._on_event(event)
		await get_tree().process_frame


func _patent_lift() -> void:
	var sim: MineSim = _patent_mine(1)
	sim.relics.clear()
	PatentRules.lay_out_skipped(sim)
	var game: Game = await _hunt_with(sim)
	if game == null:
		return
	await _wait(1.2)
	_check(game.overlay() is RelicPopup, "the lift asks for the patent of the hall it passed")
	await _shot("patent_lift")
	await _key(KEY_ENTER)
	await _wait(0.6)
	await _leave_to_menu()


func _ten_parts() -> void:
	print("AUTOPLAY: the wall with ten parts")
	var sim: MineSim = _patent_mine(1)
	var game: Game = await _continue_with(sim, _tool_owner())
	if game == null:
		return
	await _wait(0.4)
	game.open_shop()
	await _wait(1.0)
	await _shot("shop_wall")
	for id: StringName in [UpgradeTable.CABLE, UpgradeTable.WINCH, UpgradeTable.FORK]:
		var shop: ShopScreen = game.overlay() as ShopScreen
		shop.card(id).grab_focus()
		await _wait(1.3)
		await _shot("shop_wall_%s" % id)
	(game.overlay() as ShopScreen).close()
	await _wait(0.4)
	await _leave_to_menu()


func _tool_owner() -> Profile:
	return _veteran()
