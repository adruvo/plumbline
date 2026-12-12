class_name RunEndScreen
extends Control
## Shown when a descent ends: win, blackout, the end of the demo or a finished daily dig.

signal again_pressed
signal menu_pressed

enum Mode { WIN, LOSS, DEMO, DAILY }

var mode: Mode = Mode.WIN
var depth: int = 0
var banked: int = 0
var score: int = 0
var bonus: int = 0
var is_record: bool = false
var board_name: String = ""

var _panel: PanelContainer
var _again: Button
var _board: VBoxContainer
var _thanks: Label


func _ready() -> void:
	name = "RunEndScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.84)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(900.0, 0.0)
	center.add_child(_panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_panel.add_child(column)
	_build_texts(column)
	_build_stats(column)
	if mode == Mode.DAILY:
		_build_board(column)
	_build_buttons(column)
	UiOverlay.focus(_again)
	Juice.fade_in(self, 0.3)
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.3, 0.9)


func again_button() -> Button:
	return _again


func title_key() -> String:
	return ["END_WIN_TITLE", "END_LOSS_TITLE", "DEMO_TITLE", "END_DAILY_TITLE"][mode]


## Rows of the daily board as shown, for tests.
func board_rows() -> int:
	return _board.get_child_count() if _board != null else 0


func _build_texts(column: VBoxContainer) -> void:
	if is_record:
		var badge: PanelContainer = PanelContainer.new()
		badge.theme_type_variation = &"BadgePanel"
		badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		column.add_child(badge)
		var badge_label: Label = Label.new()
		badge_label.theme_type_variation = &"SectionLabel"
		badge_label.text = "END_RECORD"
		badge_label.uppercase = true
		badge.add_child(badge_label)
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = title_key()
	title.uppercase = true
	if mode == Mode.LOSS:
		title.add_theme_color_override("font_color", Palette.negative())
	elif mode != Mode.DAILY:
		title.add_theme_color_override("font_color", Palette.lamp())
	column.add_child(title)
	var text: Label = Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(800.0, 0.0)
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	match mode:
		Mode.WIN:
			text.text = "%s %s" % [tr("END_WIN_TEXT").format({"bonus": bonus}), tr("END_WIN_MORE")]
		Mode.LOSS:
			text.text = tr("END_LOSS_TEXT")
		Mode.DEMO:
			text.text = "%s %s" % [tr("END_WIN_TEXT").format({"bonus": bonus}), tr("DEMO_TEXT")]
		Mode.DAILY:
			text.text = tr("TIP_DAILY")
	column.add_child(text)


func _build_stats(column: VBoxContainer) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	_stat(row, "END_DEPTH", "%d m" % depth, Palette.TEXT)
	_stat(row, "END_BANKED", str(banked), Palette.gold())
	_stat(row, "END_SCORE", str(score), Palette.ACCENT)


func _stat(row: HBoxContainer, caption: String, value: String, color: Color) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"RowPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", -10)
	panel.add_child(box)
	var name_label: Label = Label.new()
	name_label.theme_type_variation = &"SectionLabel"
	name_label.text = caption
	name_label.uppercase = true
	name_label.add_theme_color_override("font_color", Palette.TEXT_DIM)
	box.add_child(name_label)
	var number: Label = Label.new()
	number.theme_type_variation = &"ScoreLabel"
	number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	number.text = value
	number.add_theme_color_override("font_color", color)
	box.add_child(number)


func _build_board(column: VBoxContainer) -> void:
	var caption: Label = Label.new()
	caption.theme_type_variation = &"SectionLabel"
	caption.text = "DAILY_BOARD"
	caption.uppercase = true
	column.add_child(caption)
	_board = VBoxContainer.new()
	_board.add_theme_constant_override("separation", 4)
	column.add_child(_board)
	Platform.backend.leaderboard_received.connect(_on_board)
	Platform.backend.fetch_top(board_name, 5)


func _on_board(board: String, entries: Array[LeaderboardEntry], success: bool) -> void:
	if board != board_name or _board == null:
		return
	for child: Node in _board.get_children():
		child.queue_free()
	if not success or entries.is_empty():
		var empty: Label = Label.new()
		empty.theme_type_variation = &"DimLabel"
		empty.text = "DAILY_EMPTY"
		_board.add_child(empty)
		return
	for entry: LeaderboardEntry in entries:
		var panel: PanelContainer = PanelContainer.new()
		panel.theme_type_variation = &"RowPanel"
		_board.add_child(panel)
		var row: HBoxContainer = HBoxContainer.new()
		panel.add_child(row)
		var who: Label = Label.new()
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		var player: String = tr("DAILY_YOU") if entry.is_local_player else entry.player_name
		who.text = "%d.  %s" % [entry.rank, player]
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if entry.is_local_player:
			who.add_theme_color_override("font_color", Palette.ACCENT)
		row.add_child(who)
		var points: Label = Label.new()
		points.theme_type_variation = &"NumberLabel"
		points.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		points.text = str(entry.score)
		row.add_child(points)


func _build_buttons(column: VBoxContainer) -> void:
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, 6.0)
	column.add_child(gap)
	if mode == Mode.DEMO:
		var wish: Button = _button(column, "DEMO_WISHLIST", true)
		wish.pressed.connect(_on_wishlist)
		_thanks = Label.new()
		_thanks.theme_type_variation = &"AccentLabel"
		_thanks.text = "DEMO_THANKS"
		_thanks.visible = false
		column.add_child(_thanks)
		_again = wish
		_button(column, "DEMO_KEEP", false).pressed.connect(again_pressed.emit)
	else:
		_again = _button(column, "END_AGAIN", true)
		_again.pressed.connect(again_pressed.emit)
	_button(column, "END_MENU", false).pressed.connect(menu_pressed.emit)


func _button(parent: Control, text: String, primary: bool) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 80.0)
	if primary:
		button.theme_type_variation = &"PrimaryButton"
	parent.add_child(button)
	return button


## No store call is made: the page of the full game does not exist yet. The button only
## tells the player where to look. Wire the store page here when there is one.
func _on_wishlist() -> void:
	Audio.play_ui(&"ui_confirm")
	_thanks.visible = true
