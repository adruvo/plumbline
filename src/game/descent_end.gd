class_name DescentEnd
extends RefCounted
## What happens when a descent is over: records, scores, rewards and the right last screen.
## Belongs to a Game, which only tells it that the end has come.

## A blackout closes in before the card comes.
const WAIT: float = 2.1
## A win only takes a breath before the ride up.
const WIN_WAIT: float = 1.1
## Between the date and what was reached in the label of an attempt.
const LABEL_GAP: String = "   "

var game: Game


## Writes the descent into the profile. Returns true for a new depth record.
func record(won: bool) -> bool:
	game.stop()
	var sim: MineSim = game.sim
	if not EndlessRules.runs(sim):
		game.profile.last_nature = sim.world.nature
	if game.counts():
		TripLog.note(game.profile, sim)
		GreatWinch.close(game.profile, sim)
	var is_record: bool = game.profile.record_descent(sim.max_depth, sim.banked, won)
	SaveProfile.record_run(Save.data, sim.score(), game.feedback.ore_dug)
	game.add_stat(GameConfig.STAT_RUNS)
	game.store_stats()
	game.store_progress()
	return is_record


func finish(mode: RunEndScreen.Mode, bonus: int = 0) -> void:
	if game.has_ended():
		return
	var screen: RunEndScreen = RunEndScreen.new()
	screen.depth = game.sim.max_depth
	screen.banked = game.sim.banked
	screen.score = game.sim.score()
	screen.bonus = bonus
	screen.mode = mode
	if game.weekly:
		finish_weekly(screen)
	elif game.daily:
		_finish_daily(screen)
	elif game.contract >= 0:
		_finish_contract(screen)
	else:
		_finish_mine(screen)
	screen.next_goal = NextGoal.after(
		game.profile, _what_ended(), game.contract, Platform.entitlements.is_full_game()
	)
	Save.save_soon()
	var wait: float = WAIT if game.sim.state == MineSim.State.LOST else WIN_WAIT
	game.show_end(screen, 0.0 if game.daily else wait)


func _what_ended() -> NextGoal.After:
	if game.weekly:
		return NextGoal.After.WEEKLY
	if game.daily:
		return NextGoal.After.DAILY
	if game.contract >= 0:
		return NextGoal.After.CONTRACT
	if EndlessRules.runs(game.sim):
		return NextGoal.After.ENDLESS
	return NextGoal.After.MINE


func _finish_mine(screen: RunEndScreen) -> void:
	if EndlessRules.runs(game.sim):
		_finish_endless(screen)
		return
	var won: bool = screen.mode == RunEndScreen.Mode.WIN
	if won and DrumRules.is_here(game.sim):
		game.profile.drums += 1
		screen.is_drum = true
		screen.is_record = record(won)
		return
	var full_game: bool = Platform.entitlements.is_full_game()
	# In the demo only the first heart is kept: that is the one the full game goes on with.
	if won and not DemoRules.is_over(game.profile.hearts, full_game):
		var lift: int = game.sim.tally.get("lift", 0)
		var opened: bool = game.profile.finish_shift(game.sim.shift, lift)
		screen.opened_shift = game.profile.shifts_open if opened else 0
		game.profile.hearts += 1
		var sim: MineSim = game.sim
		if game.profile.record_heart(sim.cable, sim.shift, MineHeart.kind(sim)):
			screen.seal = Vector2i(sim.cable, sim.shift)
	screen.is_record = record(won)
	screen.stake = game.sim.tally.get("stake", 0)
	if won and not full_game:
		screen.mode = RunEndScreen.Mode.DEMO
		screen.can_unlock = not Platform.entitlements.is_demo()


## Nobody wins an endless mine. The depth goes on the list, and that is what it was for.
func _finish_endless(screen: RunEndScreen) -> void:
	screen.mode = RunEndScreen.Mode.ENDLESS
	screen.round_number = game.sim.round_number + 1
	screen.is_record = keep_depth(screen)
	EndlessRules.leave_pack(game.profile, game.sim)
	record(false)


## Lists how deep an endless mine went. Returns true for the deepest one yet.
func keep_depth(screen: RunEndScreen = null) -> bool:
	var sim: MineSim = game.sim
	if not EndlessRules.runs(sim):
		return false
	var shown: RunEndScreen = screen if screen != null else RunEndScreen.new()
	var about: String = CableTable.name_key(sim.cable)
	_list_attempt(shown, EndlessRules.BOARD, sim.max_depth, about)
	if screen == null:
		shown.free()
	if Platform.backend != Platform.local_boards and game.platform_writes():
		var details: PackedInt32Array = PackedInt32Array([sim.max_depth, sim.banked])
		Platform.backend.submit_score(EndlessRules.BOARD, sim.max_depth, details)
	var deeper: bool = sim.max_depth > game.profile.best_endless
	game.profile.best_endless = maxi(game.profile.best_endless, sim.max_depth)
	return deeper


func _finish_contract(screen: RunEndScreen) -> void:
	game.stop()
	screen.subject = ContractTable.name_key(game.contract)
	if screen.mode == RunEndScreen.Mode.CONTRACT_DONE:
		var done_before: bool = game.profile.is_contract_done(game.contract)
		screen.bonus = ContractTable.reward(game.contract, done_before)
		game.profile.earn(screen.bonus)
		game.profile.finish_contract(game.contract)
		Audio.play_sfx(&"win")
	game.store_progress()


func _finish_daily(screen: RunEndScreen) -> void:
	game.stop()
	screen.mode = RunEndScreen.Mode.DAILY
	var today: String = Time.get_date_string_from_system(true)
	screen.board_name = WeeklyRules.daily_board(today)
	game.profile.seeded += 1
	_submit(screen.board_name)
	_keep_best("daily", today)


## Every attempt goes on the list of this device, the best one to the platform.
func finish_weekly(screen: RunEndScreen) -> void:
	game.stop()
	screen.mode = RunEndScreen.Mode.WEEKLY
	game.profile.seeded += 1
	var depth: String = Phrase.metres(game.sim.max_depth)
	_list_attempt(screen, WeeklyRules.board(game.week), game.sim.score(), depth)
	if Platform.backend != Platform.local_boards:
		_submit(screen.board_name)
	_keep_best("weekly", str(game.week))


## Puts this attempt on a best list that is kept on this device.
func _list_attempt(screen: RunEndScreen, board: String, score: int, about: String) -> void:
	screen.board_name = board
	screen.board_source = Platform.local_boards
	var now: String = Time.get_datetime_string_from_system(false, true).left(16)
	var label: String = now + LABEL_GAP + about
	# An id of its own for every attempt, so the list keeps all of them.
	screen.own_row = "try_%d" % int(Time.get_unix_time_from_system() * 100.0)
	Platform.local_boards.add_local_score(board, screen.own_row, label, score)
	Platform.local_boards.store_stats()


func _submit(board: String) -> void:
	if game.platform_writes():
		var details: PackedInt32Array = PackedInt32Array([game.sim.max_depth, game.sim.banked])
		Platform.backend.submit_score(board, game.sim.score(), details)


## The best score of a day or a week, for the line in the main menu.
func _keep_best(part: String, key: String) -> void:
	var scores: Dictionary = {}
	var raw: Variant = Save.data.get(part)
	if raw is Dictionary:
		scores = raw
	var before: Variant = scores.get(key, 0)
	var best: int = int(str(before).to_float())
	scores[key] = maxi(best, game.sim.score())
	Save.data[part] = scores
	game.store_progress()
