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


func load_or_create() -> MineSim:
	if game.weekly:
		return WeeklyRules.start(game.week)
	if game.daily:
		return WeeklyRules.start_daily(Time.get_date_dict_from_system(true))
	if game.contract >= 0:
		return _contract()
	if deeper_seed >= 0:
		return _start_deeper()
	var saved: Dictionary = Game._dict(Save.data.get("run"))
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
	return _mine(world_seed)


func _start_deeper() -> MineSim:
	var below: MineSim = EndlessRules.start(
		deeper_seed, game.profile.levels, game.profile.cable, game.profile.shift, deeper_relics
	)
	deeper_seed = -1
	deeper_relics = PackedInt32Array()
	return below


func _mine(world_seed: int) -> MineSim:
	var fresh: MineSim = MineSim.new(
		world_seed, game.profile.levels, null, game.profile.cable, game.profile.shift
	)
	fresh.goal_layer = goal_layer()
	return fresh


func goal_layer() -> int:
	return DemoRules.goal_layer(Platform.entitlements.is_full_game(), game.daily)


func _contract() -> MineSim:
	var trial: Dictionary = Game._dict(Save.data.get("trial"))
	if str(trial.get("contract", "")) == ContractTable.id_of(game.contract):
		var restored: MineSim = MineSnapshot.restore(Game._dict(trial.get("run")))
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
	return fresh
