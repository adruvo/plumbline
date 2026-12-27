extends "res://tools/autoplay_jobs.gd"
## The five beasts, see docs/hunters.md: each one comes, takes hold of the cable, and is dealt with.
## "hunters_eel,crab" are only some of them, "hunters_film_mole" takes a picture every seventh of a
## second from the first sign to the end, "hunters_pairs" is two of them at once,
## "hunters_stake" what a blackout costs.

const HUNT_SEED: int = 23
const HUNT_LEVELS: Dictionary = {
	"cable": 6, "drill": 5, "tank": 5, "winch": 3, "lamp": 2, "pitons": 3, "dynamite": 2, "fork": 1
}
## Rows under the winch of the layer where he hangs, and seconds one is watched at its work.
const HUNT_DEPTH: int = 22
const HUNT_WORK: PackedFloat32Array = [3.0, 4.0, 8.0, 1.6, 20.0]
## Tiles he hangs under the bend, so that the beast is in the picture with him.
const HUNT_DROP: PackedInt32Array = [4, 0, 9, 3, 6]
## The rock round the shaft, so that nothing else is in the picture.
const HUNT_ROCK: PackedInt32Array = [
	Tiles.CLAY, Tiles.SHALE, Tiles.BASALT, Tiles.FERRITE, Tiles.MARROW
]
const HUNT_FILM_STEP: float = 0.14

var _hunt_film: String = ""


func _hunters(only: String) -> void:
	var film: bool = only.begins_with("film_")
	var wanted: PackedStringArray = only.trim_prefix("film_").split(",", false)
	for kind: int in range(1, HunterTable.COUNT + 1):
		var id: String = HunterTable.id_of(kind)
		if not wanted.is_empty() and not wanted.has(id):
			continue
		print("AUTOPLAY: hunter %s" % id)
		_hunt_film = "film_%s" % id if film else ""
		await _one_hunter(kind)
	if wanted.is_empty() or wanted.has("stake"):
		_hunt_film = ""
		await _stake()
	if wanted.is_empty() or wanted.has("pairs"):
		_hunt_film = ""
		await _pair("salamander_crab", HunterTable.Kind.CRAB, HunterTable.Kind.SALAMANDER)
		await _pair("warden_crab", HunterTable.Kind.CRAB, HunterTable.Kind.WARDEN)
		await _pair("mole_eel", HunterTable.Kind.EEL, HunterTable.Kind.MOLE)


func _one_hunter(kind: int) -> void:
	var id: String = HunterTable.id_of(kind)
	var game: Game = await _hunt_with(_hunt_mine(kind))
	if game == null:
		return
	var beast: MineHunter = game.sim.tales.hunter
	await _hunt_until(game, func() -> bool: return beast.mood == MineHunter.Mood.SEEK, 6.0, true)
	await _hunt_shot("hunter_%s_comes" % id)
	await _hunt_until(game, func() -> bool: return beast.mood == MineHunter.Mood.LUNGE, 14.0, true)
	await _hunt_shot("hunter_%s_ready" % id)
	await _hunt_until(game, func() -> bool: return beast.mood == MineHunter.Mood.HOLD, 4.0, true)
	_check(beast.mood == MineHunter.Mood.HOLD, "%s takes hold" % id)
	await _hunt_until(game, _is_seen.bind(game, kind), HUNT_WORK[kind - 1], false)
	await _hunt_shot("hunter_%s_holds" % id)
	await _deal_with(game, kind)
	await _hunt_shot("hunter_%s_after" % id)
	await _hunt_until(game, func() -> bool: return false, 1.4, false)
	await _leave_to_menu()


## Those that run down the cable are watched until they are near him.
func _is_seen(game: Game, kind: int) -> bool:
	if kind != HunterTable.Kind.SALAMANDER and kind != HunterTable.Kind.WARDEN:
		return false
	return game.sim.tales.hunter.gap_to(game.sim.cell) <= 4


## He runs out of air: what that costs, and his pack in the next mine.
func _stake() -> void:
	print("AUTOPLAY: stake")
	var sim: MineSim = _hunt_mine(HunterTable.Kind.MOLE)
	sim.tales.hunter.leave(sim)
	sim.banked = 900
	sim.cargo[0] = 4
	var game: Game = await _hunt_with(sim)
	if game == null:
		return
	game.sim.air = 20.0
	await _bot_wait(func() -> bool: return game.sim.state == MineSim.State.LOST)
	await _wait(2.4)
	await _shot("stake_end")
	await _key(KEY_ENTER)
	await _wait(1.6)
	# He keeps the cable he has.
	await _key(KEY_ENTER)
	await _wait(1.6)
	game = _game()
	_check(game != null and game.profile.lost_pack.y > 0, "his pack lies in the next mine")
	if game == null:
		return
	for key: int in game.sim.items:
		if game.sim.items[key] == RoomTable.Item.PACK:
			_stand_beside(game.sim, MineWorld.cell_of(key))
			break
	await _wait(1.2)
	await _shot("stake_pack")
	await _leave_to_menu()


## Down the shaft and across to a cell next to this one.
func _stand_beside(sim: MineSim, spot: Vector2i) -> void:
	var side: int = 1 if spot.x > sim.cell.x else -1
	var way: Array[Vector2i] = []
	for y: int in range(sim.cell.y + 1, spot.y + 1):
		way.append(Vector2i(sim.cell.x, y))
	for x: int in range(sim.cell.x + side, spot.x - side, side):
		way.append(Vector2i(x, spot.y))
	for cell: Vector2i in way:
		if cell.y >= 0:
			sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
		sim.prev_cell = sim.cell
		sim.cell = cell
		sim.rope.move_end(cell)
		sim.light.update(sim.world, sim.cell, sim.gear.lamp_radius)
	sim.away = 20


## What a player does about it.
func _deal_with(game: Game, kind: int) -> void:
	var beast: MineHunter = game.sim.tales.hunter
	var id: String = HunterTable.id_of(kind)
	match kind:
		HunterTable.Kind.SALAMANDER:
			_set_action(&"action_secondary", true)
			await _hunt_until(game, func() -> bool: return false, 0.2, false)
			_set_action(&"action_secondary", false)
		HunterTable.Kind.CRAB:
			await _key(KEY_F)
			await _hunt_until(game, func() -> bool: return false, 0.3, false)
		_:
			_set_action(&"action_primary", true)
	var over: Callable = func() -> bool: return beast.mood != MineHunter.Mood.HOLD
	await _hunt_until(game, over, 9.0, false)
	_check(beast.mood != MineHunter.Mood.HOLD, "%s is dealt with" % id)
	_release_all()


## Two of them near each other, until one has minded the other.
func _pair(id: String, first: int, second: int) -> void:
	print("AUTOPLAY: pair %s" % id)
	var sim: MineSim = _hunt_mine(first)
	var gap: Vector2i = Vector2i(5, -3) if second != HunterTable.Kind.MOLE else Vector2i(7, -5)
	sim.tales.rival.sleep_at(sim.cell + gap, second, sim.tales.hunter.layer)
	var game: Game = await _hunt_with(sim)
	if game == null:
		return
	var minded: Callable = func() -> bool:
		for key: String in game.sim.tally:
			if key.begins_with("pair_") or key == "beat_eel_dry":
				return true
		return false
	await _hunt_until(game, minded, 24.0, true)
	print("AUTOPLAY: pair %s %s" % [id, "met" if minded.call() else "did not meet"])
	await _shot("pair_%s" % id)
	await _leave_to_menu()


func _hunt_with(sim: MineSim) -> Game:
	var profile: Profile = _veteran()
	profile.first_dives = TaleTable.OPENINGS
	profile.total_sold = 900
	var game: Game = await _continue_with(sim, profile)
	if game != null:
		await _wait(0.5)
	return game


func _hunt_shot(label: String) -> void:
	if _hunt_film.is_empty():
		await _shot(label)


## Waits for something and takes pictures for the film. loud: with the drill at work under him.
func _hunt_until(game: Game, done: Callable, seconds: float, loud: bool) -> void:
	var left: float = seconds
	while left > 0.0 and not done.call() and game.sim.state == MineSim.State.PLAYING:
		if loud:
			game.sim.dig_cooldown = maxi(game.sim.dig_cooldown, 2)
		game.sim.air = maxf(game.sim.air, float(game.sim.gear.air_ticks) * 0.6)
		var delta: float = get_process_delta_time()
		left -= delta
		_film_left -= delta
		if not _hunt_film.is_empty() and _film_left <= 0.0:
			_film_left = HUNT_FILM_STEP
			await _shot(_hunt_film)
		await get_tree().process_frame


## A shaft in the layer of this beast with a bend in it, the miner at its end, the beast near.
func _hunt_mine(kind: int) -> MineSim:
	var began: int = Time.get_ticks_usec()
	var world: MineWorld = MineWorld.generate_career(HUNT_SEED, NatureTable.PLAIN)
	var sim: MineSim = MineSim.new(HUNT_SEED, HUNT_LEVELS, world, CableTable.LINE)
	sim.goal_layer = 9
	if TALE_WINCH[kind - 1] > 0:
		sim.begin_at_station(TALE_WINCH[kind - 1])
	sim.tales.open = true
	sim.tales.trip = 7
	var top: int = sim.anchor.y
	var low: int = maxi(top + HUNT_DEPTH, TaleTable.ROWS[kind - 1].x + 12)
	for y: int in range(low - 16, low + 8):
		for x: int in range(1, MineWorld.WIDTH - 1):
			if y > top + 2:
				sim.world.set_tile(x, y, HUNT_ROCK[kind - 1])
				sim.items.erase(MineWorld.index(x, y))
				sim.water.erase(MineWorld.index(x, y))
	var way: Array[Vector2i] = []
	for y: int in range(top + 1, low - 8):
		way.append(Vector2i(MineWorld.SHAFT_X, y))
	if kind == HunterTable.Kind.EEL:
		sim.tales.known.append(TaleTable.Tale.EEL)
		var corner: Vector2i = Vector2i(MineWorld.SHAFT_X - 3, low - 9)
		LateRoom.build(sim, RoomTable.TARN, corner, kind)
		way.append_array(
			[Vector2i(MineWorld.SHAFT_X, low - 9), Vector2i(MineWorld.SHAFT_X, low - 8)]
		)
		way.append(Vector2i(MineWorld.SHAFT_X, low - 7))
	else:
		for x: int in range(1, 4):
			way.append(Vector2i(MineWorld.SHAFT_X + x, low - 9))
		for y: int in range(low - 8, low - 8 + HUNT_DROP[kind - 1]):
			way.append(Vector2i(MineWorld.SHAFT_X + 3, y))
	for cell: Vector2i in way:
		if cell.y >= 0:
			sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
	for cell: Vector2i in way:
		sim.prev_cell = sim.cell
		sim.cell = cell
		sim.rope.move_end(cell)
		sim.light.update(sim.world, sim.cell, sim.gear.lamp_radius)
	sim.away = 20
	var den: Vector2i = sim.cell + Vector2i(-6, -3)
	if kind == HunterTable.Kind.EEL:
		den = sim.cell + Vector2i(-2, 0)
	sim.tales.hunter.sleep_at(den, kind, kind)
	FrameWatch.exclude(began)
	return sim
