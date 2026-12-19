extends "res://tools/autoplay_charts.gd"
## The first ten minutes as a new player sees them, from an empty save: a picture on every
## screen and every few seconds of game time. For reading like a comic, in both languages.
## "--minutes=N" plays N minutes of game time instead of ten.

const FIRST_STEP: float = 12.0
const FIRST_MINUTES: float = 10.0

var _first_next: float = 0.0
var _dives_before: int = 0


func _first_minutes(language: String) -> void:
	Settings.set_language(language)
	await _wait(0.4)
	await _expect_scene("MainMenu")
	await _shot("menu")
	await _key(KEY_ENTER)
	await _wait(0.35)
	await _shot("arriving")
	await _wait(1.2)
	var game: Game = _game()
	if game == null:
		return
	await _shot("surface")
	await _hold(&"move_down", 0.8)
	await _shot("first_dig")
	await _hold(&"move_down", 1.4)
	await _shot("deeper")
	await _hold(&"move_right", 1.4)
	await _shot("sideways")
	await _hold(&"action_primary", 0.5)
	await _shot("reel")
	var played: float = 0.0
	var visits: int = 0
	# "--minutes=30" plays longer than the first ten minutes.
	var asked: String = DevTools.argument(DevTools.user_arguments(), "--minutes")
	var minutes: float = asked.to_float() if asked.is_valid_float() else FIRST_MINUTES
	while played < minutes * 60.0 and not _failed:
		game = _game()
		if game == null:
			return
		if game.overlay() is CableScreen:
			await _shot("cable_choice")
			await _key(KEY_ENTER)
			await _wait(0.5)
		var began: int = game.sim.ticks
		_dives_before = game.sim.dives
		_first_next = 0.0
		Engine.time_scale = FAST
		await _bot_play(func() -> bool: return _first_stop(game), 60.0, _first_look.bind(game))
		Engine.time_scale = 1.0
		_release_all()
		played += float(game.sim.ticks - began) / 60.0
		if game.sim.state == MineSim.State.WON:
			# A long tour can bring the heart up: the last screen is the end of the tour.
			await _wait(2.5)
			await _shot("heart_up")
			return
		if game.sim.state == MineSim.State.LOST:
			await _wait(0.5)
			await _shot("blackout")
			await _wait(1.9)
			await _shot("run_end")
			await _key(KEY_ENTER)
			await _wait(1.5)
			continue
		await _climb_out(game)
		await _wait(0.5)
		await _shot("sold")
		await _key(KEY_E)
		await _wait(0.6)
		visits += 1
		if not game.overlay() is ShopScreen:
			continue
		await _shot("shop")
		await _buy_what_the_bot_would(game)
		await _shot("shop_bought")
		if visits == 6:
			# A new mine on purpose: this is where the cable is chosen for the first time.
			var shop: ShopScreen = game.overlay()
			shop.new_mine_button().grab_focus()
			await _key(KEY_ENTER)
			await _wait(0.4)
			await _shot("new_mine_question")
			await _key(KEY_RIGHT)
			await _key(KEY_ENTER)
			await _wait(1.6)
			continue
		await _key(KEY_ESCAPE)
		await _wait(0.4)


func _first_stop(game: Game) -> bool:
	return game.sim.state != MineSim.State.PLAYING or game.sim.dives > _dives_before


func _first_look(game: Game) -> void:
	_first_next -= get_process_delta_time()
	if _first_next <= 0.0:
		_first_next = FIRST_STEP
		_pending_shot = "dive%d_row%d" % [game.sim.dives + 1, game.sim.depth()]


func _surface_only() -> void:
	await _focus_menu("Play")
	await _key(KEY_ENTER)
	await _wait(2.0)
	await _shot("evening")
	var game: Game = _game()
	game.view.surface.dawn = 1.0
	await _wait(0.5)
	await _shot("dawn")
