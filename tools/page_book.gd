class_name PageBook
extends RefCounted
## Every page of the game with the longest things it can hold: all relics, changes and patents, all
## orders, jobs and contracts, every end, every tip. page_look_test and tools/page_tour.gd turn its
## leaves and let PageLook look at each.

const SETTINGS: PackedScene = preload("res://src/ui/settings/settings_screen.tscn")
const MENU: PackedScene = preload("res://src/ui/main_menu/main_menu.tscn")
## Frames until a page is laid out, and until one is that is built a piece a frame.
const QUICK: int = 3
const SLOW: int = 40


## A page and what can be turned to on it.
class Leaf:
	extends RefCounted
	var name: String = ""
	var make: Callable
	## Each is called with the page and looked at in turn.
	var steps: Array[Callable] = []
	var frames: int = QUICK

	func _init(called: String, maker: Callable, wait: int = QUICK) -> void:
		name = called
		make = maker
		frames = wait


## Money of somebody who has played for two hours.
const PURSE: int = 26840

## The mines with places, by kind: to dig one takes longer than to look at ten pages.
static var _mines: Dictionary[int, MineSim] = {}

var _leaves: Array[Leaf] = []


static func leaves() -> Array[Leaf]:
	var book: PageBook = PageBook.new()
	book._add_finds()
	book._add_choices()
	book._add_shops()
	book._add_ends()
	book._add_menu()
	book._add_hud()
	return book._leaves


## Lays every leaf open in this room and looks at it. told is called with the name of the leaf, the
## step and what is wrong with it; it may wait, for a picture.
static func turn(room: SubViewport, told: Callable, only: String = "") -> void:
	for leaf: Leaf in leaves():
		if not only.is_empty() and not leaf.name.contains(only):
			continue
		var page: Control = leaf.make.call()
		room.add_child(page)
		for frame: int in leaf.frames:
			await room.get_tree().process_frame
		if leaf.frames >= SLOW:
			# What lies under an open page takes a moment to go.
			await room.get_tree().create_timer(0.3).timeout
		await told.call(leaf.name, 0, PageLook.look(page, Vector2(room.size)))
		for step: int in leaf.steps.size():
			leaf.steps[step].call(page)
			for frame: int in 2:
				await room.get_tree().process_frame
			await told.call(leaf.name, step + 1, PageLook.look(page, Vector2(room.size)))
		page.queue_free()
		await room.get_tree().process_frame


func _add(name: String, make: Callable, frames: int = QUICK) -> Leaf:
	var leaf: Leaf = Leaf.new(name, make, frames)
	_leaves.append(leaf)
	return leaf


## Somebody who owns and has seen everything.
static func old_hand() -> Profile:
	var profile: Profile = Profile.new()
	profile.money = PURSE
	profile.best_depth = 231
	profile.descents = 124
	profile.wins = 24
	profile.total_sold = 91240
	profile.hearts = HeartTable.COUNT
	profile.deepest_layer = 7
	profile.shifts_open = ShiftTable.COUNT - 1
	for cable: int in CableTable.COUNT:
		if not profile.cables_owned.has(cable):
			profile.cables_owned.append(cable)
		profile.cable_shift[cable] = ShiftTable.COUNT - 1
	for id: StringName in UpgradeTable.IDS:
		profile.levels[id] = UpgradeTable.max_level(id) - 1
	for nature: int in NatureTable.COUNT:
		profile.natures_won.append(nature)
	return profile


## Somebody with one heart and an empty purse: everything is locked or too dear.
static func beginner() -> Profile:
	var profile: Profile = Profile.new()
	profile.hearts = 1
	profile.descents = 6
	profile.money = 12
	profile.deepest_layer = 3
	profile.shifts_open = 1
	return profile


func _add_finds() -> void:
	var all: Array[PackedInt32Array] = []
	for relic: int in RelicTable.COUNT:
		all.append(PackedInt32Array([relic, (relic + 1) % RelicTable.COUNT]))
	for hall: int in PatentTable.COUNT / 2:
		var first: int = PatentTable.FIRST + hall * 2
		all.append(PackedInt32Array([first, first + 1]))
		for side: int in 3:
			_add("patent %d,%d" % [hall, side], _patent.bind(hall, side))
	for twist: int in TwistTable.COUNT:
		var three: PackedInt32Array = PackedInt32Array()
		for next: int in 3:
			three.append(TwistTable.FIRST + (twist + next) % TwistTable.COUNT)
		all.append(three.slice(0, 2))
		all.append(three)
	for relics: PackedInt32Array in all:
		_add("find %s" % ",".join(Array(relics).map(str)), _find.bind(relics))
	for twist: int in TwistTable.COUNT:
		var one: int = TwistTable.FIRST + twist
		var two: int = TwistTable.FIRST + (twist + 1) % TwistTable.COUNT
		_add("mine %d,%d" % [one, two], _find.bind(PackedInt32Array([one, two]), true))
	for relic: int in RelicTable.COUNT:
		_add("single %d" % relic, _find.bind(PackedInt32Array([relic])))


## The two machines of a hall: side 0 and 1 walked up to with nothing, 2 with the first one taken.
static func _patent(hall: int, side: int) -> Control:
	var sim: MineSim = MineSim.new(7)
	sim.goal_layer = DemoRules.LAST_LAYER
	sim.tales.open = true
	sim.begin_at_station(hall + 1)
	if side == 2:
		PatentRules.take(sim, PatentTable.of(hall, 0))
	sim.offer_pick = side % 2
	var popup: RelicPopup = RelicPopup.new()
	popup.relics = PackedInt32Array([PatentTable.of(hall, 0), PatentTable.of(hall, 1)])
	popup.ask_for_patent(sim)
	return popup


static func _find(relics: PackedInt32Array, in_mine: bool = false) -> Control:
	var popup: RelicPopup = RelicPopup.new()
	popup.relics = relics
	popup.in_mine = in_mine
	if relics.size() == 2 and RelicTable.is_found(relics[0]):
		popup.both_price = 1250
		popup.purse = PURSE
	return popup


func _add_choices() -> void:
	for profile: Profile in [old_hand(), beginner()]:
		var who: String = "old hand" if profile.hearts > 1 else "beginner"
		var cables: Leaf = _add("cables %s" % who, _cables.bind(profile), 12)
		for step: int in profile.shifts_open + 1:
			cables.steps.append(func(page: CableScreen) -> void: page.next_shift())
		for step: int in ShiftTable.START_PRICE.size():
			cables.steps.append(func(page: CableScreen) -> void: page.next_start())
		if Mobile.is_phone():
			for cable: int in CableTable.COUNT:
				cables.steps.append(func(page: CableScreen) -> void: page._select(cable))
		for first: int in OrderTable.COUNT:
			var charts: Leaf = _add("charts %s %d" % [who, first], _charts.bind(profile, first), 12)
			if Mobile.is_phone():
				for at: int in Chart.OFFERED:
					charts.steps.append(func(page: ChartScreen) -> void: page._select(at))
	for nature: int in range(1, NatureTable.COUNT):
		_add("outfit %d" % nature, _outfit.bind(nature))


static func _cables(profile: Profile) -> Control:
	var screen: CableScreen = CableScreen.new()
	screen.profile = profile
	return screen


## Three mines after one another, with the longest names of relics as their pay.
static func _charts(profile: Profile, first: int) -> Control:
	var screen: ChartScreen = ChartScreen.new()
	screen.profile = profile
	for at: int in Chart.OFFERED:
		var nature: int = 1 + (first + at) % (NatureTable.COUNT - 1)
		var chart: Chart = Chart.of(77 + at, nature, (first + at) % OrderTable.COUNT)
		chart.relic = RelicTable.FIRST_CLOSED + (first * Chart.OFFERED + at) % 10
		screen.charts.append(chart)
	return screen


static func _outfit(nature: int) -> Control:
	var screen: OutfitScreen = OutfitScreen.new()
	screen.profile = old_hand()
	screen.sim = MineSim.new(7, {}, MineWorld.generate_career(7, nature))
	return screen


func _add_shops() -> void:
	for profile: Profile in [old_hand(), beginner()]:
		var who: String = "old hand" if profile.hearts > 1 else "beginner"
		var shop: Leaf = _add("shop %s" % who, _shop.bind(profile), 6)
		for id: StringName in UpgradeTable.IDS:
			shop.steps.append(func(page: ShopScreen) -> void: page.card(id).grab_focus())
		var home: Leaf = _add("home %s" % who, _with(HomeScreen.new, profile))
		for id: StringName in HomeTable.IDS:
			home.steps.append(func(page: HomeScreen) -> void: page._tell(id))
		var winch: Leaf = _add("great winch %s" % who, _with(GreatWinchScreen.new, profile))
		for heart: int in HeartTable.COUNT:
			winch.steps.append(func(page: GreatWinchScreen) -> void: page._tell(heart))
		_add("contracts %s" % who, _with(ContractsScreen.new, profile), SLOW)
		var ledger: Leaf = _add("ledger %s" % who, _with(LedgerScreen.new, profile), SLOW + SLOW)
		for curio: int in CurioTable.COUNT:
			ledger.steps.append(
				func(page: LedgerScreen) -> void:
					page.profile.curios.append(curio)
					page._say_the_last()
			)


static func _with(kind: Callable, profile: Profile) -> Callable:
	return func() -> Control:
		var screen: Control = kind.call()
		screen.set(&"profile", profile)
		return screen


static func _shop(profile: Profile) -> Control:
	var shop: ShopScreen = ShopScreen.new()
	shop.profile = profile
	shop.metres_lost = 12
	shop.mend_price = 1250
	shop.relic_price = 1250
	shop.next_cable = CableTable.COUNT - 1
	shop.harness_price = 1250
	return shop


func _add_ends() -> void:
	for mode: RunEndScreen.Mode in RunEndScreen.Mode.values():
		_add("end %s" % RunEndScreen.Mode.find_key(mode), _end.bind(mode, 0))
	for kind: NextGoal.Kind in NextGoal.Kind.values():
		_add("end next %d" % kind, _end.bind(RunEndScreen.Mode.WIN, kind))
	for title: String in [
		"QUIT", "PAUSE_GIVE_UP", "PAUSE_TO_MENU", "SHOP_NEW_MINE", "SETTINGS_RESET"
	]:
		_add("ask %s" % title, _ask.bind(title))


static func _end(mode: RunEndScreen.Mode, kind: NextGoal.Kind) -> Control:
	var screen: RunEndScreen = RunEndScreen.new()
	screen.mode = mode
	screen.depth = 231
	screen.banked = PURSE
	screen.score = 148250
	screen.bonus = 2500
	screen.stake = 2500
	screen.is_record = true
	screen.opened_shift = 1 + kind % (ShiftTable.COUNT - 1)
	screen.seal = Vector2i(kind % CableTable.COUNT, 1 + kind % (ShiftTable.COUNT - 1))
	screen.round_number = 24
	screen.subject = ContractTable.name_key(kind)
	screen.can_unlock = true
	var goal: NextGoal = NextGoal.new()
	goal.kind = kind
	goal.upgrade = UpgradeTable.IDS[int(kind) % UpgradeTable.IDS.size()]
	goal.cable = int(kind) % CableTable.COUNT
	goal.shift = 1 + int(kind) % (ShiftTable.COUNT - 1)
	goal.contract = int(kind)
	goal.nature = int(kind) % HeartTable.COUNT
	goal.have = 12400
	goal.need = 26000
	screen.next_goal = goal
	return screen


static func _ask(title: String) -> Control:
	var confirm: String = "%s_CONFIRM" % title
	if PageWords.keys(confirm).is_empty():
		confirm = title
	return ConfirmDialog.create("%s_TITLE" % title, "%s_TEXT" % title, confirm)


func _add_menu() -> void:
	_add("menu", func() -> Control: return MENU.instantiate(), SLOW)
	_add("credits", CreditsScreen.new)
	_add("licences", LicencesScreen.new, 6)
	_add("languages", _languages)
	_add("settings", func() -> Control: return SETTINGS.instantiate(), 8)
	_add(
		"first settings",
		func() -> Control:
			var screen: SettingsScreen = SETTINGS.instantiate()
			screen.first_launch = true
			return screen,
		8
	)
	for order: int in OrderTable.COUNT:
		_add("pause %d" % order, _pause.bind(order))
	for nature: int in range(1, NatureTable.COUNT):
		for at: int in places(nature).size():
			_add("place pause %d,%d" % [nature, at], _place_pause.bind(nature, at))


## The choice of the settings at each of the fourteen names, those that are still to come too.
static func _languages() -> Control:
	var page: GridContainer = GridContainer.new()
	page.columns = 2
	var tongues: PackedStringArray = PackedStringArray(Languages.NAMES.keys())
	for at: int in tongues.size():
		var choice: OptionCycle = OptionCycle.new()
		choice.set_options(PackedStringArray(Languages.NAMES.values()), at)
		choice.speak(tongues)
		page.add_child(choice)
	return page


## A pause late in a mine: many relics, and what is asked of him.
static func _pause(order: int) -> PauseMenu:
	var menu: PauseMenu = PauseMenu.new()
	menu.can_give_up = true
	menu.cable = order % CableTable.COUNT
	menu.shift = order % ShiftTable.COUNT
	var title: String = menu.tr("ORDER_TITLE").format({"name": menu.tr(OrderTable.name_key(order))})
	menu.task = "%s. %s" % [title, menu.tr(OrderTable.text_key(order))]
	for at: int in 8:
		menu.relics.append((order * 3 + at) % RelicTable.COUNT)
	return menu


## Everything that is asked in the places of this kind of mine, as (place, second half), and the
## heart on the cable at the end as (-1, 0).
static func places(nature: int) -> Array[Vector2i]:
	var sim: MineSim = _mine_of(nature)
	var all: Array[Vector2i] = []
	for number: int in sim.journey.count():
		all.append(Vector2i(number, 0))
		var kind: int = sim.journey.after(number)
		while kind > 0 and all.size() < 40:
			all.append(Vector2i(number, kind))
			var second: JourneySecond = JourneySecond.of(kind)
			second.number = number
			kind = second.next()
	all.append(Vector2i(-1, 0))
	return all


static func _mine_of(nature: int) -> MineSim:
	if _mines.has(nature):
		return _mines[nature]
	var whose: Profile = old_hand()
	whose.hearts = maxi(whose.hearts, 1)
	var sim: MineSim = MineSim.new(7, whose.levels, MineWorld.generate_career(7, nature))
	GreatWinch.open(whose, sim)
	sim.offer.clear()
	_mines[nature] = sim
	return sim


## A mine of this kind, the same every time, with the miner where he is asked for that.
static func in_place(nature: int, at: int) -> MineSim:
	var sim: MineSim = _mine_of(nature)
	var asked: Vector2i = places(nature)[at]
	sim.journey.done.fill(0)
	sim.journey.second = null
	sim.carries_heart = asked.x < 0
	if sim.carries_heart:
		return sim
	sim.cell = sim.journey.places[asked.x] + sim.journey.area(asked.x).size / 2
	if asked.y > 0:
		sim.journey.second = JourneySecond.of(asked.y)
		sim.journey.second.number = asked.x
		sim.journey.second.begin(sim, sim.journey)
	return sim


static func _place_pause(nature: int, at: int) -> Control:
	var menu: PauseMenu = _pause(at % OrderTable.COUNT)
	var rule: PackedStringArray = PlaceRule.for_pause(in_place(nature, at))
	menu.place = rule[0]
	menu.rule = rule[1]
	return menu


## Words with something in the places the game fills.
static func _filled(words: String) -> String:
	var gap: RegEx = RegEx.create_from_string("\\{[a-z_]+\\}")
	return gap.sub(words, "Space", true)


func _add_hud() -> void:
	var hud: Leaf = _add("hud tips", _hud)
	for key: String in PageWords.keys("TIP_"):
		hud.steps.append(_tip.bind(key))
	var rules: Leaf = _add("hud rules", _hud)
	for key: String in PageWords.keys("HEART_"):
		if key.ends_with("_RULE"):
			rules.steps.append(_tip.bind(key))
	var keeper: Leaf = _add("keeper", _keeper)
	for key: String in PageWords.keys("KEEPER_"):
		keeper.steps.append(_speak.bind(key))
	var asks: Leaf = _add("hud places", _hud)
	for nature: int in range(1, NatureTable.COUNT):
		for at: int in places(nature).size():
			asks.steps.append(_stand.bind(nature, at))
		asks.steps.append(_on_the_way.bind(nature))
	var hall: Leaf = _add("hud patents", _hud)
	hall.steps.append(
		func(page: GameHud) -> void:
			page.sim.tales.open = true
			page.sim.goal_layer = DemoRules.LAST_LAYER
			page.sim.begin_at_station(1)
			page.refresh(0.1)
	)
	var plates: Leaf = _add("hud plates", _hud)
	for key: String in PageWords.keys("ROOM_") + PageWords.keys("JOURNEY_SECOND_"):
		if not key.ends_with("_TEXT") and not key.ends_with("_FAILS"):
			plates.steps.append(
				func(page: GameHud) -> void:
					page.show_banner(_filled(page.tr(key)), _filled(page.tr("%s_TEXT" % key)))
			)
	var board: Leaf = _add("hud board", _hud)
	for kind: int in JobTable.COUNT:
		board.steps.append(_pin_up.bind(kind))
	var orders: Leaf = _add("hud orders", _hud)
	for order: int in OrderTable.COUNT:
		orders.steps.append(
			func(page: GameHud) -> void:
				page.sim.order = order
				page.refresh(0.1)
		)
	var contracts: Leaf = _add("hud contracts", _hud)
	for contract: int in ContractTable.count():
		contracts.steps.append(
			func(page: GameHud) -> void:
				page.contract = contract
				page.refresh(0.1)
		)
	for key: String in PageWords.keys("TOAST_"):
		if not key in ["TOAST_FEAT", "TOAST_ACHIEVEMENT"]:
			_add("toast %s" % key, _toast.bind(key))


## The instruments of a mine late in the game, every tool in reach.
static func _hud() -> Control:
	var hud: GameHud = GameHud.new()
	hud.profile = old_hand()
	hud.sim = MineSim.new(5, hud.profile.levels)
	hud.sim.gear.pitons = 3
	hud.sim.gear.dynamite = 3
	hud.sim.gear.runner = 1
	hud.sim.gear.fork = 45.0
	hud.counts_on_buttons = Mobile.is_phone()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.ready.connect(hud.refresh.bind(0.1))
	return hud


## In a place with its plate up, what it asks for in the panel, and a tip at the foot.
static func _stand(hud: GameHud, nature: int, at: int) -> void:
	hud.sim = in_place(nature, at)
	var name_of_it: String = PlaceRule.name_key(hud.sim)
	hud.fold_banner()
	if not name_of_it.is_empty():
		hud.show_banner(hud.tr(name_of_it), hud.tr(PlaceRule.text_key(hud.sim)))
	hud.refresh(0.1)


static func _on_the_way(hud: GameHud, nature: int) -> void:
	hud.sim = in_place(nature, 0)
	hud.sim.cell.y = hud.sim.journey.places[0].y - 9
	hud.sim.order = nature
	hud.fold_banner()
	hud.refresh(0.1)


static func _tip(hud: GameHud, key: String) -> void:
	hud.show_tip(_filled(hud.tr(key)))
	hud.refresh(0.0)


## The bubble of the old keeper in a corner of an empty screen.
static func _keeper() -> Control:
	var page: Control = Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(KeeperSays.new())
	return page


static func _speak(page: Control, key: String) -> void:
	var bubble: KeeperSays = page.get_child(0)
	var words: Label = bubble.get_child(0)
	words.text = _filled(page.tr(key))
	bubble.position = Vector2(60.0, 60.0)
	bubble.visible = true
	bubble.reset_size()


## Two slips of the board with this job and the next one.
static func _pin_up(hud: GameHud, kind: int) -> void:
	var board: JobBoard = hud.sim.board
	board.slips.clear()
	board.deck.clear()
	for at: int in JobTable.SLIPS:
		var slip: JobSlip = JobSlip.new()
		slip.kind = (kind + at) % JobTable.COUNT
		slip.pay = 1250
		slip.spot = Vector2i(28 - 24 * at, 172)
		slip.corner = slip.spot
		board.slips.append(slip)
	hud.sim.tales.trip = kind + 1
	hud.refresh(0.1)


static func _toast(key: String) -> Control:
	var toast: Toast = Toast.new()
	toast.ready.connect(toast.show_message.bind(key), CONNECT_DEFERRED)
	return toast
