class_name GameHud
extends MarginContainer
## Everything the player reads while digging: the instruments (HudGauges), money, tools, the
## next goal, tips and banners. Only shows what the sim and the profile say.

signal pause_pressed

const TIP_SECONDS: float = 7.0
## How long the first look at the gauges explains them, one after the other.
const HELP_SECONDS: float = HudGauges.LEGEND_STEP * 3.0
const HELP_HINT: String = "HELP_GAUGES"
## Trips after which the keys at the bottom are gone.
const HINT_DIVES: int = 3
## How much larger a phone shows the instruments, the money with the goal, and the tips. The
## instruments still end above the band the miner moves in.
const PHONE_DIALS: float = 1.5
const PHONE_MONEY: float = 1.25
const PHONE_TIPS: float = 1.25
const PHONE_TIP_WIDTH: float = 900.0
## With all four tools at the right edge there is this much room for a line at the foot.
const TIP_WIDTH: float = 840.0

var sim: MineSim
var profile: Profile
var daily: bool = false
## True on a touch screen: the buttons show how many tools are left.
var counts_on_buttons: bool = false
## The contract being played, -1 for none.
var contract: int = -1

var _gauges: HudGauges
var _money: Label
var _money_panel: PanelContainer
var _shown_money: float = -1.0
## Seconds until the coins of a sale reach the purse.
var _money_waits: float = 0.0
var _goal_panel: PanelContainer
## The purse, the pause button and the goal.
var _right: Control
var _goal_name: Label
var _goal_bar: GaugeBar
var _goal_cost: Label
var _goal_coin: HudIcon
var _goal_limit: Label
var _items: HBoxContainer
var _pitons: HudDial
var _bombs: HudDial
var _runner: HudDial
var _fork: HudDial
var _hints: HintBar
var _banner: HudBanner
var _tip_panel: PanelContainer
var _tip: Label
var _tip_left: float = 0.0
## The tip on screen was given below: up at the winch it is old news.
var _tip_is_from_below: bool = false
var _is_dark: bool = false
var _prompt: PanelContainer
var _prompt_hints: HintBar
var _prompt_action: StringName = &""
var _prompt_label: String = ""
var _cache: Dictionary[StringName, String] = {}
var _solid: Array[Control] = []


func _ready() -> void:
	name = "Content"
	SafeArea.keep(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		add_theme_constant_override("margin_" + side, 34)
	add_theme_constant_override("margin_top", 22)
	add_theme_constant_override("margin_bottom", 24)
	_build_left()
	_build_right()
	_build_bottom()
	_build_center()
	var title: int = HudBanner.sizes_of(HudBanner.TITLE).x
	var sub: int = HudBanner.sizes_of(HudBanner.SUB).x
	add_child(LettersAhead.create({&"BannerLabel": title, &"AccentLabel": sub, &"TipLabel": 30}))


## Call every frame.
func refresh(delta: float) -> void:
	if sim == null:
		return
	var best: int = maxi(profile.best_depth, sim.max_depth)
	var endless: bool = EndlessRules.runs(sim)
	var mode: String = tr(ShiftTable.name_key(sim.shift)) if sim.shift > 0 else ""
	if endless:
		mode = tr("GAME_ROUND").format({"round": sim.round_number + 1})
	_gauges.refresh(sim, best, mode, profile.descents == 0)
	_gauges.advance(delta, _banner.visible)
	_refresh_money(delta)
	_refresh_goal()
	# Whoever has come up a few times knows the keys.
	_hints.visible = profile.descents == 0 and sim.dives < HINT_DIVES and not counts_on_buttons
	_items.visible = not counts_on_buttons
	_pitons.visible = sim.gear.pitons > 0 or sim.pitons_left > 0
	_bombs.visible = sim.gear.dynamite > 0
	_refresh_tool(_pitons, &"pitons", sim.pitons_left)
	_refresh_tool(_bombs, &"bombs", sim.dynamite_left)
	_runner.visible = sim.gear.runner > 0
	_refresh_tool(_runner, &"runner", sim.runner.left(sim))
	_fork.visible = sim.gear.fork > 0.0
	# The tone has to die away before he can strike again.
	_refresh_tool(_fork, &"fork", 1 if sim.fork.rest == 0 else 0)
	if _tip_left > 0.0:
		_tip_left -= delta
		if _tip_is_from_below and sim.at_base():
			_tip_left = 0.0
		if _tip_left <= 0.0:
			# Hidden when gone, so a toast may stand where it was.
			Juice.fade_out(_tip_panel, 0.4).tween_callback(_hide_old_tip)
	_explain_gauges()


## A few metres into the very first dive the gauges are explained once, under them.
func _explain_gauges() -> void:
	if daily or contract >= 0 or sim.depth() < 3 or profile.hints_seen.has(HELP_HINT):
		return
	# The big words first: the notes would lie under them.
	if _banner.visible:
		return
	if show_gauge_help():
		profile.claim_hint(HELP_HINT)


## The instruments come on one after the other, for the first look at a mine.
func arrive() -> void:
	_gauges.arrive()


## Holds every toast back while the lamp goes out: nothing is to be read in the dark.
func hush(quiet: bool) -> void:
	if quiet and not is_in_group(Toast.AVOID):
		add_to_group(Toast.AVOID)
	elif not quiet and is_in_group(Toast.AVOID):
		remove_from_group(Toast.AVOID)


## Says what each gauge counts, one after the other. False when it is already at it.
func show_gauge_help() -> bool:
	return _gauges.start_legend()


func gauge_help_shown() -> bool:
	return _gauges.is_explaining()


## A one line tip at the bottom. text is already translated.
func show_tip(text: String) -> void:
	_tip.text = text
	# Two lines rather than under the wheel, the drum or the dials of the tools.
	var room: float = PHONE_TIP_WIDTH if Mobile.is_phone() else TIP_WIDTH
	var font: Font = _tip.get_theme_font("font")
	var wide: float = font.get_string_size(text, 0, -1, _tip.get_theme_font_size("font_size")).x
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD if wide > room else TextServer.AUTOWRAP_OFF
	_tip.custom_minimum_size.x = room if wide > room else 0.0
	_tip_panel.reset_size()
	_tip_left = TIP_SECONDS
	_tip_is_from_below = sim != null and not sim.at_base()
	_tip_panel.visible = true
	Juice.fade_in(_tip_panel, 0.25)


func _hide_old_tip() -> void:
	if _tip_left <= 0.0:
		_tip_panel.visible = false


func tip_text() -> String:
	return _tip.text if _tip_left > 0.0 else ""


## Big words across the top: a new layer, a cut cable.
func show_banner(title: String, sub: String, color: Color = Palette.TEXT) -> void:
	_banner.announce(title, sub, color)


## The same for news that can wait until the banner that hangs there has been read.
func show_banner_after(title: String, sub: String, color: Color) -> void:
	_banner.after(title, sub, color)


## What was just said is no longer true: the big words and the tip go at once.
func take_back() -> void:
	_banner.fold()
	_tip_left = 0.0
	_tip_panel.visible = false


## The air is gone: nothing more to be told or bought down here.
func go_dark() -> void:
	take_back()
	_is_dark = true
	_goal_panel.visible = false


## Where the banner stands, so rising words can keep out of it.
func banner_area() -> Rect2:
	return _banner.covers()


func banner_text() -> String:
	return _banner.title()


## The key prompt above the miner's head at the surface. Empty action hides it, and so do
## fingers: a button of TouchControls says the same.
func set_prompt(action: StringName, label: String) -> void:
	var shown: bool = action != &"" and InputHints.device != InputGlyphs.Device.TOUCH
	if action == _prompt_action and label == _prompt_label and shown == _prompt.visible:
		return
	_prompt_action = action
	_prompt_label = label
	_prompt.visible = shown
	if action != &"":
		_prompt_hints.set_hints([action], [label])


## What can be done where the miner stands, a translation key. Empty for nothing.
func prompt_label() -> String:
	return _prompt_label


## The action a click on this point of the screen stands for: a tool, or what the panel over
## the winch offers. Empty for none.
func action_at(point: Vector2) -> StringName:
	var ways: Dictionary[Control, StringName] = {
		_pitons: &"action_secondary",
		_bombs: &"use_dynamite",
		_runner: MinerHands.SEND,
		_fork: MinerHands.STRIKE,
		_prompt: &"open_shop"
	}
	for part: Control in ways:
		if part.is_visible_in_tree() and part.get_global_rect().has_point(point):
			return ways[part]
	return &""


## Panels that could cover the miner, in canvas units. The camera keeps him clear of them.
func blockers() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for panel: Control in _solid:
		if panel.is_visible_in_tree():
			rects.append(panel.get_global_rect())
	return rects


## Where the goal under the purse ends, also while there is none yet: it comes with the first ore.
func goal_foot() -> float:
	var row: Control = _money_panel.get_parent()
	var column: Control = row.get_parent()
	var high: float = _goal_panel.get_combined_minimum_size().y
	high += float(column.get_theme_constant(&"separation"))
	return row.get_global_rect().end.y + high * row.get_global_transform().get_scale().y


## The middle of the purse on the screen, where coins fly to.
func purse_spot() -> Vector2:
	return _money_panel.get_global_rect().get_center()


## The number waits for the coins that are on their way.
func hold_money(seconds: float) -> void:
	_money_waits = seconds


func punch_money() -> void:
	_money_panel.pivot_offset = _money_panel.size * 0.5
	Juice.punch(_money_panel, 0.2, 0.25)


func punch_bag() -> void:
	if not Juice.reduced_motion:
		_gauges.bag.nudge()


## The count of a tool; the last one gone leaves an empty ring.
func _refresh_tool(tool: HudDial, key: StringName, left: int) -> void:
	_show(tool.number, key, str(left))
	tool.modulate = Color.WHITE if left > 0 else Color(0.6, 0.6, 0.62)


func _show(label: Label, key: StringName, text: String) -> void:
	if _cache.get(key, "") == text and label.text == text:
		return
	_cache[key] = text
	label.text = text


func _refresh_money(delta: float) -> void:
	var target: float = float(sim.banked if daily or contract >= 0 else profile.money)
	if _shown_money < 0.0:
		_shown_money = target
	_money_waits -= delta
	if _money_waits > 0.0:
		return
	var speed: float = maxf(absf(target - _shown_money) * 5.0, 40.0)
	_shown_money = move_toward(_shown_money, target, speed * delta)
	_show(_money, &"money", str(roundi(_shown_money)))


## The goal panel of a contract: what is asked for, how far it is, and what may go wrong.
func _refresh_contract() -> void:
	_goal_panel.visible = true
	var done: Vector2i = ContractRules.progress(contract, sim)
	_show(_goal_name, &"goal", tr(ContractTable.name_key(contract)))
	_show(_goal_cost, &"goal_cost", "%d / %d" % [done.x, done.y])
	_goal_bar.value = float(done.x) / float(maxi(done.y, 1))
	var limits: PackedStringArray = PackedStringArray()
	var seconds: int = ContractRules.seconds_left(contract, sim)
	if seconds >= 0:
		limits.append("%d:%02d" % [seconds / 60, seconds % 60])
	var dives: int = ContractRules.dives_left(contract, sim)
	if dives >= 0:
		limits.append(tr("CONTRACT_DIVES").format({"count": dives}))
	var cap: Vector2i = ContractRules.cap(contract, sim)
	if cap.x >= 0:
		var pattern: String = tr("CONTRACT_LIMIT_%s" % ContractTable.id_of(contract).to_upper())
		limits.append(pattern.format({"now": cap.x, "most": cap.y}))
	_show(_goal_limit, &"goal_limit", "   ".join(limits))
	_goal_limit.visible = not limits.is_empty()
	_warn_limit((seconds >= 0 and seconds < 30) or (cap.y > 0 and cap.x * 4 >= cap.y * 3))


## The bet of this trip, for as long as it can be won. False when there is none.
func _refresh_bet() -> bool:
	if not TaleRules.bet_stands(sim):
		return false
	var done: Vector3i = TaleRules.bet_progress(sim)
	var key: String = "%s_GOAL" % TaleTable.IDS[sim.tales.now].to_upper()
	_goal_panel.visible = true
	_show(_goal_name, &"goal", tr(key).format({"goal": done.y}))
	_show(_goal_cost, &"goal_cost", "%d / %d" % [mini(done.x, done.y), done.y])
	_goal_bar.visible = true
	_goal_coin.visible = false
	_goal_bar.value = float(done.x) / float(maxi(done.y, 1))
	_goal_bar.color = Palette.gold()
	_goal_limit.visible = done.z >= 0
	if done.z >= 0:
		var fast: bool = sim.tales.now == TaleTable.Tale.BET_FAST
		var bends: String = tr("BET_PLUMB_LEFT").format({"count": done.z})
		_show(_goal_limit, &"goal_limit", "%d:%02d" % [done.z / 60, done.z % 60] if fast else bends)
		_warn_limit(done.z < 15 if fast else done.z == 0)
	return true


## The order of this mine, for as long as it can be filled. False when there is none.
func _refresh_order() -> bool:
	var cap: Vector2i = Vector2i(-1, 0)
	var open: bool = OrderRules.status(sim) == OrderRules.Status.OPEN
	if open:
		cap = OrderRules.cap(sim)
	_goal_limit.visible = cap.x >= 0
	if not open:
		return false
	_goal_panel.visible = true
	var done: Vector2i = OrderRules.progress(sim)
	var title: String = tr(OrderTable.name_key(sim.order))
	_show(_goal_name, &"goal", tr("ORDER_TITLE").format({"name": title}))
	_show(_goal_cost, &"goal_cost", "%d / %d" % [done.x, done.y])
	_goal_bar.visible = true
	_goal_coin.visible = false
	_goal_bar.value = float(done.x) / float(maxi(done.y, 1))
	_goal_bar.color = Palette.lamp()
	if cap.x >= 0:
		var pattern: String = tr("ORDER_LIMIT_%s" % OrderTable.id_of(sim.order).to_upper())
		_show(_goal_limit, &"goal_limit", pattern.format({"now": cap.x, "most": cap.y}))
		_warn_limit(cap.x * 4 >= cap.y * 3 and cap.y > 0)
	return true


func _warn_limit(close: bool) -> void:
	_goal_limit.add_theme_color_override(
		"font_color", Palette.negative() if close else Palette.lamp()
	)


func _refresh_goal() -> void:
	if _is_dark:
		return
	if contract >= 0:
		_refresh_contract()
		return
	if _refresh_bet() or _refresh_order():
		return
	# The first ore brings the first goal.
	_goal_panel.visible = not daily and (profile.total_sold > 0 or sim.cargo_count() > 0)
	if not _goal_panel.visible:
		return
	var full_game: bool = Platform.entitlements.is_full_game()
	var goal: GoalRules = GoalRules.next(profile, sim.cargo_value(), sim.depth(), full_game)
	var title: String = "GAME_NEXT_GOAL"
	var what: String = tr(UpgradeTable.name_key(goal.upgrade))
	var progress: String = "%d / %d" % [mini(goal.have, goal.need), goal.need]
	match goal.kind:
		GoalRules.Kind.BUY:
			# Paid for only with the ore still in the bag: it has to be sold first.
			title = "GAME_GOAL_BUY" if profile.money >= goal.need else "GAME_GOAL_SELL"
			progress = str(goal.need)
		GoalRules.Kind.CABLE:
			what = tr(CableTable.name_key(goal.cable))
		GoalRules.Kind.HEART:
			what = tr("GAME_GOAL_HEART")
			progress = "%d m" % goal.have
		GoalRules.Kind.DEPTH:
			what = tr("GAME_GOAL_DEPTH").format({"depth": goal.need})
			progress = "%d m" % goal.have
	_show(_goal_name, &"goal", tr(title).format({"name": what}))
	_show(_goal_cost, &"goal_cost", progress)
	_goal_bar.visible = goal.kind != GoalRules.Kind.BUY
	_goal_coin.visible = not _goal_bar.visible
	_goal_bar.value = goal.share()
	_goal_bar.color = Palette.gold() if goal.share() >= 1.0 else Palette.TEXT_DIM


func _panel(parent: Control) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"HudPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel


func _label(parent: Control, variation: StringName, text: String = "") -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if text.is_empty():
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	parent.add_child(label)
	return label


func _column(horizontal: int, vertical: int, zoom: float = 1.0) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = horizontal
	column.size_flags_vertical = vertical
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	HandScale.add(self, column, zoom)
	return column


func _build_left() -> void:
	_gauges = HudGauges.new()
	_gauges.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_gauges.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	HandScale.add(self, _gauges, PHONE_DIALS)
	_solid.append_array([_gauges, _gauges.legend])
	_gauges.add_to_group(Toast.AVOID)
	_gauges.legend.add_to_group(Toast.AVOID)


func _build_right() -> void:
	var column: VBoxContainer = _column(
		Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN, PHONE_MONEY
	)
	var top: HBoxContainer = HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_END
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	_money_panel = _panel(top)
	column.add_to_group(Toast.AVOID)
	_right = column
	var money_row: HBoxContainer = HBoxContainer.new()
	money_row.add_theme_constant_override("separation", 10)
	_money_panel.add_child(money_row)
	money_row.add_child(HudIcon.create(HudIcon.Kind.COIN, 42.0))
	_money = _label(money_row, &"GoldLabel")
	_money.custom_minimum_size = Vector2(90.0, 0.0)
	_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var pause: Button = Button.new()
	pause.name = "PauseButton"
	pause.theme_type_variation = &"SmallButton"
	pause.text = "GAME_PAUSE"
	pause.focus_mode = Control.FOCUS_NONE
	pause.custom_minimum_size = Vector2(0.0, 72.0 if Mobile.is_phone() else 64.0)
	pause.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause.pressed.connect(pause_pressed.emit)
	top.add_child(pause)
	_goal_panel = _panel(column)
	_goal_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	var goal_box: VBoxContainer = VBoxContainer.new()
	goal_box.add_theme_constant_override("separation", 4)
	_goal_panel.add_child(goal_box)
	_goal_name = _label(goal_box, &"DimLabel")
	var goal_row: HBoxContainer = HBoxContainer.new()
	goal_box.add_child(goal_row)
	_goal_bar = GaugeBar.create(Palette.gold(), 10, 200.0)
	_goal_bar.custom_minimum_size.y = 16.0
	goal_row.add_child(_goal_bar)
	_goal_coin = HudIcon.create(HudIcon.Kind.COIN, 30.0)
	goal_row.add_child(_goal_coin)
	_goal_coin.visible = false
	_goal_cost = _label(goal_row, &"DimLabel")
	_goal_cost.add_theme_color_override("font_color", Palette.gold())
	_goal_limit = _label(goal_box, &"DimLabel")
	_goal_limit.visible = false
	_solid.append_array([_money_panel, _goal_panel])


func _build_bottom() -> void:
	_hints = HintBar.new()
	_hints.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_hints.size_flags_vertical = Control.SIZE_SHRINK_END
	_hints.set_hints(
		[&"move_left", &"move_down", &"move_right", &"action_primary"],
		["", "", "HINT_DIG", "HINT_REEL"]
	)
	add_child(_hints)
	_items = HBoxContainer.new()
	_items.size_flags_horizontal = Control.SIZE_SHRINK_END
	_items.size_flags_vertical = Control.SIZE_SHRINK_END
	_items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_items)
	_pitons = _tool(HudIcon.Kind.PITON, &"action_secondary")
	_bombs = _tool(HudIcon.Kind.DYNAMITE, &"use_dynamite")
	_runner = _tool(HudIcon.Kind.RUNNER, MinerHands.SEND)
	_fork = _tool(HudIcon.Kind.FORK, MinerHands.STRIKE)
	for part: Control in [_hints, _items]:
		part.add_to_group(Toast.AVOID)


## A ring with the tool in it, how many are left on its plate and the key that uses it above.
func _tool(icon: HudIcon.Kind, action: StringName) -> HudDial:
	var ring: HudDial = HudDial.create(HudDial.Face.BLANK, Color.WHITE, "")
	_items.add_child(ring)
	var picture: HudIcon = HudIcon.create(icon, 56.0)
	picture.position = Vector2(HudDial.PLATE.x - 50.0, HudDial.SIDE - 60.0) * 0.5
	picture.size = Vector2(56.0, 56.0)
	ring.add_child(picture)
	var keys: HintBar = HintBar.new()
	keys.set_hints([action], [""])
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	keys.position = Vector2(-40.0, -34.0)
	keys.size = Vector2(HudDial.PLATE.x + 80.0, 40.0)
	keys.add_to_group(Toast.AVOID)
	ring.add_child(keys)
	return ring


func _build_center() -> void:
	_banner = HudBanner.new()
	_banner.left = _gauges
	_banner.right = _right
	_banner.add_to_group(Toast.AVOID)
	add_child(_banner)
	var low: VBoxContainer = _column(
		Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END, PHONE_TIPS
	)
	low.alignment = BoxContainer.ALIGNMENT_END
	_prompt = _panel(low)
	_prompt.name = "Prompt"
	_prompt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prompt.visible = false
	_prompt.add_to_group(Toast.AVOID)
	_prompt_hints = HintBar.new()
	_prompt.add_child(_prompt_hints)
	_tip_panel = _panel(low)
	_tip_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_tip_panel.visible = false
	_tip_panel.add_to_group(Toast.AVOID)
	_tip = _label(_tip_panel, &"TipLabel")
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var foot: Control = Control.new()
	foot.custom_minimum_size = Vector2(0.0, 64.0)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.add_child(foot)
