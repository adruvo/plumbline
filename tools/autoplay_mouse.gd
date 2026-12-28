extends "res://tools/autoplay_pad.gd"
## A mouse and nothing else: from the menu into two dives, to the shop, the settings and out
## again. Every press goes in as a mouse event at a place on the screen.


func _mouse_tour() -> void:
	_mouse_only = true
	await _expect_scene("MainMenu")
	await _click_on(get_tree().current_scene, "Play")
	await _wait(1.6)
	await _expect_scene("Game")
	var game: Game = _game()
	if game == null:
		return
	for dive: int in 2:
		var sold: int = game.profile.total_sold
		Engine.time_scale = FAST
		await _bot_play(func() -> bool: return game.sim.depth() >= 5, 60.0)
		Engine.time_scale = 1.0
		await _shot("digs_%d" % dive)
		Engine.time_scale = FAST
		await _bot_play(func() -> bool: return game.profile.total_sold > sold, 150.0)
		await _climb_out(game)
		Engine.time_scale = 1.0
		_check(game.profile.total_sold > sold, "a dive played with the mouse alone sells ore")
	await _wait(0.6)
	var door: Control = game.hud.find_child("Prompt", true, false)
	_check(door != null and door.is_visible_in_tree(), "the winch offers the shop")
	if door == null:
		return
	await _click(door.get_global_rect().get_center())
	await _wait(0.6)
	_check(game.overlay() is ShopScreen, "a click opens the shop")
	if not game.overlay() is ShopScreen:
		return
	var shop: ShopScreen = game.overlay()
	var copy: Profile = Profile.from_dict(game.profile.to_dict())
	for id: StringName in ShopAdvice.shop(copy):
		await _click(shop.card(id).get_global_rect().get_center())
	_check(game.profile.money == copy.money, "a click buys in the shop")
	await _shot("shop")
	await _click_on(shop, "Close")
	await _wait(0.4)
	_check(game.overlay() == null, "a click closes the shop")
	await _click_on(game.hud, "PauseButton")
	await _wait(0.5)
	_expect_node("PauseMenu")
	var menu: PauseMenu = game.find_child("PauseMenu", true, false) as PauseMenu
	if menu != null:
		await _click(menu.resume_button().get_global_rect().get_center())
		await _wait(0.5)
		_check(not game.is_pause_open(), "a click closes the pause menu")
	_mouse_only = false


func _click_on(page: Node, button: String) -> void:
	var target: Button = page.find_child(button, true, false) as Button
	_check(target != null, "button %s" % button)
	if target != null:
		await _click(target.get_global_rect().get_center())


func _click(at: Vector2) -> void:
	_mouse_move(at)
	await _wait(0.06)
	for pressed: bool in [true, false]:
		_mouse_button(MOUSE_BUTTON_LEFT, at, pressed)
		await _wait(0.06)
	await _wait(0.12)
