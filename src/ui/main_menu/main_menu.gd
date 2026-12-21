extends Control
## Main menu over a live mine dug by the bot: descend, contracts, the daily and the weekly
## dig, settings, quit. The demo adds the way to the store page of the full game. Works with
## keyboard, gamepad, mouse and touch.

const SETTINGS_SCENE: PackedScene = preload("res://src/ui/settings/settings_screen.tscn")
## The smallest share of its size the title shrinks to on a short screen.
const TITLE_LOWEST: float = 0.55
## The column is centred and the hint bar sits at the bottom, so the bar's room is kept above
## and below the column.
const FOOTER_ROOM: float = 112.0
## On a phone: the title, and the buttons under the first ones two by two.
const TITLE_PHONE: int = 112
const BUTTON_PHONE: Vector2 = Vector2(310.0, PhonePage.BUTTON_HEIGHT)
const GAP_PHONE: int = 12

@onready var _content: MarginContainer = %Content
@onready var _column: VBoxContainer = %Column
@onready var _title: Label = %Title
@onready var _play: Button = %Play
@onready var _store: Button = %Store
@onready var _contracts: Button = %Contracts
@onready var _daily: Button = %Daily
@onready var _weekly: Button = %Weekly
@onready var _ledger: Button = %Ledger
@onready var _settings: Button = %Settings
@onready var _credits: Button = %Credits
@onready var _quit: Button = %Quit
@onready var _best_score: Label = %BestScore
@onready var _demo_badge: PanelContainer = %DemoBadge
@onready var _version: Label = %Version
@onready var _hints: HintBar = %Hints


func _ready() -> void:
	PhonePage.keep(_content)
	if PhonePage.active():
		_lay_out_phone()
	_play.pressed.connect(_on_play)
	_contracts.pressed.connect(_on_contracts)
	_daily.pressed.connect(_on_daily)
	_weekly.pressed.connect(_on_weekly)
	_ledger.pressed.connect(_on_ledger)
	_settings.pressed.connect(_on_settings)
	_credits.pressed.connect(_on_credits)
	_quit.pressed.connect(_on_quit)
	_store.pressed.connect(_on_store)
	_demo_badge.visible = Platform.entitlements.is_demo()
	_store.visible = Platform.entitlements.is_demo()
	if _store.visible:
		# One more button and the badge: the column reaches down to where the hints stood.
		_hints.alignment = BoxContainer.ALIGNMENT_END
	_version.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_version.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", ""))
	_hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_QUIT"])
	# Quit makes no sense on phones and consoles handle it themselves.
	_quit.visible = not OS.has_feature("mobile")
	_refresh_best_score()
	_fit()
	get_viewport().size_changed.connect(_fit)
	UiOverlay.focus(_play)
	Juice.slide_in(_content, Vector2(-60.0, 0.0), 0.4)
	FeatKeeper.push(Profile.from_dict(Loose.dict(Save.data.get("mine"))))
	if not Settings.data.first_launch_done and not DevTools.is_automated():
		_open_first_launch.call_deferred()


## A phone is wide and low: under "Descend" (and the demo's way to the store) the buttons stand
## two by two, tall enough for a finger, and the page is drawn as large as it fits.
func _lay_out_phone() -> void:
	for side: String in ["margin_top", "margin_bottom"]:
		_content.add_theme_constant_override(side, PhonePage.AIR)
	for side: String in ["margin_left", "margin_right"]:
		_content.add_theme_constant_override(side, 32)
	_title.add_theme_font_size_override("font_size", TITLE_PHONE)
	_column.add_theme_constant_override("separation", GAP_PHONE)
	var wide: float = BUTTON_PHONE.x * 2.0 + float(GAP_PHONE)
	for button: Button in [_play, _store]:
		button.custom_minimum_size = Vector2(wide, BUTTON_PHONE.y)
	var grid: GridContainer = GridContainer.new()
	grid.name = "Grid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", GAP_PHONE)
	grid.add_theme_constant_override("v_separation", GAP_PHONE)
	_column.add_child(grid)
	_column.move_child(grid, _store.get_index() + 1)
	for button: Button in [_contracts, _daily, _weekly, _ledger, _settings, _credits, _quit]:
		button.reparent(grid, false)
		button.custom_minimum_size = BUTTON_PHONE
	# The column reaches the bottom: the hints of a pad stand on the right.
	_hints.alignment = BoxContainer.ALIGNMENT_END


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_best_score()


## Makes the title smaller when the column would run into the hint bar: with all eight
## buttons a 16:9 screen has no room for the full size title.
func _fit() -> void:
	if PhonePage.active():
		return
	_title.remove_theme_font_size_override("font_size")
	var room: float = (
		get_viewport_rect().size.y
		- float(_content.get_theme_constant("margin_top"))
		- float(_content.get_theme_constant("margin_bottom"))
		- FOOTER_ROOM
	)
	var over: float = _column.get_combined_minimum_size().y - room
	if over <= 0.0:
		return
	var tall: float = _title.get_combined_minimum_size().y
	var font: int = _title.get_theme_font_size("font_size")
	var smaller: float = maxf((tall - over) / tall, TITLE_LOWEST)
	_title.add_theme_font_size_override("font_size", int(float(font) * smaller))


func _unhandled_input(event: InputEvent) -> void:
	if _is_blocked():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_quit()


func _is_blocked() -> bool:
	return _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED


func _refresh_best_score() -> void:
	var profile: Profile = Profile.from_dict(Loose.dict(Save.data.get("mine")))
	var parts: PackedStringArray = PackedStringArray()
	if profile.best_depth > 0:
		parts.append(tr("MENU_BEST_SCORE").format({"score": profile.best_depth}))
	if profile.descents > 0:
		parts.append(tr("MENU_DESCENTS").format({"count": profile.descents}))
	var today: int = Loose.whole(Loose.dict(Save.data.get("daily")).get(_today(), 0))
	if today > 0:
		parts.append(tr("MENU_DAILY_BEST").format({"score": today}))
	var week: int = WeeklyRules.week_of(int(Time.get_unix_time_from_system()))
	var best_week: int = Loose.whole(Loose.dict(Save.data.get("weekly")).get(str(week), 0))
	if best_week > 0:
		parts.append(tr("MENU_WEEKLY_BEST").format({"score": best_week}))
	# A new player sees only what he can play. The demo has the way to the store instead: one
	# more locked button made the column run into the hints.
	_weekly.visible = (
		_weekly_lock(profile) != "WEEKLY_LOCKED" and not Platform.entitlements.is_demo()
	)
	_weekly.modulate.a = 1.0 if _weekly_lock(profile).is_empty() else 0.55
	_best_score.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_best_score.text = "    ".join(parts)
	_play.text = "MENU_PLAY" if Loose.dict(Save.data.get("run")).is_empty() else "MENU_CONTINUE"


func _today() -> String:
	return Time.get_date_string_from_system(true)


func _on_play() -> void:
	Audio.play_ui(&"ui_confirm")
	Game.daily_next = false
	Game.contract_next = -1
	SceneRouter.go_to_game()


## The demo's way to the full game, the same rule as on the demo's last screen: the store page
## opens only once the full game has its own app id; before that a toast says so.
func _on_store() -> void:
	Audio.play_ui(&"ui_confirm")
	if RunEndScreen.open_store(Platform.backend, GameConfig.STEAM_APP_ID):
		Events.toast_requested.emit("DEMO_THANKS")
		return
	Events.toast_requested.emit("DEMO_STORE_LATER")


func _on_daily() -> void:
	Audio.play_ui(&"ui_confirm")
	Game.daily_next = true
	Game.contract_next = -1
	SceneRouter.go_to_game()


## Why the weekly dig is still closed, an empty text when it is open.
func _weekly_lock(profile: Profile) -> String:
	if not DemoRules.deep_modes_allowed(Platform.entitlements.is_full_game()):
		return "WEEKLY_FULL_GAME"
	return "" if profile.deepest_layer >= DemoRules.WALL_LAYER else "WEEKLY_LOCKED"


func _on_weekly() -> void:
	var lock: String = _weekly_lock(Profile.from_dict(Loose.dict(Save.data.get("mine"))))
	if not lock.is_empty():
		Audio.play_ui(&"ui_error")
		Events.toast_requested.emit(lock)
		return
	Audio.play_ui(&"ui_confirm")
	Game.daily_next = false
	Game.weekly_next = true
	Game.contract_next = -1
	SceneRouter.go_to_game()


func _on_contracts() -> void:
	var screen: ContractsScreen = ContractsScreen.new()
	screen.profile = Profile.from_dict(Loose.dict(Save.data.get("mine")))
	screen.full_game = Platform.entitlements.is_full_game()
	screen.running = str(Loose.dict(Save.data.get("trial")).get("contract", ""))
	screen.picked.connect(_on_contract_picked)
	_open_page(screen)


func _on_contract_picked(contract: int) -> void:
	Audio.play_ui(&"ui_confirm")
	Game.daily_next = false
	Game.contract_next = contract
	SceneRouter.go_to_game()


## Once, before anything else: language, size and comfort, all of it changeable later.
func _open_first_launch() -> void:
	var screen: SettingsScreen = SETTINGS_SCENE.instantiate()
	screen.first_launch = true
	_open_page(screen)


func _on_ledger() -> void:
	Audio.play_ui(&"ui_confirm")
	var screen: LedgerScreen = LedgerScreen.new()
	screen.profile = Profile.from_dict(Loose.dict(Save.data.get("mine")))
	_open_page(screen)


func _on_credits() -> void:
	Audio.play_ui(&"ui_confirm")
	_open_page(CreditsScreen.new())


func _on_settings() -> void:
	var screen: Control = SETTINGS_SCENE.instantiate()
	_open_page(screen)


## A screen that fills the whole menu. The menu steps out while it is open: its big title
## showed through the dark behind the title of the page ("LEDGER" over "PLUMBLINE").
func _open_page(screen: Control) -> void:
	UiOverlay.open(_content, screen, self)
	# The parts, not the content: the content itself may still be sliding in.
	for part: Node in _content.get_children():
		if part is CanvasItem:
			(part as CanvasItem).modulate.a = 0.0
	screen.tree_exiting.connect(_on_page_closed)


func _on_page_closed() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	for part: Node in _content.get_children():
		if part is CanvasItem:
			Juice.fade_in(part as CanvasItem, 0.2)


## True while a page covers the menu, for tests.
func is_covered() -> bool:
	return _column.modulate.a < 0.5


func _on_quit() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create("QUIT_TITLE", "QUIT_TEXT", "QUIT_CONFIRM")
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_quit_answer)


func _on_quit_answer(confirmed: bool) -> void:
	if confirmed:
		SceneRouter.quit_game()
