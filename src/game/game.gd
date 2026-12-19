class_name Game
extends Control
## One descent on screen. Reads input, steps the MineSim at a fixed rate, hands its
## events to MineFeedback and opens the shop, the pause menu and the end screens.
## All rules are in src/sim; this scene only decides when to call them and saves.

const TICKS_PER_SECOND: int = 60
const AUTOSAVE_SECONDS: float = 8.0
## Every this many autosaves the file is written too, so a crash or a pulled plug mid-dive
## costs half a minute at most.
const AUTOSAVES_PER_WRITE: int = 4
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
var ending: DescentEnd = DescentEnd.new()

var _start: DescentStart = DescentStart.new()
var _choices: GameChoices
var _ticker: FixedTick = FixedTick.new(TICKS_PER_SECOND)
var _shake: ScreenShake = ScreenShake.new()
var _pause_menu: PauseMenu
var _overlay: Control
var _leaving: bool = false
var _ended: bool = false
var _piton_latch: int = 0
var _bomb_latch: int = 0
var _autosave: float = 0.0
var _autosaves: int = 0
var _choose_cable: bool = false
var _record_announced: bool = false
var _world: Control
var _mood: GameMood
var _touch: TouchControls
## Frames until the HUD is shown at the start. It is laid out in a frame of its own, after the
## mine, so the first frames behind the black screen share the work.
var _hud_waits: int = 2
## What opens over the mine at the start (the choice of cable, a chest that was open), one a
## frame once the HUD is laid out, all still behind the black screen. Play waits for them.
var _later: Array[Callable] = []


func _ready() -> void:
	var began: int = Time.get_ticks_usec()
	Audio.register_all(MineSounds.all())
	FrameWatch.span("sounds", began)
	weekly = weekly_next
	daily = daily_next or weekly
	weekly_next = false
	contract = contract_next
	daily_next = false
	contract_next = -1
	profile = Profile.from_dict(Loose.dict(Save.data.get("mine")))
	_start.game = self
	began = Time.get_ticks_usec()
	sim = _start.load_or_create()
	FrameWatch.span("mine", began)
	began = Time.get_ticks_usec()
	_choices = GameChoices.new(self, _start)
	_choose_cable = _choices.has_a_choice()
	_build_scene()
	FrameWatch.span("scene", began)
	began = Time.get_ticks_usec()
	hud.profile = profile
	hud.daily = daily
	hud.contract = contract
	ending.game = self
	feedback.view = view
	feedback.hud = hud
	feedback.shake = _shake
	feedback.tree = get_tree()
	feedback.tip = show_tip
	_mood.feedback = feedback
	_mood.tip = show_tip
	_bind_sim()
	FrameWatch.span("bind", began)
	if _choose_cable:
		_later.append(_choices.open_first)
	if contract >= 0:
		hud.show_banner.call_deferred(
			tr(ContractTable.name_key(contract)), tr("CONTRACT_TITLE"), Palette.lamp()
		)
		hud.show_tip.call_deferred(tr(ContractTable.text_key(contract)))
	else:
		_first_tip.call_deferred()
	_later.append(_choices.reopen_chest)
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
	var began: int = Time.get_ticks_usec()
	if _hud_waits > 0:
		_hud_waits -= 1
		hud.visible = _hud_waits == 0
		if hud.visible:
			FrameWatch.note("hud shown")
	elif not _later.is_empty():
		var call: Callable = _later[0]
		_later.remove_at(0)
		call.call()
		FrameWatch.span("opening", began)
	began = Time.get_ticks_usec()
	if _overlay == null and not _ended and _later.is_empty():
		_play(delta)
	FrameWatch.span("play", began)
	began = Time.get_ticks_usec()
	view.alpha = _ticker.alpha()
	_shake.strength = Settings.data.screen_shake
	view.shake_offset = _shake.update(delta)
	view.actors.dig_shake = move_toward(view.actors.dig_shake, 0.0, delta * 7.0)
	view.actors.taut_flash = move_toward(view.actors.taut_flash, 0.0, delta * 2.5)
	view.covered = _blockers()
	view.side_margins = MineView.margins_of(view.covered, _world.size, SafeArea.insets(hud))
	view.update_view(delta, _world.size)
	view.fx.keep_out = hud.banner_area()
	view.fx.panels = view.covered
	hud.refresh(delta)
	_touch.refresh(sim, hud.prompt_label())
	_update_prompt()
	_mood.update(delta, not _ended and _overlay == null)
	FrameWatch.span("view", began)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and _pause_menu == null and _overlay == null:
		get_viewport().set_input_as_handled()
		open_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready() and not DevTools.is_automated() and _overlay == null:
			# Deferred: the tree cannot take the menu while it passes the notification on.
			open_pause.call_deferred()
	var leaving: bool = what == NOTIFICATION_WM_CLOSE_REQUEST
	# A phone or a handheld that is put to sleep may never wake the game again.
	if (leaving or what == NOTIFICATION_APPLICATION_PAUSED) and is_node_ready():
		store_progress()
		Save.save_game()


func _exit_tree() -> void:
	_start.finish_digging()
	Engine.time_scale = 1.0


func is_pause_open() -> bool:
	return _pause_menu != null


func overlay() -> Control:
	return _overlay


func has_ended() -> bool:
	return _ended


## Nothing moves and nothing is saved as a running descent from here on.
func stop() -> void:
	_ended = true
	_mood.hush()


## Puts the last screen of a descent up.
func show_end(screen: RunEndScreen, wait: float) -> void:
	screen.again_pressed.connect(_on_again)
	screen.menu_pressed.connect(_on_end_menu)
	screen.deeper_pressed.connect(_on_deeper)
	_overlay = screen
	_touch.listens = false
	if wait > 0.0 and not Juice.reduced_motion and not DevTools.force_automated:
		await get_tree().create_timer(wait).timeout
	if screen.mode == RunEndScreen.Mode.WIN and not DevTools.force_automated:
		await _show_the_heart()
	UiOverlay.open(hud, screen, self)


## The heart rides up to the surface, then the words on paper follow.
func _show_the_heart() -> void:
	var scene: HeartEnding = HeartEnding.new()
	scene.sim = sim
	scene.view = view
	hud.visible = false
	add_child(scene)
	await scene.finished
	hud.visible = true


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


func _first_tip() -> void:
	if daily:
		show_tip("TIP_DAILY", &"")
	elif InputHints.glyph(&"move_down").is_empty():
		show_tip("TIP_START_TOUCH", &"")
	else:
		show_tip("TIP_START", &"move_down")


## Shows a tip once per profile. action names the key the text mentions.
func show_tip(id: String, action: StringName) -> void:
	if not profile.claim_hint(id):
		return
	var text: String = tr(id)
	if action != &"":
		var key: String = InputHints.glyph(action)
		if key.is_empty():
			# On a touch screen the button carries its name.
			key = '"%s"' % tr("HINT_REEL" if action == &"action_primary" else "HINT_PITON")
			if action == &"open_shop":
				key = '"%s"' % tr("HINT_SHOP")
		text = text.format({"key": key})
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
	_pause_menu.can_give_up = sim.state == MineSim.State.PLAYING and not sim.at_base()
	_pause_menu.task = _choices.task()
	_pause_menu.cable = sim.cable
	_pause_menu.shift = sim.shift
	_pause_menu.relics = sim.relics
	_pause_menu.given_up.connect(func() -> void: sim.gives_up = true)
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
	shop.offer_new_mine = sim.dives >= 3 or sim.empty_dives > 0 or profile.descents > 0
	shop.buy_requested.connect(_on_buy.bind(shop))
	shop.metres_lost = PaidHelp.metres_lost(sim)
	shop.mend_price = PaidHelp.mend_price(sim)
	shop.mend_requested.connect(_on_mend.bind(shop))
	shop.new_mine_requested.connect(_on_new_mine)
	shop.closed.connect(close_overlay)
	open_overlay(shop)
	Audio.play_ui(&"ui_confirm")


## Copies the profile and the running descent into the save data (not to disk).
func store_progress() -> void:
	FrameWatch.note("store_progress")
	FeatKeeper.check(profile, sim)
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


## Another mine, or the same one with another cable, before the first step into it.
func change_sim(fresh: MineSim) -> void:
	sim = fresh
	_bind_sim()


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
	hud.visible = false
	add_child(hud)
	_touch = TouchControls.new()
	add_child(_touch)
	hud.counts_on_buttons = _touch.visible


func _play(delta: float) -> void:
	var move: Vector2i = _read_move()
	var reel: bool = Input.is_action_pressed(&"action_primary")
	if Input.is_action_just_pressed(&"action_secondary"):
		_piton_latch = LATCH_TICKS
	if Input.is_action_just_pressed(&"use_dynamite"):
		_bomb_latch = LATCH_TICKS
	if Input.is_action_just_pressed(&"open_shop"):
		if daily and sim.at_base() and sim.dives > 0:
			ending.finish(RunEndScreen.Mode.DAILY)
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
		if EndlessRules.is_over(sim):
			_next_round()
			break
		if sim.state != MineSim.State.PLAYING or _overlay != null or _ended:
			break
	_start.dig_ahead(sim)
	_autosave += delta
	if _autosave >= AUTOSAVE_SECONDS:
		_autosave = 0.0
		store_progress()
		_autosaves += 1
		if _autosaves % AUTOSAVES_PER_WRITE == 0:
			Save.save_soon()


## Through the bottom of an endless mine into the next one.
func _next_round() -> void:
	var before: int = sim.banked
	var began: int = Time.get_ticks_usec()
	sim = _start.next_round(sim)
	FrameWatch.span("next round", began)
	profile.earn(sim.banked - before)
	_bind_sim()
	_ticker.reset()
	var less: int = int(EndlessRules.cable_loss(sim.round_number))
	hud.show_banner(
		tr("GAME_ROUND").format({"round": sim.round_number + 1}),
		tr("GAME_ROUND_LESS").format({"count": less}),
		Palette.lamp()
	)
	Audio.play_sfx(&"station")
	store_progress()
	Save.save_soon()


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
			add_stat(GameConfig.STAT_ORE)
		MineSim.Ev.SOLD:
			if counts():
				profile.earn(event.w)
				FeatKeeper.check(profile, sim)
		MineSim.Ev.SURFACE:
			_on_surface()
		MineSim.Ev.RELIC:
			_choices.on_relic(event.w)
		MineSim.Ev.OFFER:
			_choices.on_offer()
		MineSim.Ev.ORDER_DONE:
			_choices.on_order_done()
		MineSim.Ev.ORDER_LOST:
			_choices.on_order_lost(event.w)
		MineSim.Ev.LAYER:
			if counts():
				profile.reach_layer(event.w)
				FeatKeeper.check(profile, sim)
		MineSim.Ev.STATION:
			if counts():
				profile.earn(event.w)
		MineSim.Ev.BLACKOUT:
			if contract < 0:
				ending.finish(RunEndScreen.Mode.LOSS)
		MineSim.Ev.WIN:
			if counts():
				profile.earn(event.w)
			if contract < 0:
				ending.finish(RunEndScreen.Mode.WIN, event.w)
	if not _record_announced and sim.max_depth > profile.best_depth and counts():
		_record_announced = true
		Events.toast_requested.emit("TOAST_NEW_BEST")
		Audio.play_sfx(&"sold")


## False for the daily dig and for contracts: they pay no ore money and set no records.
func counts() -> bool:
	return not daily and contract < 0


func _judge_contract() -> void:
	match ContractRules.status(contract, sim):
		ContractRules.Status.DONE:
			ending.finish(RunEndScreen.Mode.CONTRACT_DONE)
		ContractRules.Status.FAILED:
			ending.finish(RunEndScreen.Mode.CONTRACT_FAILED)


func _on_surface() -> void:
	if daily:
		return
	store_progress()
	Save.save_soon()
	if contract >= 0:
		return
	store_stats()
	if sim.empty_dives >= 2:
		show_tip("TIP_EMPTY", &"")
	elif profile.can_buy(profile.next_goal()):
		show_tip("TIP_SHOP", &"open_shop")


func open_overlay(screen: Control) -> void:
	_overlay = screen
	_touch.listens = false
	_mood.hush()
	UiOverlay.open(hud, screen, self)


func close_overlay() -> void:
	_overlay = null
	_touch.listens = true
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
	Save.save_soon()


func _on_mend(shop: ShopScreen) -> void:
	if not PaidHelp.mend(sim, profile):
		Audio.play_ui(&"ui_error")
		return
	Audio.play_sfx(&"buy")
	shop.metres_lost = 0
	shop.refresh()
	shop.focus_first()
	Events.toast_requested.emit("TOAST_MENDED")
	store_progress()
	Save.save_soon()


## Gives the mine up: the descent is recorded and a new world is dug.
func _on_new_mine() -> void:
	if _leaving:
		return
	_leaving = true
	ending.keep_depth()
	ending.record(false)
	Save.save_soon()
	SceneRouter.go_to_game()


func _on_again() -> void:
	if _leaving:
		return
	_leaving = true
	daily_next = daily and not weekly
	weekly_next = weekly
	contract_next = contract
	SceneRouter.go_to_game()


func _on_deeper() -> void:
	DescentStart.deeper_seed = sim.world.seed_value
	DescentStart.deeper_relics = sim.relics.duplicate()
	_on_again()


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
	Save.save_soon()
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
	elif sim.dives > 0 or profile.can_buy(profile.next_goal()):
		hud.set_prompt(&"open_shop", "HINT_SHOP")
	else:
		# Nothing to spend yet: the first mine has one way to go, down.
		hud.set_prompt(&"", "")


## See GameConfig.may_write_to_platform: nothing is written to Valve's test app.
func platform_writes() -> bool:
	return GameConfig.may_write_to_platform(Platform.backend.backend_name())


func add_stat(id: String) -> void:
	if platform_writes():
		Platform.backend.add_stat_int(id, 1)


func store_stats() -> void:
	if platform_writes():
		Platform.backend.store_stats()
