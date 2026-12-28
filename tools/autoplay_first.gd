extends "res://tools/autoplay_ground.gd"
## The first ten minutes as a new player sees them, from an empty save: a picture on every
## screen and every few seconds of game time. For reading like a comic, in both languages.
## "--minutes=N" plays N minutes of game time instead of ten. "--strip" takes a picture every
## twenty seconds of diving and none of the pages: one of each minute is the strip of a first game.
## "--film=1" plays at the speed of a player, for the movie maker of the engine
## (godot --write-movie film.avi --fixed-fps 30), and says when every trip began.

const FIRST_STEP: float = 12.0
const FIRST_MINUTES: float = 10.0
const STRIP_STEP: float = 20.0

var _first_next: float = 0.0
var _dives_before: int = 0
var _minutes_only: bool = false
var _on_film: bool = false
## Seconds of diving before the dive that runs, and the next one a picture is due at.
var _strip_before: float = 0.0
var _strip_next: float = STRIP_STEP
var _strip_ticks: int = 0
var _voices: VoiceCount = VoiceCount.new()


func _first_minutes(language: String) -> void:
	_strip_before = 0.0
	await _play_minutes(language)
	print("AUTOPLAY VOICE: %s" % _voices.report(_strip_before))
	_check(_voices.cut_short() == 0, "every tip stood three seconds")
	_check(_voices.busiest() <= 8, "no minute has more than eight messages")


func _play_minutes(language: String) -> void:
	Settings.set_language(language)
	_minutes_only = not DevTools.argument(DevTools.user_arguments(), "--strip").is_empty()
	_on_film = not DevTools.argument(DevTools.user_arguments(), "--film").is_empty()
	blind = blind or _on_film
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
		if game.overlay() is ChartScreen:
			# After a blackout three mines are on offer.
			await _shot("chart_choice")
			await _key(KEY_ENTER)
			await _wait(0.9)
		if game.overlay() is CableScreen:
			await _shot("cable_choice")
			await _key(KEY_ENTER)
			await _wait(0.5)
		var began: int = game.sim.ticks
		_dives_before = game.sim.dives
		_first_next = 0.0
		_strip_before = played
		_strip_ticks = began
		Engine.time_scale = 1.0 if _on_film else FAST
		if _on_film:
			print("AUTOPLAY FILM: frame %d, trip %d" % [Engine.get_frames_drawn(), visits + 1])
		var most: float = 900.0 if _on_film else 60.0
		await _bot_play(func() -> bool: return _first_stop(game), most, _first_look.bind(game))
		Engine.time_scale = 1.0
		_release_all()
		played += float(game.sim.ticks - began) / 60.0
		_strip_before = played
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
			Game.forced_seed += 1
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
		var shop: ShopScreen = game.overlay()
		if visits == 6 or shop.suggest_new_mine:
			# On purpose the first time, this is where the cable is chosen. Later when the shop
			# says that nothing is left in reach, as a player would.
			# Another mine than the one before, as it is for everybody.
			Game.forced_seed += 1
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
	_voices.listen(game)
	if _minutes_only:
		var now: float = _strip_before + float(game.sim.ticks - _strip_ticks) / 60.0
		if now >= _strip_next and not game.sim.at_base():
			_pending_shot = "strip_%03d_row%d" % [int(_strip_next), game.sim.depth()]
			_strip_next += STRIP_STEP
		return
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


## The first five trips one after the other: what the keeper says, the thing itself, and what
## comes of it. "trips_3" is only the third.
func _trips(only: String) -> void:
	for trip: int in TaleTable.OPENINGS:
		if not only.is_empty() and only != str(trip + 1):
			continue
		print("AUTOPLAY: first trip %d" % (trip + 1))
		var game: Game = await _continue_with(_trip_mine(trip, false), _trip_profile(trip))
		if game == null:
			return
		await _wait(1.4)
		await _shot("trip_%d_keeper" % (trip + 1))
		await _leave_to_menu()
		game = await _continue_with(_trip_mine(trip, true), _trip_profile(trip))
		if game == null:
			return
		await _wait(0.4)
		await _shot("trip_%d_before" % (trip + 1))
		await _play_trip(game, trip)
		await _leave_to_menu()


func _trip_profile(trip: int) -> Profile:
	var profile: Profile = Profile.new()
	profile.descents = 1
	profile.first_dives = trip
	profile.best_depth = 14
	profile.total_sold = 40 * trip
	return profile


## A mine with this first trip in it. there: the miner has dug his way to the thing.
func _trip_mine(trip: int, there: bool) -> MineSim:
	var sim: MineSim = MineSim.new(4, {"cable": 2}, null, CableTable.LINE)
	var whose: Profile = Profile.new()
	whose.first_dives = trip
	TripDealer.begin(sim, whose)
	if not there:
		return sim
	var goal: Vector2i = Vector2i(
		MineWorld.SHAFT_X, (MineSim.ANCHOR.y + GroundRules.TREMOR_ROWS) - 1
	)
	for key: int in sim.items:
		if sim.items[key] >= RoomTable.Item.MAP:
			goal = MineWorld.cell_of(key)
	var side: int = signi(goal.x - MineWorld.SHAFT_X)
	goal.x -= side * 3
	for y: int in goal.y + 1:
		sim.world.set_tile(MineWorld.SHAFT_X, y, Tiles.EMPTY)
	for x: int in range(MineWorld.SHAFT_X, goal.x + side, side) if side != 0 else []:
		sim.world.set_tile(x, goal.y, Tiles.EMPTY)
	for tick: int in 2000:
		var arrived: bool = sim.cell == goal
		if arrived and sim.move_left == 0:
			break
		var way: Vector2i = Vector2i.DOWN if sim.cell.y < goal.y else Vector2i(side, 0)
		sim.step(Vector2i.ZERO if arrived else way, false, false, false)
		sim.events.clear()
	sim.air = float(sim.gear.air_ticks)
	return sim


func _play_trip(game: Game, trip: int) -> void:
	var sim: MineSim = game.sim
	var name: String = "trip_%d_" % (trip + 1)
	if trip == TaleTable.Tale.TREMOR:
		await _hold(&"move_down", 0.5)
		await _shot(name + "warning")
		await _wait(2.6)
		await _shot(name + "rift")
		return
	var item: int = -1
	for key: int in sim.items:
		if sim.items[key] >= RoomTable.Item.MAP:
			item = key
	_check(item >= 0, "trip %d has its thing" % (trip + 1))
	if item < 0:
		return
	if trip == TaleTable.Tale.KNOCK:
		await _bot_wait(func() -> bool: return sim.ticks % GroundRules.KNOCK_TICKS == 12)
		await _shot(name + "knock")
	var right: bool = MineWorld.cell_of(item).x > MineWorld.SHAFT_X
	_set_action(&"move_right" if right else &"move_left", true)
	await _bot_wait(func() -> bool: return not sim.items.has(item))
	_release_all()
	_check(not sim.items.has(item), "the thing of trip %d is reached" % (trip + 1))
	await _wait(0.35)
	await _shot(name + "met")
	await _wait(1.6)
	await _shot(name + "after")
	if sim.haul.item == 0:
		return
	_set_action(&"action_primary", true)
	await _bot_wait(func() -> bool: return sim.cell.y < 5)
	await _shot(name + "haul")
	await _bot_wait(func() -> bool: return sim.at_surface() and sim.move_left == 0)
	_release_all()
	await _wait(0.9)
	await _shot(name + "home")


## Waits up to ten seconds for something to come true.
func _bot_wait(done: Callable) -> void:
	var until: int = Time.get_ticks_msec() + 10000
	while not done.call() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
