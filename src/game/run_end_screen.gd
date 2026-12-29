class_name RunEndScreen
extends Control
## Shown when a descent ends: win, blackout, the end of the demo, a finished daily
## dig or the verdict on a contract.

signal again_pressed
signal menu_pressed
## After a win: on into the mine under the heart.
signal deeper_pressed

enum Mode { WIN, LOSS, DEMO, DAILY, CONTRACT_DONE, CONTRACT_FAILED, WEEKLY, ENDLESS }

## Free height that stays above and below the panel together.
const AIR: float = 40.0
## Rows of a best list shown above the attempt that was just made.
const SHOWN_ROWS: int = 3
## On a phone, and at the end of the demo: the whole panel, and the column beside the texts.
const PHONE_WIDTH: float = 1420.0
const PHONE_SIDE: float = 520.0

var mode: Mode = Mode.WIN
var depth: int = 0
var banked: int = 0
var score: int = 0
var bonus: int = 0
## Coins that stayed down there with his pack, see StakeRules.
var stake: int = 0
var is_record: bool = false
var board_name: String = ""
## Who keeps the list: the platform, or the best lists on this device.
var board_source: PlatformBackend
## Id of the attempt on the list that was just made.
var own_row: String = ""
## Number of the shift this win has opened, 0 for none.
var opened_shift: int = 0
## Cable and shift of a new seal in the ledger, x below 0 for none.
var seal: Vector2i = Vector2i(-1, 0)
## Round of an endless mine it ended in.
var round_number: int = 1
## The Old Drum came up, not one more heart.
var is_drum: bool = false
## Translation key of the contract this is about.
var subject: String = ""
## True where the full game is one purchase away (mobile) instead of another store page.
var can_unlock: bool = false
## What to go for next, shown under the text. null for none.
var next_goal: NextGoal

var _panel: PanelContainer
var _again: Button
var _board: VBoxContainer
var _picture: EndPicture
var _thanks: Label


func _ready() -> void:
	name = "RunEndScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Parts.dim(self, 0.84)
	var center: Container = PhonePage.frame(self)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(900.0, 0.0)
	_panel.add_to_group(Toast.AVOID)
	center.add_child(_panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	# A phone is wide and low: the list and the buttons stand beside the texts, so the screen
	# can be drawn larger. The end of the demo has too much to show for one column.
	var side: VBoxContainer = column
	if PhonePage.active() or mode == Mode.DEMO:
		_panel.custom_minimum_size.x = PHONE_WIDTH
		var halves: HBoxContainer = HBoxContainer.new()
		halves.add_theme_constant_override("separation", 28)
		_panel.add_child(halves)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		halves.add_child(column)
		side = VBoxContainer.new()
		side.add_theme_constant_override("separation", 14)
		side.custom_minimum_size.x = PHONE_SIDE
		side.alignment = BoxContainer.ALIGNMENT_END
		halves.add_child(side)
	else:
		_panel.add_child(column)
	_picture = EndPicture.create(picture_of(mode))
	var listed: bool = mode == Mode.DAILY or mode == Mode.WEEKLY or mode == Mode.ENDLESS
	if listed or (mode == Mode.DEMO and PhonePage.active()):
		_picture.custom_minimum_size.y = EndPicture.HEIGHT_LOW
	_picture.visible = not (listed and PhonePage.active())
	side.add_child(_picture)
	_build_texts(column)
	_build_stats(column)
	if mode == Mode.DAILY or mode == Mode.WEEKLY or mode == Mode.ENDLESS:
		_build_board(side)
	_build_next(column)
	_build_buttons(side)
	_panel.minimum_size_changed.connect(_make_room)
	_make_room()
	UiOverlay.focus(_again)
	Juice.fade_in(self, 0.3)
	await get_tree().process_frame
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.3, 0.9)


## The picture gives way when a long list and it do not fit the screen together.
func _make_room() -> void:
	if _picture.visible and not PhonePage.active():
		_picture.visible = _panel.get_combined_minimum_size().y <= size.y - AIR


## What the picture over the results shows.
static func picture_of(how: Mode) -> EndPicture.Scene:
	match how:
		Mode.LOSS, Mode.CONTRACT_FAILED:
			return EndPicture.Scene.FALLEN
		Mode.WIN, Mode.DEMO:
			return EndPicture.Scene.HEART
	return EndPicture.Scene.HOME


## True for an end with the heart on the cable: it rides up before the words come.
func brings_the_heart() -> bool:
	return mode == Mode.WIN or mode == Mode.DEMO


func again_button() -> Button:
	return _again


func title_key() -> String:
	if is_drum:
		return "END_DRUM_TITLE"
	var keys: PackedStringArray = [
		"END_WIN_TITLE",
		"END_LOSS_TITLE",
		"DEMO_TITLE",
		"END_DAILY_TITLE",
		"CONTRACT_DONE_TITLE",
		"CONTRACT_FAILED_TITLE",
		"END_WEEKLY_TITLE",
		"END_ENDLESS_TITLE"
	]
	return keys[mode]


## The line that says what to go for next, translated and filled in.
static func goal_text(goal: NextGoal) -> String:
	var values: Dictionary = {"have": goal.have, "need": goal.need}
	if goal.upgrade != &"":
		values["upgrade"] = TranslationServer.translate(UpgradeTable.name_key(goal.upgrade))
	if goal.cable >= 0:
		values["cable"] = TranslationServer.translate(CableTable.name_key(goal.cable))
	values["shift"] = TranslationServer.translate(ShiftTable.name_key(maxi(goal.shift - 1, 0)))
	if goal.kind == NextGoal.Kind.HOOK:
		values["name"] = TranslationServer.translate(HeartTable.name_key(goal.nature))
	if goal.kind == NextGoal.Kind.SEAL:
		values["shift"] = TranslationServer.translate(ShiftTable.name_key(goal.shift))
	values["next"] = TranslationServer.translate(ShiftTable.name_key(goal.shift))
	if goal.contract >= 0:
		values["contract"] = TranslationServer.translate(ContractTable.name_key(goal.contract))
	return TranslationServer.translate(goal.key()).format(values)


## The next goal as shown, for tests. Empty when there is none.
func next_text() -> String:
	return goal_text(next_goal) if next_goal != null and mode != Mode.DEMO else ""


func _build_next(column: VBoxContainer) -> void:
	var line: String = next_text()
	if line.is_empty():
		return
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"RowPanel"
	column.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	var caption: Label = Label.new()
	caption.theme_type_variation = &"SectionLabel"
	caption.text = "NEXT_TITLE"
	caption.uppercase = true
	caption.add_theme_color_override("font_color", Palette.ACCENT)
	box.add_child(caption)
	var text: Label = Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(780.0, 0.0)
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.text = line
	box.add_child(text)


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
	if mode == Mode.LOSS or mode == Mode.CONTRACT_FAILED:
		title.add_theme_color_override("font_color", Palette.negative())
	elif mode != Mode.DAILY and mode != Mode.WEEKLY:
		title.add_theme_color_override("font_color", Palette.lamp())
	column.add_child(title)
	var text: Label = Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(800.0, 0.0)
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	match mode:
		Mode.WIN when is_drum:
			text.text = tr("END_DRUM_TEXT")
		Mode.WIN:
			var more: String = tr("END_WIN_MORE")
			if opened_shift > 0:
				more = tr("END_SHIFT_OPEN").format({"name": tr(ShiftTable.name_key(opened_shift))})
			if seal.x >= 0:
				var cable: String = tr(CableTable.name_key(seal.x))
				var shift: String = tr(ShiftTable.name_key(seal.y)) if seal.y > 0 else ""
				var key: String = "END_SEAL_SHIFT" if seal.y > 0 else "END_SEAL"
				more = Phrase.next(more, tr(key).format({"cable": cable, "shift": shift}))
			text.text = Phrase.next(tr("END_WIN_TEXT").format({"bonus": bonus}), more)
		Mode.LOSS:
			text.text = tr("END_LOSS_TEXT")
			if stake > 0:
				text.text = Phrase.count("END_LOSS_STAKE", stake)
		Mode.DEMO:
			var paid: String = tr("END_WIN_TEXT").format({"bonus": bonus})
			text.text = Phrase.next(paid, tr("DEMO_SAVE"))
		Mode.DAILY:
			text.text = tr("TIP_DAILY")
		Mode.WEEKLY:
			text.text = tr("END_WEEKLY_TEXT")
		Mode.ENDLESS:
			text.text = tr("END_ENDLESS_TEXT").format({"round": round_number})
		Mode.CONTRACT_DONE:
			var paid: String = tr("CONTRACT_DONE_TEXT").format({"bonus": bonus})
			text.text = Phrase.named(tr(subject), paid)
		Mode.CONTRACT_FAILED:
			text.text = Phrase.named(tr(subject), tr("CONTRACT_FAILED_TEXT"))
	column.add_child(text)
	if mode == Mode.DEMO:
		column.add_child(DemoOutlook.new())
		var promise: Label = text.duplicate()
		promise.text = DemoOutlook.promise()
		column.add_child(promise)


func _build_stats(column: VBoxContainer) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	_count(
		_stat(row, "END_DEPTH", Phrase.metres(depth), Palette.TEXT), tr("UNIT_METRES"), depth, 0.15
	)
	_count(_stat(row, "END_BANKED", str(banked), Palette.gold()), "%d", banked, 0.4)
	_count(_stat(row, "END_SCORE", str(score), Palette.ACCENT), "%d", score, 0.65)


## The number runs up from nothing to what was reached.
func _count(number: Label, pattern: String, value: int, wait: float) -> void:
	if Juice.reduced_motion or value <= 0:
		return
	var tween: Tween = number.create_tween()
	tween.tween_interval(wait)
	(
		tween
		. tween_method(func(now: int) -> void: number.text = pattern % now, 0, value, 0.7)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT)
	)


func _stat(row: HBoxContainer, caption: String, value: String, color: Color) -> Label:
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
	return number


func _build_board(column: VBoxContainer) -> void:
	var caption: Label = Label.new()
	caption.theme_type_variation = &"SectionLabel"
	caption.text = "DAILY_BOARD"
	if mode != Mode.DAILY:
		caption.text = "WEEKLY_BOARD" if mode == Mode.WEEKLY else "ENDLESS_BOARD"
	caption.uppercase = true
	column.add_child(caption)
	_board = VBoxContainer.new()
	_board.add_theme_constant_override("separation", 4)
	column.add_child(_board)
	var source: PlatformBackend = board_source if board_source != null else Platform.backend
	source.leaderboard_received.connect(_on_board)
	var rows: int = WeeklyRules.ROWS
	if source is NullBackend and own_row != "":
		# The whole list on this device, so this attempt is found under the top even far down.
		rows = NullBackend.MAX_ROWS_PER_BOARD
	source.fetch_top(board_name, rows)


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
		var own: bool = entry.is_local_player or (entry.player_id == own_row and own_row != "")
		# The top of the list and this attempt: the screen keeps room for the next goal.
		if entry.rank > SHOWN_ROWS and not own:
			continue
		var panel: PanelContainer = PanelContainer.new()
		panel.theme_type_variation = &"RowPanel"
		_board.add_child(panel)
		var row: HBoxContainer = HBoxContainer.new()
		panel.add_child(row)
		var who: Label = Label.new()
		who.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		# On a list of this device the rows are attempts, elsewhere they are people.
		var player: String = entry.player_name
		if entry.is_local_player:
			player = tr("DAILY_YOU")
		elif board_source != null:
			player = row_text(entry.player_name)
		who.text = "%d.  %s" % [entry.rank, player]
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if entry.is_local_player or (entry.player_id == own_row and own_row != ""):
			who.add_theme_color_override("font_color", Palette.ACCENT)
		row.add_child(who)
		var points: Label = Label.new()
		points.theme_type_variation = &"NumberLabel"
		points.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		points.text = Phrase.metres(entry.score) if mode == Mode.ENDLESS else str(entry.score)
		row.add_child(points)


## An attempt is kept with the key of its cable, so the list speaks the language of today.
static func row_text(name: String) -> String:
	var parts: PackedStringArray = name.split(DescentEnd.LABEL_GAP)
	for at: int in parts.size():
		parts[at] = str(TranslationServer.translate(parts[at]))
	return DescentEnd.LABEL_GAP.join(parts)


func _build_buttons(column: VBoxContainer) -> void:
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, 6.0)
	column.add_child(gap)
	if mode == Mode.DEMO:
		var wish: Button = Parts.button(
			column, "DEMO_UNLOCK" if can_unlock else "DEMO_WISHLIST", true
		)
		wish.pressed.connect(_on_unlock if can_unlock else _on_wishlist)
		_thanks = Label.new()
		_thanks.theme_type_variation = &"AccentLabel"
		_thanks.text = "DEMO_THANKS"
		_thanks.visible = false
		column.add_child(_thanks)
		_again = wish
		Parts.button(column, "DEMO_KEEP", false).pressed.connect(again_pressed.emit)
	elif mode == Mode.CONTRACT_DONE:
		_again = Parts.button(column, "END_MENU", true)
		_again.pressed.connect(menu_pressed.emit)
		Parts.button(column, "CONTRACT_AGAIN", false).pressed.connect(again_pressed.emit)
		return
	elif mode == Mode.WIN:
		_again = Parts.button(column, "END_DEEPER", true)
		_again.pressed.connect(deeper_pressed.emit)
		Parts.button(column, "END_AGAIN", false).pressed.connect(again_pressed.emit)
	else:
		var contracts: bool = mode == Mode.CONTRACT_FAILED
		_again = Parts.button(column, "CONTRACT_AGAIN" if contracts else "END_AGAIN", true)
		_again.pressed.connect(again_pressed.emit)
	var menu: Button = Parts.button(column, "END_MENU", false)
	menu.pressed.connect(menu_pressed.emit)
	if _board != null and not PhonePage.active():
		# The list needs the height: both buttons share one line.
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		column.add_child(line)
		for button: Button in [_again, menu]:
			button.reparent(line)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Down and up go between them as well, like on every other last screen.
		_again.focus_neighbor_bottom = _again.get_path_to(menu)
		menu.focus_neighbor_top = menu.get_path_to(_again)


## Mobile: the wall offers the unlock. The answer comes back as a change of ownership.
func _on_unlock() -> void:
	Audio.play_ui(&"ui_confirm")
	if not Platform.entitlements.changed.is_connected(_on_ownership_changed):
		Platform.entitlements.changed.connect(_on_ownership_changed)
	Platform.entitlements.purchase_full_game()


func _on_ownership_changed() -> void:
	if not Platform.entitlements.is_full_game():
		return
	_thanks.text = "DEMO_UNLOCKED"
	_thanks.visible = true
	_again.visible = false


## Opens the store page of the full game, but only once it has its own app id
## (`GameConfig.has_store_page`). Before that, or without a platform that can open it, a
## toast says the page is not there yet; nothing opens Spacewar's page.
func _on_wishlist() -> void:
	Audio.play_ui(&"ui_confirm")
	if open_store(Platform.backend, GameConfig.STEAM_APP_ID):
		_thanks.visible = true
		return
	Events.toast_requested.emit("DEMO_STORE_LATER")


## True when the store page was opened.
static func open_store(backend: PlatformBackend, app_id: int) -> bool:
	return GameConfig.has_store_page(app_id) and backend.open_store_page(app_id)
