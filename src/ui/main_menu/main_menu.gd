extends Control
## Main menu over a live mine dug by the bot: descend, contracts, the daily and the weekly
## dig, settings, quit. Works with keyboard, gamepad, mouse and touch.

const SETTINGS_SCENE: PackedScene = preload("res://src/ui/settings/settings_screen.tscn")

@onready var _content: MarginContainer = %Content
@onready var _play: Button = %Play
@onready var _contracts: Button = %Contracts
@onready var _daily: Button = %Daily
@onready var _weekly: Button = %Weekly
@onready var _settings: Button = %Settings
@onready var _quit: Button = %Quit
@onready var _best_score: Label = %BestScore
@onready var _demo_badge: PanelContainer = %DemoBadge
@onready var _version: Label = %Version
@onready var _hints: HintBar = %Hints


func _ready() -> void:
	SafeArea.keep(_content)
	_play.pressed.connect(_on_play)
	_contracts.pressed.connect(_on_contracts)
	_daily.pressed.connect(_on_daily)
	_weekly.pressed.connect(_on_weekly)
	_settings.pressed.connect(_on_settings)
	_quit.pressed.connect(_on_quit)
	_demo_badge.visible = Platform.entitlements.is_demo()
	_version.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_version.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", ""))
	_hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_QUIT"])
	# Quit makes no sense on phones and consoles handle it themselves.
	_quit.visible = not OS.has_feature("mobile")
	_refresh_best_score()
	UiOverlay.focus(_play)
	Juice.slide_in(_content, Vector2(-60.0, 0.0), 0.4)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_best_score()


func _unhandled_input(event: InputEvent) -> void:
	if _is_blocked():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_quit()


func _is_blocked() -> bool:
	return _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED


func _refresh_best_score() -> void:
	var profile: Profile = Profile.from_dict(_dict(Save.data.get("mine")))
	var parts: PackedStringArray = PackedStringArray()
	if profile.best_depth > 0:
		parts.append(tr("MENU_BEST_SCORE").format({"score": profile.best_depth}))
	if profile.descents > 0:
		parts.append(tr("MENU_DESCENTS").format({"count": profile.descents}))
	var today: int = _whole(_dict(Save.data.get("daily")).get(_today(), 0))
	if today > 0:
		parts.append(tr("MENU_DAILY_BEST").format({"score": today}))
	var week: int = WeeklyRules.week_of(int(Time.get_unix_time_from_system()))
	var best_week: int = _whole(_dict(Save.data.get("weekly")).get(str(week), 0))
	if best_week > 0:
		parts.append(tr("MENU_WEEKLY_BEST").format({"score": best_week}))
	_weekly.modulate.a = 1.0 if _weekly_lock(profile).is_empty() else 0.55
	_best_score.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_best_score.text = "    ".join(parts)
	_play.text = "MENU_PLAY" if _dict(Save.data.get("run")).is_empty() else "MENU_CONTINUE"


func _today() -> String:
	return Time.get_date_string_from_system(true)


func _on_play() -> void:
	Audio.play_ui(&"ui_confirm")
	Game.daily_next = false
	Game.contract_next = -1
	SceneRouter.go_to_game()


func _on_daily() -> void:
	Audio.play_ui(&"ui_confirm")
	Game.daily_next = true
	Game.contract_next = -1
	SceneRouter.go_to_game()


## Why the weekly dig is still closed, an empty text when it is open.
func _weekly_lock(profile: Profile) -> String:
	if not DemoRules.deep_modes_allowed(Platform.entitlements.is_full_game()):
		return "WEEKLY_FULL_GAME"
	return "" if profile.deepest_layer >= ContractTable.LAYER_STATION else "WEEKLY_LOCKED"


func _on_weekly() -> void:
	var lock: String = _weekly_lock(Profile.from_dict(_dict(Save.data.get("mine"))))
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
	screen.profile = Profile.from_dict(_dict(Save.data.get("mine")))
	screen.full_game = Platform.entitlements.is_full_game()
	screen.running = str(_dict(Save.data.get("trial")).get("contract", ""))
	screen.picked.connect(_on_contract_picked)
	UiOverlay.open(_content, screen, self)


func _on_contract_picked(contract: int) -> void:
	Audio.play_ui(&"ui_confirm")
	Game.daily_next = false
	Game.contract_next = contract
	SceneRouter.go_to_game()


func _on_settings() -> void:
	var screen: Control = SETTINGS_SCENE.instantiate()
	UiOverlay.open(_content, screen, self)


func _on_quit() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create("QUIT_TITLE", "QUIT_TEXT", "QUIT_CONFIRM")
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_quit_answer)


func _on_quit_answer(confirmed: bool) -> void:
	if confirmed:
		SceneRouter.quit_game()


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
