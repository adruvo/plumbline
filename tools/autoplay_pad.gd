extends "res://tools/autoplay_first.gd"
## A pad and nothing else: the menu, two whole dives, the shop and the pause menu, with the
## hints checked for the names of pad buttons. Keys and mouse are never touched here.


func _pad_tour() -> void:
	_pad_only = true
	await _expect_scene("MainMenu")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_UP)
	_check(InputHints.device == InputGlyphs.Device.GAMEPAD, "a pad press switches the hints")
	await _shot("menu")
	await _pad(JOY_BUTTON_A)
	await _wait(1.4)
	await _expect_scene("Game")
	var game: Game = _game()
	if game == null:
		return
	await _shot("surface")
	_check_pad_hints(game.hud, "the HUD")
	for dive: int in 2:
		await _pad_dive(game, dive)
		if _failed:
			return
	await _pad_pause(game)


## One dive by the bot through the stick and the face buttons, then the shop by pad.
func _pad_dive(game: Game, dive: int) -> void:
	var sold: int = game.profile.total_sold
	Engine.time_scale = FAST
	await _bot_play(func() -> bool: return game.profile.total_sold > sold, 150.0)
	await _climb_out(game)
	Engine.time_scale = 1.0
	_release_all()
	_check(game.profile.total_sold > sold, "a dive played with the pad alone sells ore")
	await _wait(0.5)
	await _shot("sold_%d" % dive)
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _wait(0.6)
	_check(game.overlay() is ShopScreen, "the shop opens with the shop button of the pad")
	if not game.overlay() is ShopScreen:
		return
	var shop: ShopScreen = game.overlay()
	_check_pad_hints(shop, "the shop")
	var focused: Control = shop.get_viewport().gui_get_focus_owner()
	_check(focused != null, "the shop has a focus for the pad")
	# The d-pad walks the cards from the one that is recommended, wherever that is: to the right
	# end, to the left end and down.
	var walk: Array[JoyButton] = [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN]
	var seen: Dictionary[Control, bool] = {}
	for step: int in 15:
		var focus_now: Control = shop.get_viewport().gui_get_focus_owner()
		if focus_now != null:
			seen[focus_now] = true
		await _pad(walk[step / 5])
	_check(seen.size() >= 5, "the d-pad moves through the shop")
	await _shot("shop_%d" % dive)
	var money: int = game.profile.money
	var copy: Profile = Profile.from_dict(game.profile.to_dict())
	for id: StringName in ShopAdvice.shop(copy):
		shop.card(id).grab_focus()
		await _pad(JOY_BUTTON_A)
	_check(game.profile.money == copy.money, "the pad buys in the shop")
	if money != copy.money:
		await _shot("shop_bought_%d" % dive)
	await _pad(JOY_BUTTON_B)
	await _wait(0.4)
	_check(game.overlay() == null, "B closes the shop")


func _pad_pause(game: Game) -> void:
	await _pad(JOY_BUTTON_START)
	await _wait(0.5)
	var menu: PauseMenu = game.find_child("PauseMenu", true, false) as PauseMenu
	_check(menu != null, "Start opens the pause menu")
	if menu == null:
		return
	_check_pad_hints(menu, "the pause menu")
	_check(menu.controls() != null and menu.controls().visible, "the pause menu lists the controls")
	await _shot("pause")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	var focus_now: Control = menu.get_viewport().gui_get_focus_owner()
	_check(focus_now != menu.resume_button(), "the d-pad moves in the pause menu")
	await _pad(JOY_BUTTON_B)
	await _wait(0.4)
	_check(not game.is_pause_open(), "B closes the pause menu")
	_pad_only = false


## Every hint under node names a pad button, none a key.
func _check_pad_hints(node: Node, where: String) -> void:
	var bars: Array[HintBar] = []
	_hint_bars(node, bars)
	_check(not bars.is_empty(), "hints in %s" % where)
	var pad: PackedStringArray = PackedStringArray(InputGlyphs.PAD_BUTTONS.values())
	for bar: HintBar in bars:
		if not bar.is_visible_in_tree():
			continue
		for glyph: String in bar.shown_glyphs():
			# The sticks and the triggers are axes, not buttons.
			var is_axis: bool = glyph.left(2) in ["LS", "RS", "LT", "RT"]
			_check(pad.has(glyph) or is_axis, "pad hint %s in %s" % [glyph, where])


func _hint_bars(node: Node, found: Array[HintBar]) -> void:
	for child: Node in node.get_children():
		if child is HintBar:
			found.append(child)
		_hint_bars(child, found)
