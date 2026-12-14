class_name GameHud
extends MarginContainer
## Everything the player reads while digging: depth, money, the three gauges, items,
## next goal, tips and banners. Only shows what the sim and the profile say.

signal pause_pressed

const TIP_SECONDS: float = 7.0
const BANNER_SECONDS: float = 2.8
const AIR_COLOR: Color = Color("6fd3ff")
const CABLE_COLOR: Color = Color("9be8d6")
const BAG_COLOR: Color = Color("f0a25a")
const HEAT_COLOR: Color = Color("ff9a3d")

var sim: MineSim
var profile: Profile
var daily: bool = false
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
var _banner: VBoxContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_tween: Tween
var _tip_panel: PanelContainer
var _tip: Label
var _tip_left: float = 0.0
var _prompt: PanelContainer
var _prompt_hints: HintBar
var _prompt_action: StringName = &""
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
	_piton_box.visible = sim.gear.pitons > 0
	_show(_piton_count, &"pitons", str(sim.pitons_left))
	_bomb_box.visible = sim.gear.dynamite > 0
	_show(_bomb_count, &"bombs", str(sim.dynamite_left))
	if _tip_left > 0.0:
		_tip_left -= delta
		if _tip_left <= 0.0:
			Juice.fade_out(_tip_panel, 0.4)


## A one line tip at the bottom. text is already translated.
func show_tip(text: String) -> void:
	_tip.text = text
	_tip_left = TIP_SECONDS
	_tip_panel.visible = true
	Juice.fade_in(_tip_panel, 0.25)


func tip_text() -> String:
	return _tip.text if _tip_left > 0.0 else ""


## Big words across the top: a new layer, a cut cable.
func show_banner(title: String, sub: String, color: Color = Palette.TEXT) -> void:
	_banner_title.text = title
	_banner_title.add_theme_color_override("font_color", color)
	_banner_sub.text = sub
	_banner.visible = true
	_banner.modulate.a = 0.0
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_interval(BANNER_SECONDS)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.6)
	_banner_tween.tween_callback(_banner.hide)


func banner_text() -> String:
	return _banner_title.text if _banner.visible else ""


## The key prompt above the miner's head at the surface. Empty action hides it.
func set_prompt(action: StringName, label: String) -> void:
	if action == _prompt_action:
		return
	_prompt_action = action
	_prompt.visible = action != &""
	if action != &"":
		_prompt_hints.set_hints([action], [label])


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
		_show(_cable_text, &"cable", "%d%%" % roundi(sim.tension * 100.0))
	elif sim.cable_cut:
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
			_show(_cable_text, &"cable", "+%d m" % ceili(sim.cable_used() - MineCable.limit(sim)))
		else:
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
	_fray_row.visible = sim.gear.fray > 0.0
	_fray_bar.value = sim.fray
	_fray_bar.alarm = sim.fray > MineCable.FRAY_WARN
	_show(_fray_text, &"fray", "%d%%" % roundi(sim.fray * 100.0))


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
	var close: bool = seconds >= 0 and seconds < 30
	close = close or (cap.y > 0 and cap.x * 4 >= cap.y * 3)
	_goal_limit.add_theme_color_override(
		"font_color", Palette.negative() if close else Palette.lamp()
	)


func _refresh_goal() -> void:
	if contract >= 0:
		_refresh_contract()
		return
	_goal_panel.visible = not daily
	if daily:
		return
	var full_game: bool = Platform.entitlements.is_full_game()
	var goal: GoalRules = GoalRules.next(profile, sim.cargo_value(), sim.depth(), full_game)
	var title: String = "GAME_NEXT_GOAL"
	var what: String = tr(UpgradeTable.name_key(goal.upgrade))
	var progress: String = "%d / %d" % [mini(goal.have, goal.need), goal.need]
	match goal.kind:
		GoalRules.Kind.BUY:
			title = "GAME_GOAL_BUY"
			progress = str(goal.need)
			if goal.more > 0:
				progress = tr("GAME_GOAL_MORE").format({"price": goal.need, "count": goal.more})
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
	var air: Array = _gauge_row(gauges, HudIcon.Kind.AIR, AIR_COLOR, 10)
	_air_bar = air[0]
	_air_text = air[1]
	var cable: Array = _gauge_row(gauges, HudIcon.Kind.CABLE, CABLE_COLOR, 10)
	_cable_bar = cable[0]
	_cable_text = cable[1]
	var bag: Array = _gauge_row(gauges, HudIcon.Kind.BAG, BAG_COLOR, 6)
	_bag_bar = bag[0]
	_bag_text = bag[1]
	var heat: Array = _gauge_row(gauges, HudIcon.Kind.HEAT, HEAT_COLOR, 10)
	_heat_bar = heat[0]
	_heat_text = heat[1]
	_heat_row = _heat_bar.get_parent_control()
	var fray: Array = _gauge_row(gauges, HudIcon.Kind.FRAY, MineActors.cable_color(3), 10)
	_fray_bar = fray[0]
	_fray_text = fray[1]
	_fray_row = _fray_bar.get_parent_control()


## An icon, a bar and a number. No words: the panel has to stay narrow, see blockers().
func _gauge_row(parent: Control, icon: HudIcon.Kind, color: Color, segments: int) -> Array:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	row.add_child(HudIcon.create(icon, 35.0))
	var bar: GaugeBar = GaugeBar.create(color, segments, 130.0)
	row.add_child(bar)
	var text: Label = _label(row, &"NumberLabel")
	text.add_theme_font_size_override("font_size", 32)
	text.custom_minimum_size = Vector2(92.0, 0.0)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return [bar, text]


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
		[&"move_down", &"action_primary", &"pause"], ["HINT_DOWN", "HINT_REEL", "HINT_PAUSE"]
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
	_banner = VBoxContainer.new()
	_banner.add_theme_constant_override("separation", -10)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	top.add_child(_banner)
	_banner_sub = _label(_banner, &"AccentLabel")
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.uppercase = true
	_banner_title = _label(_banner, &"BannerLabel")
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.uppercase = true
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
	_tip = _label(_tip_panel, &"TipLabel")
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var foot: Control = Control.new()
	foot.custom_minimum_size = Vector2(0.0, 64.0)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.add_child(foot)
