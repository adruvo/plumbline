class_name Game
extends Control
## One descent on screen. Reads input, steps the MineSim at a fixed rate, hands its
## events to MineFeedback and opens the shop, the pause menu and the end screens.
## All rules are in src/sim; this scene only decides when to call them and saves.

const TICKS_PER_SECOND: int = 60
const AUTOSAVE_SECONDS: float = 8.0
const LATCH_TICKS: int = 14
## Set by the menu before the scene loads: the next descent is the daily dig.
static var daily_next: bool = false
## Set by the menu: the next descent is the weekly dig.
static var weekly_next: bool = false
## Set by the menu: the next game is this contract, -1 for a normal descent.
static var contract_next: int = -1
## Tests pin the world with this. Below zero means a fresh random mine.
static var forced_seed: int = -1

var sim: MineSim
var profile: Profile
## A mine everybody gets, with a lent kit: the daily dig, or the weekly one.
var daily: bool = false
var weekly: bool = false
## The week this dig belongs to. It may end on a Monday.
var week: int = WeeklyRules.week_of(int(Time.get_unix_time_from_system()))
## The contract being played, -1 for none.
var contract: int = -1
var view: MineView
var hud: GameHud
var feedback: MineFeedback = MineFeedback.new()

var _ticker: FixedTick = FixedTick.new(TICKS_PER_SECOND)
var _shake: ScreenShake = ScreenShake.new()
var _pause_menu: PauseMenu
var _overlay: Control
var _leaving: bool = false
var _ended: bool = false
var _piton_latch: int = 0
var _bomb_latch: int = 0
var _autosave: float = 0.0
var _choose_cable: bool = false
var _record_announced: bool = false
var _world: Control
var _mood: GameMood
var _touch: TouchControls


func _ready() -> void:
	Audio.register_all(MineSounds.all())
	weekly = weekly_next
	daily = daily_next or weekly
	weekly_next = false
	contract = contract_next
	daily_next = false
	contract_next = -1
	profile = Profile.from_dict(_dict(Save.data.get("mine")))
	sim = _load_or_create_sim()
	_build_scene()
	hud.profile = profile
	hud.daily = daily
	hud.contract = contract
	feedback.view = view
	feedback.hud = hud
	feedback.shake = _shake
	feedback.tree = get_tree()
	feedback.tip = show_tip
	_mood.feedback = feedback
	_mood.tip = show_tip
	_bind_sim()
	if _choose_cable:
		_open_cable_screen.call_deferred()
	if contract >= 0:
		hud.show_banner.call_deferred(
			tr(ContractTable.name_key(contract)), tr("CONTRACT_TITLE"), Palette.lamp()
		)
		hud.show_tip.call_deferred(tr(ContractTable.text_key(contract)))
	else:
		show_tip.call_deferred("TIP_DAILY" if daily else "TIP_START", &"")
	if weekly:
		var rule: String = tr(ShiftTable.name_key(sim.shift))
		var about: String = "%s, %s" % [tr(CableTable.name_key(sim.cable)), rule]
		hud.show_banner.call_deferred(tr("MENU_WEEKLY"), about, Palette.lamp())
		hud.show_tip.call_deferred(tr("TIP_WEEKLY"))


## Hands the sim to everything that shows it.
func _bind_sim() -> void:
	view.bind(sim)
	hud.sim = sim
	feedback.sim = sim
	_mood.sim = sim
	_record_announced = profile.best_depth == 0 or sim.max_depth > profile.best_depth


func _process(delta: float) -> void:
	if _overlay == null and not _ended:
		_play(delta)
	view.alpha = _ticker.alpha()
	_shake.strength = Settings.data.screen_shake
	view.shake_offset = _shake.update(delta)
	view.actors.dig_shake = move_toward(view.actors.dig_shake, 0.0, delta * 7.0)
	view.actors.taut_flash = move_toward(view.actors.taut_flash, 0.0, delta * 2.5)
	view.side_margins = MineView.margins_of(_blockers(), _world.size, SafeArea.insets(hud))
	view.update_view(delta, _world.size)
	hud.refresh(delta)
	_update_prompt()
	_mood.update(delta, not _ended and _overlay == null)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and _pause_menu == null and _overlay == null:
		get_viewport().set_input_as_handled()
		open_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready() and not DevTools.is_automated() and _overlay == null:
			# Deferred: the tree cannot take the menu while it passes the notification on.
			open_pause.call_deferred()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		store_progress()
		Save.save_game()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func is_pause_open() -> bool:
	return _pause_menu != null


func overlay() -> Control:
	return _overlay


func has_ended() -> bool:
	return _ended


## The panel or button that covers the miner, an empty rectangle when he is in plain sight.
func covered_by() -> Rect2:
	var half: Vector2 = Vector2(MineView.CELL, MineView.CELL) * view.zoom * 0.5
	var miner: Rect2 = Rect2(view.to_screen(view.miner_position()) - half, half * 2.0)
	for panel: Rect2 in _blockers():
		if panel.intersects(miner):
			return panel
	return Rect2()


func _blockers() -> Array[Rect2]:
	var covered: Array[Rect2] = hud.blockers()
	covered.append_array(_touch.blockers())
	return covered


## Shows a tip once per profile. action names the key the text mentions.
func show_tip(id: String, action: StringName) -> void:
	if not profile.claim_hint(id):
		return
	var text: String = tr(id)
	if action != &"":
		text = text.format({"key": InputHints.glyph(action)})
	hud.show_tip(text)


func open_pause() -> void:
	if _pause_menu != null or _leaving or _ended or SceneRouter.is_transitioning:
		return
	if _overlay != null:
		return
	get_tree().paused = true
	Events.pause_changed.emit(true)
	_mood.hush()
	_pause_menu = PauseMenu.new()
	_pause_menu.resumed.connect(_on_resumed)
	_pause_menu.menu_requested.connect(_on_menu_requested)
	UiOverlay.open(hud, _pause_menu, self)


## Opens the winch house. Only at a winch, standing still.
func open_shop() -> void:
	if _overlay != null or _ended or sim.move_left > 0 or not sim.at_base():
		return
	if daily or contract >= 0:
		return
	var shop: ShopScreen = ShopScreen.new()
	shop.profile = profile
	shop.suggest_new_mine = sim.empty_dives >= 2
	shop.buy_requested.connect(_on_buy.bind(shop))
	shop.new_mine_requested.connect(_on_new_mine)
	shop.closed.connect(_on_overlay_closed)
	_open_overlay(shop)
	Audio.play_ui(&"ui_confirm")


## Copies the profile and the running descent into the save data (not to disk).
func store_progress() -> void:
	Save.data["mine"] = profile.to_dict()
	if daily:
		return
	if contract >= 0:
		var trial: Dictionary = {
			"contract": ContractTable.id_of(contract), "run": MineSnapshot.save(sim)
		}
		Save.data["trial"] = {} if _ended else trial
		return
	Save.data["run"] = {} if _ended else MineSnapshot.save(sim)


func _load_or_create_sim() -> MineSim:
	if weekly:
		return WeeklyRules.start(week)
	if daily:
		return WeeklyRules.start_daily(Time.get_date_dict_from_system(true))
	if contract >= 0:
		return _load_or_start_contract()
	var saved: Dictionary = _dict(Save.data.get("run"))
	if not saved.is_empty():
		var restored: MineSim = MineSnapshot.restore(saved)
		if restored != null and restored.state == MineSim.State.PLAYING:
			restored.goal_layer = _goal_layer()
			restored.set_levels(profile.levels)
			return restored
	var world_seed: int = forced_seed if forced_seed >= 0 else int(randi())
	# The very first mine starts at once, the choice of cable comes with the second.
	_choose_cable = profile.descents > 0
	return _new_sim(world_seed)


func _new_sim(world_seed: int) -> MineSim:
	var fresh: MineSim = MineSim.new(world_seed, profile.levels, null, profile.cable, profile.shift)
	fresh.goal_layer = _goal_layer()
	return fresh


func _goal_layer() -> int:
	return DemoRules.goal_layer(Platform.entitlements.is_full_game(), daily)


func _load_or_start_contract() -> MineSim:
	var trial: Dictionary = _dict(Save.data.get("trial"))
	if str(trial.get("contract", "")) == ContractTable.id_of(contract):
		var restored: MineSim = MineSnapshot.restore(_dict(trial.get("run")))
		if restored != null and restored.state == MineSim.State.PLAYING:
			return restored
	return ContractRules.start(contract)


func _open_cable_screen() -> void:
	var screen: CableScreen = CableScreen.new()
	screen.profile = profile
	screen.full_game = Platform.entitlements.is_full_game()
	screen.chosen.connect(_on_cable_chosen.bind(screen))
	_open_overlay(screen)


func _on_cable_chosen(_cable: int, screen: CableScreen) -> void:
	if profile.cable != sim.cable or profile.shift != sim.shift or screen.start > 0:
		sim = _new_sim(sim.world.seed_value)
		if screen.start > 0:
			sim.begin_at_station(screen.start)
		_bind_sim()
	store_progress()
	Save.save_game()
	_on_overlay_closed()


func _build_scene() -> void:
	_world = Control.new()
	_world.name = "World"
	_world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world.clip_contents = true
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_world)
	view = MineView.new()
	_world.add_child(view)
	_mood = GameMood.new()
	add_child(_mood)
	hud = GameHud.new()
	hud.pause_pressed.connect(open_pause)
	add_child(hud)
	_touch = TouchControls.new()
	add_child(_touch)


func _play(delta: float) -> void:
	var move: Vector2i = _read_move()
	var reel: bool = Input.is_action_pressed(&"action_primary")
	if Input.is_action_just_pressed(&"action_secondary"):
		_piton_latch = LATCH_TICKS
	if Input.is_action_just_pressed(&"use_dynamite"):
		_bomb_latch = LATCH_TICKS
	if Input.is_action_just_pressed(&"open_shop"):
		if daily and sim.at_base() and sim.dives > 0:
			_finish(RunEndScreen.Mode.DAILY)
			return
		open_shop()
		if _overlay != null:
			return
	for tick: int in _ticker.advance(delta):
		sim.step(move, reel, _piton_latch > 0, _bomb_latch > 0)
		_piton_latch = maxi(_piton_latch - 1, 0)
		_bomb_latch = maxi(_bomb_latch - 1, 0)
		for event: Vector4i in sim.events:
			_on_event(event)
		if contract >= 0 and not _ended:
			_judge_contract()
		if sim.state != MineSim.State.PLAYING or _overlay != null or _ended:
			break
	_autosave += delta
	if _autosave >= AUTOSAVE_SECONDS:
		_autosave = 0.0
		store_progress()


## The pushed direction as one of four, the stronger axis wins.
func _read_move() -> Vector2i:
	var push: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if push.length() < 0.35:
		return Vector2i.ZERO
	if absf(push.x) > absf(push.y):
		return Vector2i(int(signf(push.x)), 0)
	return Vector2i(0, int(signf(push.y)))


func _on_event(event: Vector4i) -> void:
	feedback.handle(event)
	match event.x:
		MineSim.Ev.PITON_SET:
			_piton_latch = 0
		MineSim.Ev.BOMB_SET:
			_bomb_latch = 0
		MineSim.Ev.ORE:
			_stat(GameConfig.STAT_ORE)
		MineSim.Ev.SOLD:
			if _counts():
				profile.earn(event.w)
				_achieve(GameConfig.ACHIEVEMENT_FIRST_SALE)
		MineSim.Ev.SURFACE:
			_on_surface()
		MineSim.Ev.RELIC:
			_on_relic(event.w)
		MineSim.Ev.LAYER:
			if _counts():
				profile.reach_layer(event.w)
			if event.w >= 2:
				_achieve(GameConfig.ACHIEVEMENT_LAYER_2)
			if event.w >= 3:
				_achieve(GameConfig.ACHIEVEMENT_EMBER_HALL)
		MineSim.Ev.STATION:
			if _counts():
				profile.earn(event.w)
		MineSim.Ev.BLACKOUT:
			if contract < 0:
				_finish(RunEndScreen.Mode.LOSS)
		MineSim.Ev.WIN:
			if _counts():
				profile.earn(event.w)
			if contract < 0:
				_finish(RunEndScreen.Mode.WIN, event.w)
	if not _record_announced and sim.max_depth > profile.best_depth and _counts():
		_record_announced = true
		Events.toast_requested.emit("TOAST_NEW_BEST")
		Audio.play_sfx(&"sold")


## False for the daily dig and for contracts: they pay no ore money and set no records.
func _counts() -> bool:
	return not daily and contract < 0


func _judge_contract() -> void:
	match ContractRules.status(contract, sim):
		ContractRules.Status.DONE:
			_finish(RunEndScreen.Mode.CONTRACT_DONE)
		ContractRules.Status.FAILED:
			_finish(RunEndScreen.Mode.CONTRACT_FAILED)


func _on_surface() -> void:
	if daily:
		return
	store_progress()
	Save.save_game()
	if contract >= 0:
		return
	_store_stats()
	if sim.empty_dives >= 2:
		show_tip("TIP_EMPTY", &"")
	elif profile.can_buy(profile.next_goal()):
		show_tip("TIP_SHOP", &"open_shop")
	elif sim.dives == 1:
		show_tip("TIP_REEL", &"action_primary")


func _on_relic(relic: int) -> void:
	profile.see_relic(relic)
	var popup: RelicPopup = RelicPopup.new()
	popup.relic = relic
	popup.closed.connect(_on_overlay_closed)
	_open_overlay(popup)


func _open_overlay(screen: Control) -> void:
	_overlay = screen
	_mood.hush()
	UiOverlay.open(hud, screen, self)


func _on_overlay_closed() -> void:
	_overlay = null
	_ticker.reset()


func _on_buy(id: StringName, shop: ShopScreen) -> void:
	if not profile.buy(id):
		shop.refuse(id)
		return
	sim.set_levels(profile.levels)
	Audio.play_sfx(&"buy")
	shop.refresh()
	shop.celebrate(id)
	Events.toast_requested.emit(tr("SHOP_BOUGHT").format({"name": tr(UpgradeTable.name_key(id))}))
	store_progress()
	Save.save_game()


## Gives the mine up: the descent is recorded and a new world is dug.
func _on_new_mine() -> void:
	if _leaving:
		return
	_leaving = true
	_record_descent(false)
	Save.save_game()
	SceneRouter.go_to_game()


func _record_descent(won: bool) -> bool:
	_ended = true
	var is_record: bool = profile.record_descent(sim.max_depth, sim.banked, won)
	SaveProfile.record_run(Save.data, sim.score(), feedback.ore_dug)
	_stat(GameConfig.STAT_RUNS)
	_store_stats()
	store_progress()
	return is_record


func _finish(mode: RunEndScreen.Mode, bonus: int = 0) -> void:
	if _ended:
		return
	var screen: RunEndScreen = RunEndScreen.new()
	screen.depth = sim.max_depth
	screen.banked = sim.banked
	screen.score = sim.score()
	screen.bonus = bonus
	if weekly:
		mode = RunEndScreen.Mode.WEEKLY
		finish_weekly(screen)
	elif daily:
		_ended = true
		mode = RunEndScreen.Mode.DAILY
		screen.board_name = WeeklyRules.daily_board(Time.get_date_string_from_system(true))
		var details: PackedInt32Array = PackedInt32Array([sim.max_depth, sim.banked])
		if _platform_writes():
			Platform.backend.submit_score(screen.board_name, sim.score(), details)
		var days: Dictionary = _dict(Save.data.get("daily"))
		var key: String = Time.get_date_string_from_system(true)
		days[key] = maxi(_whole(days.get(key, 0)), sim.score())
		Save.data["daily"] = days
		store_progress()
	elif contract >= 0:
		_ended = true
		screen.subject = ContractTable.name_key(contract)
		if mode == RunEndScreen.Mode.CONTRACT_DONE:
			screen.bonus = ContractTable.reward(contract, profile.is_contract_done(contract))
			profile.earn(screen.bonus)
			profile.finish_contract(contract)
			Audio.play_sfx(&"win")
		store_progress()
	else:
		if mode == RunEndScreen.Mode.WIN and Platform.entitlements.is_full_game():
			screen.opened_shift = profile.shifts_open if profile.finish_shift(sim.shift) else 0
		screen.is_record = _record_descent(mode == RunEndScreen.Mode.WIN)
		if mode == RunEndScreen.Mode.WIN and not Platform.entitlements.is_full_game():
			mode = RunEndScreen.Mode.DEMO
			screen.can_unlock = not Platform.entitlements.is_demo()
	Save.save_game()
	screen.mode = mode
	screen.again_pressed.connect(_on_again)
	screen.menu_pressed.connect(_on_end_menu)
	_mood.hush()
	_overlay = screen
	if not daily and not Juice.reduced_motion and not DevTools.force_automated:
		await get_tree().create_timer(1.1).timeout
	UiOverlay.open(hud, screen, self)


## Every attempt goes on the list of this device, the best one to the platform.
func finish_weekly(screen: RunEndScreen) -> void:
	_ended = true
	screen.board_name = WeeklyRules.board(week)
	screen.board_source = Platform.local_boards
	var now: String = Time.get_datetime_string_from_system(false, true).left(16)
	var label: String = "%s   %d m" % [now, sim.max_depth]
	# An id of its own for every attempt, so the list keeps all of them.
	screen.own_row = "try_%d" % int(Time.get_unix_time_from_system() * 100.0)
	var boards: NullBackend = Platform.local_boards
	boards.add_local_score(screen.board_name, screen.own_row, label, sim.score())
	boards.store_stats()
	if _platform_writes() and Platform.backend != Platform.local_boards:
		var details: PackedInt32Array = PackedInt32Array([sim.max_depth, sim.banked])
		Platform.backend.submit_score(screen.board_name, sim.score(), details)
	var weeks: Dictionary = _dict(Save.data.get("weekly"))
	weeks[str(week)] = maxi(_whole(weeks.get(str(week), 0)), sim.score())
	Save.data["weekly"] = weeks
	store_progress()


func _on_again() -> void:
	if _leaving:
		return
	_leaving = true
	daily_next = daily and not weekly
	weekly_next = weekly
	contract_next = contract
	SceneRouter.go_to_game()


func _on_end_menu() -> void:
	if _leaving:
		return
	_leaving = true
	SceneRouter.go_to_menu()


func _on_resumed() -> void:
	_pause_menu = null
	get_tree().paused = false
	Events.pause_changed.emit(false)
	_ticker.reset()


func _on_menu_requested() -> void:
	_leaving = true
	store_progress()
	Save.save_game()
	SceneRouter.go_to_menu()


func _update_prompt() -> void:
	var standing: bool = sim.at_base() and sim.move_left == 0 and _overlay == null
	if not standing or _ended or contract >= 0:
		hud.set_prompt(&"", "")
	elif daily:
		if sim.dives > 0:
			hud.set_prompt(&"open_shop", "HINT_FINISH")
		else:
			hud.set_prompt(&"", "")
	else:
		hud.set_prompt(&"open_shop", "HINT_SHOP")


## See GameConfig.may_write_to_platform: nothing is written to Valve's test app.
func _platform_writes() -> bool:
	return GameConfig.may_write_to_platform(Platform.backend.backend_name())


func _stat(id: String) -> void:
	if _platform_writes():
		Platform.backend.add_stat_int(id, 1)


func _store_stats() -> void:
	if _platform_writes():
		Platform.backend.store_stats()


func _achieve(id: String) -> void:
	if _platform_writes():
		Platform.backend.unlock_achievement(id)


static func _dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		var result: Dictionary = value
		return result
	return {}


static func _whole(value: Variant) -> int:
	if value is int or value is float:
		var number: float = value
		return int(number)
	return 0
