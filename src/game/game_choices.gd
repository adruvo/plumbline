class_name GameChoices
extends RefCounted
## What the player decides around a descent: the chart, the cable, one of two relics, and
## what an order brings. Belongs to a Game, which opens and closes the screens.

## Seconds in which a choice of relics does not listen: the keys are still held from digging.
const DEAF: float = 0.35

var game: Game

var _start: DescentStart
## Relics on their way into the bag that the player has just read about.
var _picked: int = 0
## The mine of the chart or the start he took, dug but not shown yet.
var _fresh: MineSim


func _init(owner_game: Game, start: DescentStart) -> void:
	game = owner_game
	_start = start


## True when something has to be chosen before the first step into this mine.
func has_a_choice() -> bool:
	return _start.is_fresh and game.profile.has_a_choice()


## What is said over the first seconds of a descent.
func introduce() -> void:
	var voice: MineVoice = game.voice
	if game.contract >= 0:
		voice.banner(
			game.tr(ContractTable.name_key(game.contract)),
			game.tr("CONTRACT_TITLE"),
			Palette.lamp()
		)
		voice.rule(game.tr(ContractTable.text_key(game.contract)))
	else:
		_first_tip()
	if game.weekly:
		var rule: String = game.tr(ShiftTable.name_key(game.sim.shift))
		var about: String = Phrase.list(game.tr(CableTable.name_key(game.sim.cable)), rule)
		voice.banner(game.tr("MENU_WEEKLY"), about, Palette.lamp())
		voice.rule(game.tr("TIP_WEEKLY"))
	elif game.counts() and game.profile.descents == 0 and game.sim.max_depth == 0:
		game.view.moments.open_yard()
		game.hud.arrive()


func _first_tip() -> void:
	if game.daily:
		game.voice.tip("TIP_DAILY")
	elif InputHints.device != InputGlyphs.Device.KEYBOARD:
		# On a pad the glyph would name the d-pad, while the thumb lies on the stick.
		game.voice.tip("TIP_START_TOUCH")
	else:
		game.voice.tip("TIP_START", &"move_down")


## The screens before a fresh mine: the chart first, then the cable that fits it.
func open_first() -> void:
	if not _start.offers_charts():
		_open_cables()
		return
	var screen: ChartScreen = ChartScreen.new()
	screen.profile = game.profile
	screen.charts = game.profile.charts()
	screen.chosen.connect(_on_chart)
	game.open_overlay(screen)


## A chest that was open when the game was saved is still open.
func reopen_chest() -> void:
	if not game.sim.offer.is_empty():
		on_offer()


func on_offer() -> void:
	_show_relics(game.sim.offer)


## A relic is in the bag. Who just picked it from two knows what it does.
func on_relic(relic: int) -> void:
	game.profile.see_relic(relic)
	if _picked > 0:
		_picked -= 1
		return
	_show_relics(PackedInt32Array([relic]))


func on_order_done() -> void:
	if not game.counts():
		return
	var money: int = OrderTable.pay(game.sim.shift, game.sim.world.nature)
	var opened: int = RelicShelf.fill_order(game.profile, game.sim.prize)
	game.profile.earn(money)
	game.sim.relics_open = RelicShelf.open(game.profile)
	var about: String = "+%d" % money
	if opened >= 0:
		var relic: String = game.tr(RelicTable.name_key(opened))
		about += "   " + game.tr("ORDER_OPENS").format({"relic": relic})
	game.voice.banner(game.tr("ORDER_DONE"), about, Palette.lamp(), MineVoice.Rank.PRAISE)
	game.hud.punch_money()


func on_mend(shop: ShopScreen) -> void:
	if not PaidHelp.mend(game.sim, game.profile):
		Audio.play_ui(&"ui_error")
		return
	shop.metres_lost = 0
	_bought(shop)
	Events.toast_requested.emit("TOAST_MENDED")


## Two relics of the keeper lie on the table once the shop is closed.
func on_relic_wish(shop: ShopScreen) -> void:
	if not PaidHelp.buy_relic(game.sim, game.profile):
		Audio.play_ui(&"ui_error")
		return
	Audio.play_sfx(&"buy")
	shop.close()
	game.do_later(reopen_chest)
	game.store_progress()
	Save.save_soon()


## Another of his cables on this winch.
func on_cable_wish(shop: ShopScreen) -> void:
	if not GreatWinch.change_cable(game.profile, game.sim):
		Audio.play_ui(&"ui_error")
		return
	Audio.play_sfx(&"buy")
	shop.next_cable = GreatWinch.next_cable(game.profile, game.sim)
	shop.refresh()
	Events.toast_requested.emit("TOAST_CABLE")
	game.store_progress()
	Save.save_soon()


## The page of the seven hearts. A mine chosen there is kept with the profile.
func on_hearts(shop: ShopScreen) -> void:
	var screen: GreatWinchScreen = GreatWinchScreen.new()
	screen.profile = game.profile
	screen.set_out.connect(_on_set_out)
	screen.closed.connect(shop.refresh)
	UiOverlay.open(shop, screen, game)


func _on_set_out(_nature: int) -> void:
	game.store_progress()
	Save.save_soon()


## The list of the yard. What he orders stands there when he steps out of the winch house.
func on_homes(shop: ShopScreen) -> void:
	var screen: HomeScreen = HomeScreen.new()
	screen.profile = game.profile
	screen.wanted.connect(_on_home_wish.bind(screen))
	screen.closed.connect(shop.refresh)
	shop.open_page(screen)


func _on_home_wish(id: StringName, screen: HomeScreen) -> void:
	var is_paint: bool = id == HomeTable.PAINT and game.profile.home.repaint()
	if not is_paint and not Homestead.buy(game.profile, id):
		screen.refuse(id)
		return
	Audio.play_sfx(&"buy")
	screen.refresh()
	screen.celebrate(id)
	game.store_progress()
	Save.save_soon()


## The heart will hang in straps instead of on a hook.
func on_harness(shop: ShopScreen) -> void:
	if not PaidHelp.buy_harness(game.sim, game.profile):
		Audio.play_ui(&"ui_error")
		return
	shop.harness_price = 0
	_bought(shop)
	Events.toast_requested.emit("TOAST_HARNESS")


## Who hangs on the cable with the heart and has the money can have it sent down to him.
func can_send_harness() -> bool:
	var price: int = PaidHelp.harness_price(game.sim) if game.counts() else 0
	return price > 0 and game.sim.carries_heart and game.profile.money >= price


func harness_words() -> String:
	return game.tr("HINT_HARNESS").format({"price": PaidHelp.HARNESS_PRICE})


func send_harness() -> bool:
	if not can_send_harness() or not PaidHelp.buy_harness(game.sim, game.profile):
		return false
	Audio.play_sfx(&"buy")
	game.hud.punch_money()
	Events.toast_requested.emit("TOAST_HARNESS")
	game.store_progress()
	Save.save_soon()
	return true


func _bought(shop: ShopScreen) -> void:
	Audio.play_sfx(&"buy")
	shop.refresh()
	shop.focus_first()
	game.store_progress()
	Save.save_soon()


## What the pause says about where he is and what he is asked to do.
func explain(menu: PauseMenu) -> void:
	menu.task = task()
	var rule: PackedStringArray = PlaceRule.for_pause(game.sim)
	menu.place = rule[0]
	menu.rule = rule[1]


## The order or the contract of this mine in one line, empty when there is none.
func task() -> String:
	if game.contract >= 0:
		return game.tr(ContractTable.text_key(game.contract))
	if OrderRules.status(game.sim) != OrderRules.Status.OPEN:
		return ""
	var title: String = game.tr(OrderTable.name_key(game.sim.order))
	title = game.tr("ORDER_TITLE").format({"name": title})
	return Phrase.stop(title, game.tr(OrderTable.text_key(game.sim.order)))


func on_order_lost(order: int) -> void:
	var name: String = game.tr(OrderTable.name_key(order))
	game.voice.banner(game.tr("ORDER_LOST"), name, Palette.TEXT_DIM)


func _show_relics(relics: PackedInt32Array) -> void:
	var popup: RelicPopup = RelicPopup.new()
	popup.relics = relics.duplicate()
	if relics.size() > 1 and game.counts():
		popup.both_price = PaidHelp.both_price(game.sim)
		popup.purse = game.profile.money
	popup.in_mine = not EndlessRules.runs(game.sim)
	if PatentTable.is_valid(relics[0]):
		popup.ask_for_patent(game.sim)
	else:
		popup.wait = MineMoments.chest_wait()
	popup.deaf = 0.0 if DevTools.force_automated else DEAF + popup.wait
	popup.closed.connect(_on_relic_closed.bind(popup))
	game.open_overlay(popup)


func _on_relic_closed(popup: RelicPopup) -> void:
	if popup.relics.size() > 1:
		game.sim.offer_pick = popup.picked
		_picked = 1 if RelicTable.is_found(popup.relics[0]) else 0
		if popup.picked == PaidHelp.BOTH:
			game.sim.offer_pick = 0
			if PaidHelp.take_both(game.sim, game.profile):
				_picked = 2
				Audio.play_sfx(&"buy")
				game.store_progress()
	game.close_overlay()


func _on_chart(chart: Chart, world: MineWorld) -> void:
	# Each step in a frame of its own: together they stopped the game for 55 ms, in the very
	# frame the next screen should have slid in.
	var began: int = Time.get_ticks_usec()
	_start.take_chart(chart, world)
	FrameWatch.span("take chart", began)
	game.do_later(_dig.bind(chart.world_seed, 0))
	game.do_later(_paint)
	game.do_later(_show_mine)
	game.do_later(_open_cables)


func _dig(world_seed: int, start: int) -> void:
	var began: int = Time.get_ticks_usec()
	_fresh = _start.begin(world_seed, start)
	FrameWatch.span("chart mine", began)


## The colors of every tile: half of what a new mine costs the view.
func _paint() -> void:
	var began: int = Time.get_ticks_usec()
	game.view.prepare(_fresh.world)
	FrameWatch.span("chart paint", began)


func _show_mine() -> void:
	var began: int = Time.get_ticks_usec()
	game.change_sim(_fresh)
	_fresh = null
	FrameWatch.span("chart bind", began)


func _open_cables() -> void:
	var began: int = Time.get_ticks_usec()
	var screen: CableScreen = CableScreen.new()
	screen.profile = game.profile
	screen.full_game = Platform.entitlements.is_full_game()
	screen.is_journey = game.sim.journey.kind() != NatureTable.PLAIN
	screen.chosen.connect(_on_cable.bind(screen), CONNECT_ONE_SHOT)
	game.open_overlay(screen)
	FrameWatch.span("cable screen", began)


func _on_cable(_cable: int, screen: CableScreen) -> void:
	var sim: MineSim = game.sim
	if game.profile.cable != sim.cable or game.profile.shift != sim.shift or screen.start > 0:
		# A deeper start or another shift is another mine: in steps, like that of a chart.
		game.do_later(_dig.bind(sim.world.seed_value, screen.start))
		game.do_later(_paint)
		game.do_later(_show_mine)
	game.close_overlay()
	game.do_later(_open_outfit)


## A mine with a heart of its own: what he takes along for it.
func _open_outfit() -> void:
	if not OutfitRules.is_offered(game.sim):
		_set_out()
		return
	var screen: OutfitScreen = OutfitScreen.new()
	screen.profile = game.profile
	screen.sim = game.sim
	screen.wanted.connect(_on_outfit.bind(screen))
	screen.closed.connect(_on_packed)
	game.open_overlay(screen)


func _on_outfit(piece: int, screen: OutfitScreen) -> void:
	if not OutfitRules.buy(game.sim, game.profile, piece):
		screen.refuse(piece)
		return
	Audio.play_sfx(&"buy")
	screen.refresh()
	screen.celebrate(piece)


func _on_packed() -> void:
	game.close_overlay()
	game.do_later(_set_out)


## The mine of his choice stands: what it asks for is said, and the save knows it.
func _set_out() -> void:
	game.store_progress()
	Save.save_soon()
	game.do_later(reopen_chest)
	if OrderTable.is_valid(game.sim.order):
		var order: int = game.sim.order
		var title: String = game.tr("ORDER_TITLE").format(
			{"name": game.tr(OrderTable.name_key(order))}
		)
		game.voice.gift(title, game.tr(OrderTable.text_key(order)), Palette.lamp())
		game.voice.tip("TIP_ORDER")
