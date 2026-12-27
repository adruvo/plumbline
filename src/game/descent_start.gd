class_name DescentStart
extends RefCounted
## Which mine a Game opens: a running one from the save, a contract, the dig of the day or
## the week, a fresh one, or the endless mine under the heart. Belongs to a Game.

## Set by the end screen: go on under the heart of this mine, with these relics.
static var deeper_seed: int = -1
static var deeper_relics: PackedInt32Array = PackedInt32Array()

## What was dug while the screen was fading, and what that was asked for.
static var _early: RefCounted
static var _early_key: String = ""
static var _early_task: int = -1
static var _early_seed: int = -1

var game: Game
## True when the mine was just dug and nobody has chosen a cable for it.
var is_fresh: bool = false
## The chart this mine was picked from, null for a common one.
var chart: Chart

## The mine nobody has dug in yet: the choice of cable and start opens the same one again.
var _untouched: MineWorld
## The mine of the next endless round, dug in the background.
var _ahead: MineWorld
var _ahead_task: int = -1


## Digging a mine takes longer than a frame. SceneRouter calls this before it fades out,
## with the choice in Game.daily_next and so on, and the mine is there when the game opens.
static func dig_early() -> void:
	_wait_for_early()
	_early_seed = int(randi()) if Game.forced_seed < 0 else Game.forced_seed
	var saved: Dictionary = Loose.dict(Save.data.get("run"))
	if Game.weekly_next:
		_dig_in_background("weekly", _weekly_mine.bind(_this_week()))
	elif Game.daily_next:
		_dig_in_background("daily", _daily_mine)
	elif Game.contract_next >= 0:
		if _trial_of(Game.contract_next).is_empty():
			var contract: int = Game.contract_next
			_dig_in_background("contract %d" % contract, ContractRules.start.bind(contract))
	elif deeper_seed >= 0:
		_dig_in_background("deeper", _deeper_mine.bind(_saved_profile()))
	elif not saved.is_empty():
		_dig_in_background("run", MineSnapshot.restore.bind(saved.duplicate(true)))
	else:
		_dig_in_background("mine %d" % _early_seed, MineWorld.generate_career.bind(_early_seed))


static func _dig_in_background(key: String, dig: Callable) -> void:
	_early_key = key
	_early_task = WorkerThreadPool.add_task(func() -> void: _early = dig.call())


static func _wait_for_early() -> void:
	if _early_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_early_task)
		_early_task = -1


## What was dug ahead for this key, or the same thing dug now.
static func _early_or(key: String, dig: Callable) -> RefCounted:
	_wait_for_early()
	var made: RefCounted = _early if key == _early_key else null
	_early = null
	_early_key = ""
	if made == null:
		made = dig.call()
	return made


static func _this_week() -> int:
	return WeeklyRules.week_of(int(Time.get_unix_time_from_system()))


static func _weekly_mine(week: int) -> MineSim:
	return WeeklyRules.start(week)


static func _daily_mine() -> MineSim:
	return WeeklyRules.start_daily(Time.get_date_dict_from_system(true))


static func _deeper_mine(profile: Profile) -> MineSim:
	var below: MineSim = EndlessRules.start(
		deeper_seed, profile.levels, profile.cable, profile.shift, deeper_relics
	)
	below.relics_open = RelicShelf.open(profile)
	EndlessRules.lay_pack(below, profile.pack)
	TripDealer.begin(below, profile)
	return below


static func _saved_profile() -> Profile:
	return Profile.from_dict(Loose.dict(Save.data.get("mine")))


## The saved run of this contract, empty when it was not begun.
static func _trial_of(contract: int) -> Dictionary:
	var trial: Dictionary = Loose.dict(Save.data.get("trial"))
	if str(trial.get("contract", "")) != ContractTable.id_of(contract):
		return {}
	return Loose.dict(trial.get("run"))


func load_or_create() -> MineSim:
	if game.weekly:
		return _early_or("weekly", _weekly_mine.bind(game.week))
	if game.daily:
		return _early_or("daily", _daily_mine)
	if game.contract >= 0:
		return _contract()
	if deeper_seed >= 0:
		return _start_deeper()
	var saved: Dictionary = Loose.dict(Save.data.get("run"))
	if not saved.is_empty():
		var restored: MineSim = _early_or("run", MineSnapshot.restore.bind(saved))
		if restored != null and restored.state == MineSim.State.PLAYING:
			var full_game: bool = Platform.entitlements.is_full_game()
			if not EndlessRules.runs(restored):
				restored.goal_layer = goal_layer()
			TripDealer.join(restored, game.profile)
			if full_game or not EndlessRules.runs(restored):
				restored.set_levels(game.profile.levels)
				return restored
	var world_seed: int = _early_seed if _early_seed >= 0 else int(randi())
	if Game.forced_seed >= 0:
		world_seed = Game.forced_seed
	_early_seed = -1
	# The very first mine starts at once, the choice of cable comes with the second.
	is_fresh = true
	if Game.forced_seed >= 0 or game.profile.chart_seed == 0:
		game.profile.chart_seed = world_seed
	return _mine(world_seed)


func _start_deeper() -> MineSim:
	var below: MineSim = _early_or("deeper", _deeper_mine.bind(game.profile))
	deeper_seed = -1
	deeper_relics = PackedInt32Array()
	return below


## Three charts to choose from, for who knows every layer but the last.
func offers_charts() -> bool:
	return is_fresh and game.profile.has_charts() and Platform.entitlements.is_full_game()


func take_chart(picked: Chart, world: MineWorld) -> void:
	chart = picked
	_untouched = world


func _mine(world_seed: int) -> MineSim:
	if _untouched == null or _untouched.seed_value != world_seed:
		var dig: Callable = MineWorld.generate_career.bind(world_seed)
		_untouched = _early_or("mine %d" % world_seed, dig)
	var world: MineWorld = _untouched.duplicate_world()
	var fresh: MineSim = MineSim.new(
		world_seed, game.profile.levels, world, game.profile.cable, game.profile.shift
	)
	fresh.goal_layer = goal_layer()
	fresh.relics_open = RelicShelf.open(game.profile)
	GreatWinch.open(game.profile, fresh)
	fresh.order = chart.order if chart != null else OrderTable.NONE
	fresh.prize = chart.relic if chart != null else -1
	TripDealer.begin(fresh, game.profile)
	return fresh


## Digs the next endless round ahead of time, once the miner is in the last layer of this one.
func dig_ahead(sim: MineSim) -> void:
	if _ahead_task >= 0 or not EndlessRules.runs(sim) or sim.cell.y < MineWorld.LAYER5_ROW:
		return
	var world_seed: int = sim.world.seed_value
	var number: int = sim.round_number + 1
	_ahead_task = WorkerThreadPool.add_task(
		func() -> void: _ahead = EndlessRules.dig_next(world_seed, number)
	)


func next_round(sim: MineSim) -> MineSim:
	finish_digging()
	var deeper: MineSim = EndlessRules.next(sim, _ahead)
	_ahead = null
	return deeper


func finish_digging() -> void:
	if _ahead_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_ahead_task)
		_ahead_task = -1


func goal_layer() -> int:
	return DemoRules.goal_layer(Platform.entitlements.is_full_game(), game.daily)


func _contract() -> MineSim:
	var saved: Dictionary = _trial_of(game.contract)
	if not saved.is_empty():
		var restored: MineSim = MineSnapshot.restore(saved)
		if restored != null and restored.state == MineSim.State.PLAYING:
			return restored
	return _early_or("contract %d" % game.contract, ContractRules.start.bind(game.contract))


## The mine the player asked for on the cable screen, see ShiftTable.START_PRICE.
func begin(world_seed: int, start: int) -> MineSim:
	if start == ShiftTable.START_ENDLESS:
		deeper_seed = world_seed
		return _start_deeper()
	if start == ShiftTable.START_DRUM:
		return DrumRules.start(game.profile, world_seed)
	var fresh: MineSim = _mine(world_seed)
	if start > 0:
		fresh.begin_at_station(start)
		PatentRules.lay_out_skipped(fresh)
		fresh.tally["lift"] = start
	return fresh
