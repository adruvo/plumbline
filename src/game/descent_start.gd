class_name DescentStart
extends RefCounted
## Which mine a Game opens: a running one from the save, a contract, the dig of the day or
## the week, a fresh one, or the endless mine under the heart. Belongs to a Game.

## Set by the end screen: go on under the heart of this mine, with these relics.
static var deeper_seed: int = -1
static var deeper_relics: PackedInt32Array = PackedInt32Array()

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


func load_or_create() -> MineSim:
	if game.weekly:
		return WeeklyRules.start(game.week)
	if game.daily:
		return WeeklyRules.start_daily(Time.get_date_dict_from_system(true))
	if game.contract >= 0:
		return _contract()
	if deeper_seed >= 0:
		return _start_deeper()
	var saved: Dictionary = Loose.dict(Save.data.get("run"))
	if not saved.is_empty():
		var restored: MineSim = MineSnapshot.restore(saved)
		if restored != null and restored.state == MineSim.State.PLAYING:
			var full_game: bool = Platform.entitlements.is_full_game()
			if not EndlessRules.runs(restored):
				restored.goal_layer = goal_layer()
			if full_game or not EndlessRules.runs(restored):
				restored.set_levels(game.profile.levels)
				return restored
	var world_seed: int = Game.forced_seed if Game.forced_seed >= 0 else int(randi())
	# The very first mine starts at once, the choice of cable comes with the second.
	is_fresh = true
	if Game.forced_seed >= 0 or game.profile.chart_seed == 0:
		game.profile.chart_seed = world_seed
	return _mine(world_seed)


func _start_deeper() -> MineSim:
	var below: MineSim = EndlessRules.start(
		deeper_seed, game.profile.levels, game.profile.cable, game.profile.shift, deeper_relics
	)
	below.relics_open = game.profile.relics_open()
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
		_untouched = MineWorld.generate_charted(world_seed)
	var world: MineWorld = _untouched.duplicate_world()
	var fresh: MineSim = MineSim.new(
		world_seed, game.profile.levels, world, game.profile.cable, game.profile.shift
	)
	fresh.goal_layer = goal_layer()
	fresh.relics_open = game.profile.relics_open()
	fresh.order = chart.order if chart != null else OrderTable.NONE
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
	var trial: Dictionary = Loose.dict(Save.data.get("trial"))
	if str(trial.get("contract", "")) == ContractTable.id_of(game.contract):
		var restored: MineSim = MineSnapshot.restore(Loose.dict(trial.get("run")))
		if restored != null and restored.state == MineSim.State.PLAYING:
			return restored
	return ContractRules.start(game.contract)


## The mine the player asked for on the cable screen, see ShiftTable.START_PRICE.
func begin(world_seed: int, start: int) -> MineSim:
	if start == ShiftTable.START_ENDLESS:
		deeper_seed = world_seed
		return _start_deeper()
	var fresh: MineSim = _mine(world_seed)
	if start > 0:
		fresh.begin_at_station(start)
		fresh.tally["lift"] = start
	return fresh
