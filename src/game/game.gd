class_name Game
extends Control
## One descent on screen. Reads input, steps the MineSim at a fixed rate, hands its
## events to MineFeedback and opens the shop, the pause menu and the end screens.
## All rules are in src/sim; this scene only decides when to call them and saves.

const TICKS_PER_SECOND: int = 60
const AUTOSAVE_SECONDS: float = 8.0
const LATCH_TICKS: int = 14
const VIGNETTE_CODE: String = """
shader_type canvas_item;
uniform float danger = 0.0;
uniform float gas = 0.0;
uniform vec3 flash_color = vec3(1.0);
uniform float flash = 0.0;

void fragment() {
	vec2 offset = UV - vec2(0.5);
	float edge = smoothstep(0.35, 0.85, length(offset * vec2(1.0, 0.8)) * 1.5);
	vec3 color = mix(vec3(0.0), vec3(0.75, 0.05, 0.03), danger);
	color = mix(color, vec3(0.45, 0.6, 0.1), gas * 0.6);
	float alpha = edge * (0.28 + 0.6 * danger + 0.3 * gas);
	color = mix(color, flash_color, flash);
	COLOR = vec4(color, max(alpha, flash * 0.55));
}
"""

## Set by the menu before the scene loads: the next descent is the daily dig.
static var daily_next: bool = false
## Tests pin the world with this. Below zero means a fresh random mine.
static var forced_seed: int = -1

var sim: MineSim
var profile: Profile
var daily: bool = false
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
var _beep: float = 0.0
var _danger: float = 0.0
var _record_announced: bool = false
var _world: Control
var _vignette: ColorRect
var _vignette_material: ShaderMaterial
var _reel_player: AudioStreamPlayer
var _ambient: AudioStreamPlayer
var _touch: TouchControls


func _ready() -> void:
	Audio.register_all(MineSounds.all())
	daily = daily_next
	daily_next = false
	profile = Profile.from_dict(_dict(Save.data.get("mine")))
	sim = _load_or_create_sim()
	_build_scene()
	view.bind(sim)
	hud.sim = sim
	hud.profile = profile
	hud.daily = daily
	feedback.sim = sim
	feedback.view = view
	feedback.hud = hud
	feedback.shake = _shake
	feedback.tree = get_tree()
	feedback.tip = show_tip
	_record_announced = profile.best_depth == 0 or sim.max_depth > profile.best_depth
	show_tip.call_deferred("TIP_DAILY" if daily else "TIP_START", &"")


func _process(delta: float) -> void:
	if _overlay == null and not _ended:
		_play(delta)
	view.alpha = _ticker.alpha()
	_shake.strength = Settings.data.screen_shake
	view.shake_offset = _shake.update(delta)
	view.actors.dig_shake = move_toward(view.actors.dig_shake, 0.0, delta * 7.0)
	view.actors.taut_flash = move_toward(view.actors.taut_flash, 0.0, delta * 2.5)
	view.update_view(delta, _world.size)
	hud.refresh(delta)
	_update_prompt()
	_update_mood(delta)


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
	_reel_player.stop()
	_pause_menu = PauseMenu.new()
	_pause_menu.resumed.connect(_on_resumed)
	_pause_menu.menu_requested.connect(_on_menu_requested)
	UiOverlay.open(hud, _pause_menu, self)


## Opens the winch house. Only at the surface, standing still.
func open_shop() -> void:
	if _overlay != null or _ended or daily or not sim.at_surface() or sim.move_left > 0:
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
	Save.data["run"] = {} if _ended else MineSnapshot.save(sim)


func _load_or_create_sim() -> MineSim:
	if daily:
		var today: Dictionary = Time.get_date_dict_from_system(true)
		var year: int = today["year"]
		var month: int = today["month"]
		var day: int = today["day"]
		return MineSim.new(SimRng.daily_seed(year, month, day), UpgradeTable.DAILY_LEVELS)
	var saved: Dictionary = _dict(Save.data.get("run"))
	if not saved.is_empty():
		var restored: MineSim = MineSnapshot.restore(saved)
		if restored != null and restored.state == MineSim.State.PLAYING:
			restored.set_levels(profile.levels)
			return restored
	var world_seed: int = forced_seed if forced_seed >= 0 else int(randi())
	return MineSim.new(world_seed, profile.levels)


func _build_scene() -> void:
	_world = Control.new()
	_world.name = "World"
	_world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_world.clip_contents = true
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_world)
	view = MineView.new()
	_world.add_child(view)
	_vignette = ColorRect.new()
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = Shader.new()
	shader.code = VIGNETTE_CODE
	_vignette_material = ShaderMaterial.new()
	_vignette_material.shader = shader
	_vignette.material = _vignette_material
	add_child(_vignette)
	hud = GameHud.new()
	hud.pause_pressed.connect(open_pause)
	add_child(hud)
	_touch = TouchControls.new()
	add_child(_touch)
	_reel_player = AudioStreamPlayer.new()
	_reel_player.stream = Audio.stream_of(&"reel")
	_reel_player.bus = Settings.BUS_SFX
	_reel_player.volume_db = -9.0
	add_child(_reel_player)
	_ambient = AudioStreamPlayer.new()
	_ambient.stream = Audio.stream_of(&"ambient")
	_ambient.bus = Settings.BUS_MUSIC
	_ambient.volume_db = -30.0
	add_child(_ambient)
	_ambient.play()


func _play(delta: float) -> void:
	var move: Vector2i = _read_move()
	var reel: bool = Input.is_action_pressed(&"action_primary")
	if Input.is_action_just_pressed(&"action_secondary"):
		_piton_latch = LATCH_TICKS
	if Input.is_action_just_pressed(&"use_dynamite"):
		_bomb_latch = LATCH_TICKS
	if Input.is_action_just_pressed(&"open_shop"):
		if daily and sim.at_surface() and sim.dives > 0:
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
		if sim.state != MineSim.State.PLAYING or _overlay != null:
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
			if not daily:
				profile.earn(event.w)
				_achieve(GameConfig.ACHIEVEMENT_FIRST_SALE)
		MineSim.Ev.SURFACE:
			_on_surface()
		MineSim.Ev.RELIC:
			_on_relic(event.w)
		MineSim.Ev.LAYER:
			if event.w >= 2:
				_achieve(GameConfig.ACHIEVEMENT_LAYER_2)
		MineSim.Ev.BLACKOUT:
			_finish(RunEndScreen.Mode.LOSS)
		MineSim.Ev.WIN:
			if not daily:
				profile.earn(event.w)
			_achieve(GameConfig.ACHIEVEMENT_EMBER_HALL)
			_finish(RunEndScreen.Mode.WIN)
	if not _record_announced and sim.max_depth > profile.best_depth and not daily:
		_record_announced = true
		Events.toast_requested.emit("TOAST_NEW_BEST")
		Audio.play_sfx(&"sold")


func _on_surface() -> void:
	if daily:
		return
	store_progress()
	Save.save_game()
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
	_reel_player.stop()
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


func _finish(mode: RunEndScreen.Mode) -> void:
	if _ended:
		return
	var screen: RunEndScreen = RunEndScreen.new()
	screen.depth = sim.max_depth
	screen.banked = sim.banked
	screen.score = sim.score()
	screen.bonus = MineSim.WIN_BONUS
	if daily:
		_ended = true
		mode = RunEndScreen.Mode.DAILY
		screen.board_name = _daily_board()
		var details: PackedInt32Array = PackedInt32Array([sim.max_depth, sim.banked])
		if _platform_writes():
			Platform.backend.submit_score(screen.board_name, sim.score(), details)
		var days: Dictionary = _dict(Save.data.get("daily"))
		var key: String = Time.get_date_string_from_system(true)
		days[key] = maxi(_whole(days.get(key, 0)), sim.score())
		Save.data["daily"] = days
		store_progress()
	else:
		screen.is_record = _record_descent(mode == RunEndScreen.Mode.WIN)
		if mode == RunEndScreen.Mode.WIN and Platform.entitlements.is_demo():
			mode = RunEndScreen.Mode.DEMO
	Save.save_game()
	screen.mode = mode
	screen.again_pressed.connect(_on_again)
	screen.menu_pressed.connect(_on_end_menu)
	_reel_player.stop()
	_overlay = screen
	if not daily and not Juice.reduced_motion and not DevTools.force_automated:
		await get_tree().create_timer(1.1).timeout
	UiOverlay.open(hud, screen, self)


func _daily_board() -> String:
	return "%s_%s" % [GameConfig.LEADERBOARD_DAILY, Time.get_date_string_from_system(true)]


func _on_again() -> void:
	if _leaving:
		return
	_leaving = true
	daily_next = daily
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
	var standing: bool = sim.at_surface() and sim.move_left == 0 and _overlay == null
	if not standing or _ended:
		hud.set_prompt(&"", "")
	elif daily:
		if sim.dives > 0:
			hud.set_prompt(&"open_shop", "HINT_FINISH")
		else:
			hud.set_prompt(&"", "")
	else:
		hud.set_prompt(&"open_shop", "HINT_SHOP")


## Winch sound, low air beeps, the red edge of the screen and the cave drone.
func _update_mood(delta: float) -> void:
	var playing: bool = not _ended and _overlay == null
	var winching: bool = playing and sim.reeling and sim.move_left > 0
	if winching and not _reel_player.playing:
		_reel_player.play()
	elif not winching and _reel_player.playing:
		_reel_player.stop()
	if winching:
		var speed: float = 12.0 / float(maxi(sim.move_total, 2))
		_reel_player.pitch_scale = clampf(0.7 + speed * 0.5, 0.6, 1.8)
	var air: float = sim.air_fraction()
	var below: bool = not sim.at_surface()
	var danger: float = clampf((0.3 - air) / 0.3, 0.0, 1.0) if below else 0.0
	if sim.state == MineSim.State.LOST:
		danger = 1.0
	_danger = move_toward(_danger, danger, delta * 1.5)
	if danger > 0.0 and playing:
		show_tip("TIP_AIR", &"")
		_beep -= delta
		if _beep <= 0.0:
			_beep = lerpf(1.1, 0.35, danger)
			Audio.play_sfx_pitched(&"low_air", 1.0 + danger * 0.3, -6.0)
	var pulse: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.008)
	_vignette_material.set_shader_parameter("danger", _danger * pulse)
	_vignette_material.set_shader_parameter("gas", 1.0 if sim.in_gas() and below else 0.0)
	feedback.flash = move_toward(feedback.flash, 0.0, delta * 2.2)
	_vignette_material.set_shader_parameter("flash", feedback.flash)
	var tint: Color = feedback.flash_color
	_vignette_material.set_shader_parameter("flash_color", Vector3(tint.r, tint.g, tint.b))
	var deep: float = clampf(float(sim.depth()) / 12.0, 0.0, 1.0)
	_ambient.volume_db = lerpf(-34.0, -15.0, deep)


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
