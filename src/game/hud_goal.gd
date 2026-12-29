class_name HudGoal
extends PanelContainer
## The panel under the purse: the contract, the place he is in with its rule, the job from the
## board, the way to the next place, the order of the mine, or what to save for next. Only shows
## what the sim and the profile say.

## How wide the name may get on one line.
const WIDEST: float = 400.0
const WIDEST_PHONE: float = 280.0
## The rule of a place is read while he plays: larger letters, on a phone larger still.
const RULE: Vector2i = Vector2i(30, 38)
const RULE_WIDEST: Vector2 = Vector2(420.0, 400.0)

var sim: MineSim
var profile: Profile
var daily: bool = false
## The contract being played, -1 for none.
var contract: int = -1

var _name: Label
var _bar: GaugeBar
var _cost: Label
var _coin: HudIcon
var _limit: Label
## What a place asks for, for as long as he has not solved it.
var _rule: Label
var _is_dark: bool = false


func _init() -> void:
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_END


func _ready() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	_name = _label(box)
	var row: HBoxContainer = HBoxContainer.new()
	box.add_child(row)
	_bar = GaugeBar.create(Palette.gold(), 10, 200.0)
	_bar.custom_minimum_size.y = 16.0
	row.add_child(_bar)
	_coin = HudIcon.create(HudIcon.Kind.COIN, 30.0)
	row.add_child(_coin)
	_coin.visible = false
	_cost = _label(row)
	_cost.add_theme_color_override("font_color", Palette.gold())
	_limit = _label(box)
	_limit.visible = false
	_rule = _label(box)
	_rule.add_theme_color_override("font_color", Palette.TEXT)
	_rule.add_theme_font_size_override("font_size", RULE.y if Mobile.is_phone() else RULE.x)
	_rule.add_theme_constant_override("line_spacing", -4)
	_rule.visible = false


func _label(parent: Control) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = &"DimLabel"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	parent.add_child(label)
	return label


## The air is gone: nothing more to be bought down here.
func go_dark() -> void:
	_is_dark = true
	visible = false


func _show(label: Label, text: String) -> void:
	if label == _cost:
		var line: Control = _cost.get_parent()
		line.visible = not text.is_empty()
		_cost.text = text
		return
	if label.text == text:
		return
	label.text = text
	# A long name goes on in a second line rather than under the instruments at the left.
	var most: float = WIDEST_PHONE if Mobile.is_phone() else WIDEST
	if _rule.visible:
		most = RULE_WIDEST.y if Mobile.is_phone() else RULE_WIDEST.x
	var font: Font = label.get_theme_font(&"font")
	var size: int = label.get_theme_font_size(&"font_size")
	var folds: bool = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x > most
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if folds else TextServer.AUTOWRAP_OFF
	label.custom_minimum_size.x = most if folds else 0.0


## Call every frame.
func refresh(mine: MineSim, whose: Profile, everybodys: bool) -> void:
	sim = mine
	profile = whose
	daily = everybodys
	if _is_dark:
		return
	_rule.visible = false
	if contract >= 0:
		_refresh_contract()
		return
	if (
		_refresh_heart()
		or _refresh_place()
		or _refresh_job()
		or _refresh_haul()
		or _refresh_patents()
		or _refresh_way()
		or _refresh_order()
	):
		return
	# The first ore brings the first goal.
	visible = not daily and (profile.total_sold > 0 or sim.cargo_count() > 0)
	if not visible:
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
			progress = Phrase.metres(goal.have)
		GoalRules.Kind.DEPTH:
			what = tr("GAME_GOAL_DEPTH").format({"depth": goal.need})
			progress = Phrase.metres(goal.have)
	_show(_name, tr(title).format({"name": what}))
	_show(_cost, progress)
	_bar.visible = goal.kind != GoalRules.Kind.BUY
	_coin.visible = not _bar.visible
	_bar.value = goal.share()
	_bar.color = Palette.gold() if goal.share() >= 1.0 else Palette.TEXT_DIM


## The goal panel of a contract: what is asked for, how far it is, and what may go wrong.
func _refresh_contract() -> void:
	visible = true
	var done: Vector2i = ContractRules.progress(contract, sim)
	_show(_name, tr(ContractTable.name_key(contract)))
	_show(_cost, "%d / %d" % [done.x, done.y])
	_bar.value = float(done.x) / float(maxi(done.y, 1))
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
	_show(_limit, "   ".join(limits))
	_limit.visible = not limits.is_empty()
	_warn_limit((seconds >= 0 and seconds < 30) or (cap.y > 0 and cap.x * 4 >= cap.y * 3))


## With a heart on the cable nothing else counts: what it is, and how far it still is.
func _refresh_heart() -> bool:
	if not sim.carries_heart:
		return false
	_show_load(HeartTable.name_key(MineHeart.kind(sim)), Palette.negative())
	return true


## The place he is in: what it wants, how far that is, and its rule until it is solved.
func _refresh_place() -> bool:
	var done: Vector2i = sim.journey.shows(sim)
	var rule: String = PlaceRule.text_key(sim)
	if done.y == 0 and rule.is_empty():
		return false
	visible = true
	var title: String = PlaceRule.name_key(sim)
	_rule.visible = not rule.is_empty()
	_show(_name, tr(sim.journey.task_key(sim) if title.is_empty() else title))
	_show(_cost, "%d / %d" % [done.x, done.y] if done.y > 0 else "")
	_coin.visible = false
	_limit.visible = false
	_bar.visible = done.y > 0
	_bar.value = float(done.x) / float(maxi(done.y, 1))
	_bar.color = Palette.lamp()
	if _rule.visible:
		_show(_rule, tr(rule))
	return true


## Two machines hang in this hall and he has none of them.
func _refresh_patents() -> bool:
	var hall: int = PatentRules.hall_at(sim.cell)
	if hall < 0 or not PatentRules.can_take(sim, hall) or PatentRules.taken(sim, hall) >= 0:
		return false
	visible = true
	_show(_name, tr("GAME_GOAL_PATENT"))
	_show(_cost, "")
	_coin.visible = false
	_limit.visible = false
	_bar.visible = false
	return true


## In a mine with a heart of its own the next place counts, then the heart: never what to buy. The
## order of the mine stands under it.
func _refresh_way() -> bool:
	if sim.journey.places.is_empty():
		return false
	var number: int = PlaceRule.next(sim)
	var title: String = tr("GAME_NEXT_GOAL").format({"name": tr("GAME_GOAL_HEART")})
	if number >= 0:
		var place: String = tr(RoomTable.name_key(sim.journey.rooms()[number]))
		title = tr("JOURNEY_NEXT").format({"name": place})
	var left: int = PlaceRule.rows_to_next(sim)
	visible = true
	_show(_name, title)
	_show(_cost, Phrase.metres(left))
	_coin.visible = false
	_bar.visible = true
	_bar.value = float(sim.cell.y) / float(maxi(sim.cell.y + left, 1))
	_bar.color = Palette.lamp()
	_limit.visible = OrderRules.status(sim) == OrderRules.Status.OPEN
	if _limit.visible:
		var done: Vector2i = OrderRules.progress(sim)
		var order: String = tr("ORDER_TITLE").format({"name": tr(OrderTable.name_key(sim.order))})
		_show(_limit, Phrase.next(order, "%d / %d" % [done.x, done.y]))
		_warn_limit(false)
	return true


## The same for a chest or whoever hangs under him.
func _refresh_haul() -> bool:
	if sim.haul.item <= 0:
		return false
	_show_load(RoomTable.item_key(sim.haul.item), Palette.lamp())
	return true


func _show_load(key: String, color: Color) -> void:
	visible = true
	var left: float = sim.rope.length()
	_show(_name, tr(key))
	_show(_cost, tr("GAME_TO_WINCH").format({"metres": ceili(left)}))
	_coin.visible = false
	_limit.visible = false
	_bar.visible = true
	_bar.value = 1.0 - clampf(left / maxf(MineCable.limit(sim), 1.0), 0.0, 1.0)
	_bar.color = color


## The job he has with him: how far it is, and the one number that can spoil it.
func _refresh_job() -> bool:
	var slip: JobSlip = sim.board.job()
	if slip == null:
		return false
	visible = true
	_show(_name, tr(JobTable.name_key(slip.kind)))
	_show(_cost, JobWords.progress(sim, slip))
	_coin.visible = false
	_bar.visible = true
	_bar.value = JobWords.share(sim, slip)
	_bar.color = Palette.negative() if slip.lost else Palette.gold()
	var spoils: String = JobWords.spoils(sim, slip)
	_limit.visible = not spoils.is_empty()
	_show(_limit, spoils)
	_warn_limit(JobWords.is_close(sim, slip))
	return true


## The order of this mine, for as long as it can be filled. False when there is none.
func _refresh_order() -> bool:
	var cap: Vector2i = Vector2i(-1, 0)
	var open: bool = OrderRules.status(sim) == OrderRules.Status.OPEN
	if open:
		cap = OrderRules.cap(sim)
	_limit.visible = cap.x >= 0
	if not open:
		return false
	visible = true
	var done: Vector2i = OrderRules.progress(sim)
	var title: String = tr(OrderTable.name_key(sim.order))
	_show(_name, tr("ORDER_TITLE").format({"name": title}))
	_show(_cost, "%d / %d" % [done.x, done.y])
	_bar.visible = true
	_coin.visible = false
	_bar.value = float(done.x) / float(maxi(done.y, 1))
	_bar.color = Palette.lamp()
	if cap.x >= 0:
		var pattern: String = tr("ORDER_LIMIT_%s" % OrderTable.id_of(sim.order).to_upper())
		_show(_limit, pattern.format({"now": cap.x, "most": cap.y}))
		_warn_limit(cap.x * 4 >= cap.y * 3 and cap.y > 0)
	return true


func _warn_limit(close: bool) -> void:
	_limit.add_theme_color_override("font_color", Palette.negative() if close else Palette.lamp())
