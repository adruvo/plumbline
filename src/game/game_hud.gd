class_name GameHud
extends MarginContainer
## Everything the player reads while digging: depth, money, the three gauges, items,
## next goal, tips and banners. Only shows what the sim and the profile say.

signal pause_pressed

const TIP_SECONDS: float = 7.0
## How long the first look at the gauges explains them.
const HELP_SECONDS: float = 9.0
const HELP_HINT: String = "HELP_GAUGES"
## Trips after which the keys at the bottom are gone.
const HINT_DIVES: int = 3
const AIR_COLOR: Color = Color("6fd3ff")
const CABLE_COLOR: Color = Color("9be8d6")
const BAG_COLOR: Color = Color("f0a25a")
const HEAT_COLOR: Color = Color("ff9a3d")

var sim: MineSim
var profile: Profile
var daily: bool = false
## True on a touch screen: the buttons show how many tools are left.
var counts_on_buttons: bool = false
## The contract being played, -1 for none.
var contract: int = -1

var _depth: Label
var _record: Label
var _shift: Label
var _money: Label
var _money_panel: PanelContainer
var _shown_money: float = -1.0
var _air_bar: GaugeBar
var _air_text: Label
var _cable_bar: GaugeBar
var _cable_text: Label
var _bag_bar: GaugeBar
var _bag_text: Label
var _heat_row: Control
var _heat_bar: GaugeBar
var _heat_text: Label
var _fray_row: Control
var _fray_bar: GaugeBar
var _fray_text: Label
var _cable_word: Label
var _fray_word: Label
var _gauge_help: PanelContainer
var _help_left: float = 0.0
var _goal_panel: PanelContainer
var _goal_name: Label
var _goal_bar: GaugeBar
var _goal_cost: Label
var _goal_limit: Label
var _items: HBoxContainer
var _piton_box: PanelContainer
var _piton_count: Label
var _bomb_box: PanelContainer
var _bomb_count: Label
var _hints: HintBar
var _banner: HudBanner
var _tip_panel: PanelContainer
var _tip: Label
var _tip_left: float = 0.0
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
		add_theme_constant_override("margin_" + side, 40)
	add_theme_constant_override("margin_top", 30)
	add_theme_constant_override("margin_bottom", 30)
	_build_left()
	_build_right()
	_build_bottom()
	_build_center()


## Call every frame.
func refresh(delta: float) -> void:
	if sim == null:
		return
	_show(_depth, &"depth", "%d m" % sim.depth())
	var best: int = maxi(profile.best_depth, sim.max_depth)
	_show(_record, &"record", tr("GAME_RECORD").format({"depth": best}) if best > 0 else "")
	var endless: bool = EndlessRules.runs(sim)
	_shift.visible = sim.shift > 0 or endless
	var mode: String = tr(ShiftTable.name_key(sim.shift))
	if endless:
		mode = tr("GAME_ROUND").format({"round": sim.round_number + 1})
	_show(_shift, &"shift", mode)
	_refresh_money(delta)
	_refresh_gauges()
	_refresh_goal()
	# Whoever has come up a few times knows the keys.
	_hints.visible = profile.descents == 0 and sim.dives < HINT_DIVES and not counts_on_buttons
	_items.visible = not counts_on_buttons
	_piton_box.visible = sim.gear.pitons > 0
	_show(_piton_count, &"pitons", str(sim.pitons_left))
	_bomb_box.visible = sim.gear.dynamite > 0
	_show(_bomb_count, &"bombs", str(sim.dynamite_left))
	if _tip_left > 0.0:
		_tip_left -= delta
		if _tip_left <= 0.0:
			# Hidden when gone, so a toast may stand where it was.
			Juice.fade_out(_tip_panel, 0.4).tween_callback(_hide_old_tip)
	_explain_gauges()
	if _help_left > 0.0:
		_help_left -= delta
		if _help_left <= 0.0:
			# Hidden at once: a panel that is fading still keeps the camera away.
			_gauge_help.visible = false


## A few metres into the very first dive the gauges are explained once, under them.
func _explain_gauges() -> void:
	if daily or contract >= 0 or sim.depth() < 3 or profile.hints_seen.has(HELP_HINT):
		return
	if show_gauge_help():
		profile.claim_hint(HELP_HINT)


## Says what each gauge counts, under the gauges. False when it is already up.
func show_gauge_help() -> bool:
	if _help_left > 0.0:
		return false
	_help_left = HELP_SECONDS
	_gauge_help.visible = true
	Juice.fade_in(_gauge_help, 0.25)
	return true


func gauge_help_shown() -> bool:
	return _gauge_help.visible


## A one line tip at the bottom. text is already translated.
func show_tip(text: String) -> void:
	_tip.text = text
	_tip_left = TIP_SECONDS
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


## Where the banner stands, so rising words can keep out of it.
func banner_area() -> Rect2:
	return _banner.covers()


func banner_text() -> String:
	return _banner.title()


## The key prompt above the miner's head at the surface. Empty action hides it.
func set_prompt(action: StringName, label: String) -> void:
	if action == _prompt_action:
		return
	_prompt_action = action
	_prompt_label = label
	_prompt.visible = action != &""
	if action != &"":
		_prompt_hints.set_hints([action], [label])


## What can be done where the miner stands, a translation key. Empty for nothing.
func prompt_label() -> String:
	return _prompt_label


## Panels that could cover the miner, in canvas units. The camera keeps him clear of them.
func blockers() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for panel: Control in _solid:
		if panel.is_visible_in_tree():
			rects.append(panel.get_global_rect())
	return rects


func punch_money() -> void:
	_money_panel.pivot_offset = _money_panel.size * 0.5
	Juice.punch(_money_panel, 0.2, 0.25)


func punch_bag() -> void:
	_bag_text.pivot_offset = _bag_text.size * 0.5
	Juice.punch(_bag_text, 0.25, 0.2)


func _show(label: Label, key: StringName, text: String) -> void:
	if _cache.get(key, "") == text and label.text == text:
		return
	_cache[key] = text
	label.text = text


func _refresh_money(delta: float) -> void:
	var target: float = float(sim.banked if daily or contract >= 0 else profile.money)
	if _shown_money < 0.0:
		_shown_money = target
	var speed: float = maxf(absf(target - _shown_money) * 5.0, 40.0)
	_shown_money = move_toward(_shown_money, target, speed * delta)
	_show(_money, &"money", str(roundi(_shown_money)))


func _refresh_gauges() -> void:
	var air: float = sim.air_fraction()
	_air_bar.value = air
	# The mark is the air the winch needs to bring him home from here.
	var home: float = MineAir.way_home(sim) * 60.0 / float(maxi(sim.gear.air_ticks, 1))
	_air_bar.mark = home
	_air_bar.alarm = (air < 0.3 or air < home * 1.15) and not sim.at_base()
	_air_bar.color = AIR_COLOR.lerp(Palette.negative(), clampf((0.35 - air) / 0.25, 0.0, 1.0))
	_show(_air_text, &"air", "%d s" % ceili(sim.air / float(Loadout.TICKS_PER_SECOND)))
	if sim.carries_heart:
		# Not how much is left but how much it still bears.
		_cable_bar.value = sim.tension
		_cable_bar.alarm = sim.tension > MineHeart.STRAIN_WARN
		_cable_bar.color = Palette.gold().lerp(Palette.negative(), sim.tension)
		_cable_word.text = "GAUGE_STRAIN"
		_show(_cable_text, &"cable", "%d%%" % roundi(sim.tension * 100.0))
	elif sim.cable_cut:
		_cable_word.text = "GAUGE_CABLE"
		_cable_bar.value = 0.0
		_cable_bar.alarm = false
		_show(_cable_text, &"cable", tr("GAME_CABLE_CUT"))
	else:
		var left: float = sim.cable_left() / MineCable.limit(sim)
		var strain: float = MineCable.strain(sim, sim.cable_used())
		_cable_bar.value = left
		_cable_bar.alarm = left < 0.2
		_cable_bar.color = CABLE_COLOR.lerp(
			Palette.negative(), clampf((0.3 - left) / 0.2, 0.0, 1.0)
		)
		if strain > 0.0:
			# A stretched spring line: the bar fills again, in the color of danger.
			_cable_bar.value = strain
			_cable_bar.color = Palette.negative()
			_cable_word.text = "GAUGE_STRETCH"
			_show(_cable_text, &"cable", "+%d m" % ceili(sim.cable_used() - MineCable.limit(sim)))
		else:
			_cable_word.text = "GAUGE_CABLE"
			_show(_cable_text, &"cable", "%d m" % floori(sim.cable_left()))
	var load_share: float = float(sim.cargo_count()) / float(maxi(sim.gear.bag_size, 1))
	_bag_bar.value = load_share
	_bag_bar.segments = mini(sim.gear.bag_size, 15)
	_bag_bar.color = BAG_COLOR if load_share < 1.0 else Palette.gold()
	_show(_bag_text, &"bag", "%d / %d" % [sim.cargo_count(), sim.gear.bag_size])

	_heat_row.visible = sim.deepest_layer >= 3 or sim.heat > 0.01
	_heat_bar.value = sim.heat
	_heat_bar.alarm = sim.heat > MineCable.WARM
	_heat_bar.color = HEAT_COLOR.lerp(Palette.negative(), clampf(sim.heat * 1.4 - 0.4, 0.0, 1.0))
	_show(_heat_text, &"heat", "%d%%" % roundi(sim.heat * 100.0))
	_fray_row.visible = sim.gear.fray > 0.0 or sim.gear.brittle > 0
	if sim.gear.brittle > 0:
		_fray_word.text = "GAUGE_BENDS"
		_refresh_bends()
		return
	_fray_word.text = "GAUGE_FRAY"
	_fray_bar.value = sim.fray
	_fray_bar.alarm = sim.fray > MineCable.FRAY_WARN
	_show(_fray_text, &"fray", "%d%%" % roundi(sim.fray * 100.0))


## A brittle cable: how many bends hang on it, and how near it is to cracking.
func _refresh_bends() -> void:
	var most: int = sim.gear.brittle
	var bends: int = 0 if sim.cable_cut else sim.rope.corner_count()
	var over: bool = bends > most
	_fray_bar.value = sim.strand.stress if over else float(bends) / float(most)
	_fray_bar.alarm = over or sim.strand.stress > MineStrand.CRACK_WARN
	_fray_bar.color = Palette.negative() if over else MineActors.cable_color(sim.cable)
	_show(_fray_text, &"fray", "%d / %d" % [bends, most])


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
	if contract >= 0:
		_refresh_contract()
		return
	if _refresh_order():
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


func _column(horizontal: int, vertical: int) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = horizontal
	column.size_flags_vertical = vertical
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	return column


func _build_left() -> void:
	var column: VBoxContainer = _column(Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_BEGIN)
	var depth_box: VBoxContainer = VBoxContainer.new()
	depth_box.add_theme_constant_override("separation", -14)
	var depth_panel: PanelContainer = _panel(column)
	depth_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	depth_panel.add_child(depth_box)
	_label(depth_box, &"SectionLabel", "GAME_DEPTH").uppercase = true
	_depth = _label(depth_box, &"ScoreLabel")
	_record = _label(depth_box, &"DimLabel")
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0.0, 30.0)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	depth_box.add_child(gap)
	_shift = _label(depth_box, &"DimLabel")
	gap.visible = false
	_shift.visible = false
	_shift.visibility_changed.connect(func() -> void: gap.visible = _shift.visible)
	_shift.add_theme_color_override("font_color", Palette.lamp())
	var gauges: VBoxContainer = VBoxContainer.new()
	gauges.add_theme_constant_override("separation", 2)
	var gauge_panel: PanelContainer = _panel(column)
	gauge_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	gauge_panel.add_child(gauges)
	_solid.append_array([depth_panel, gauge_panel])
	var air: Array = HudGauges.row(gauges, HudIcon.Kind.AIR, AIR_COLOR, 10, "GAUGE_AIR")
	_air_bar = air[0]
	_air_text = air[1]
	var cable: Array = HudGauges.row(gauges, HudIcon.Kind.CABLE, CABLE_COLOR, 10, "GAUGE_CABLE")
	_cable_bar = cable[0]
	_cable_text = cable[1]
	_cable_word = cable[2]
	var bag: Array = HudGauges.row(gauges, HudIcon.Kind.BAG, BAG_COLOR, 6, "GAUGE_BAG")
	_bag_bar = bag[0]
	_bag_text = bag[1]
	var heat: Array = HudGauges.row(gauges, HudIcon.Kind.HEAT, HEAT_COLOR, 10, "GAUGE_HEAT")
	_heat_bar = heat[0]
	_heat_text = heat[1]
	_heat_row = heat[3]
	var fray_color: Color = MineActors.cable_color(3)
	var fray: Array = HudGauges.row(gauges, HudIcon.Kind.FRAY, fray_color, 10, "GAUGE_FRAY")
	_fray_bar = fray[0]
	_fray_text = fray[1]
	_fray_word = fray[2]
	_fray_row = fray[3]
	_gauge_help = HudGauges.help_panel(column)
	_solid.append(_gauge_help)


func _build_right() -> void:
	var column: VBoxContainer = _column(Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN)
	var top: HBoxContainer = HBoxContainer.new()
	top.alignment = BoxContainer.ALIGNMENT_END
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	_money_panel = _panel(top)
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
	pause.custom_minimum_size = Vector2(0.0, 64.0)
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
	var piton: Array = _item_box(HudIcon.Kind.PITON, &"action_secondary")
	_piton_box = piton[0]
	_piton_count = piton[1]
	var bomb: Array = _item_box(HudIcon.Kind.DYNAMITE, &"use_dynamite")
	_bomb_box = bomb[0]
	_bomb_count = bomb[1]


func _item_box(icon: HudIcon.Kind, action: StringName) -> Array:
	var panel: PanelContainer = _panel(_items)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	var keys: HintBar = HintBar.new()
	keys.set_hints([action], [""])
	row.add_child(keys)
	row.add_child(HudIcon.create(icon, 42.0))
	var count: Label = _label(row, &"NumberLabel")
	return [panel, count]


func _build_center() -> void:
	var top: VBoxContainer = _column(Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN)
	var spacer: Control = Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 120.0)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	_banner = HudBanner.new()
	_banner.add_to_group(Toast.AVOID)
	top.add_child(_banner)
	var low: VBoxContainer = _column(Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END)
	low.alignment = BoxContainer.ALIGNMENT_END
	_prompt = _panel(low)
	_prompt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prompt.visible = false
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
