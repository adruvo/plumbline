extends "res://tools/autoplay_hearts.gd"
## The places of the journeys, played by MineBot in front of the camera: "journeys" for all of them,
## "journeys_1" for one kind of mine, and the page with the outfit.

const PATIENCE: int = 60 * 160
## Pictures of a place: ticks after he came to it.
const SOON: int = 50
## Ticks without news before he leaves a finished hall: the hearts that do something on the way up
## get more.
const STAYS: int = SOON * 12
const STAYS_LONG: int = 60 * 40
## Ticks after a place asks for the next thing at which that thing is in the middle of it.
const UNDER_WAY: int = 330


func _halls_and_hearts(part: String) -> void:
	await super(part)
	if not part.begins_with("journeys"):
		return
	var which: String = part.trim_prefix("journeys").trim_prefix("_")
	for nature: int in range(NatureTable.HOLLOW, NatureTable.COUNT):
		if which.is_empty() or which == str(nature):
			await _journey_of(nature)


func _journey_of(nature: int) -> void:
	print("AUTOPLAY: the journey of the %s mine" % NatureTable.IDS[nature])
	var profile: Profile = _heart_owner(1)
	profile.money = 9000
	var began: int = Time.get_ticks_usec()
	var world: MineWorld = MineWorld.generate_career(HUNT_SEED + nature, nature)
	var sim: MineSim = MineSim.new(world.seed_value, HEART_KIT, world)
	GreatWinch.open(profile, sim)
	FrameWatch.exclude(began)
	await _outfit_page(sim, profile)
	for number: int in sim.journey.count():
		await _journey_place(sim, number, "journey_%d_%d" % [nature, number])


func _outfit_page(sim: MineSim, profile: Profile) -> void:
	var page: OutfitScreen = OutfitScreen.new()
	page.sim = sim
	page.profile = profile
	page.wanted.connect(
		func(piece: int) -> void:
			OutfitRules.buy(sim, profile, piece)
			page.refresh()
	)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	var screen: CanvasItem = get_tree().current_scene as CanvasItem
	screen.hide()
	add_child(layer)
	layer.add_child(page)
	await _wait(0.7)
	page.wanted.emit(OutfitTable.GUIDE)
	await _wait(0.4)
	await _shot("outfit")
	layer.queue_free()
	screen.show()
	await _wait(0.2)


## He hangs over the place, and the bot does the rest.
func _journey_place(sim: MineSim, number: int, label: String) -> void:
	var area: Rect2i = sim.journey.area(number)
	var hall: bool = sim.journey.is_hall(number)
	sim.stations = number
	if number > 0:
		sim.anchor = MineWorld.STATIONS[number - 1]
	sim.cell = Vector2i(Journey.SHAFT, area.position.y - 2)
	sim.cargo.fill(0)
	for row: int in range(sim.anchor.y + 1, area.position.y):
		sim.world.set_tile(Journey.SHAFT, row, Tiles.EMPTY)
	sim.prev_cell = sim.cell
	if sim.journey.kind() == NatureTable.FAULTED and not hall:
		sim.cargo[1] = sim.gear.bag_size
	MineCable.restring(sim, sim.anchor)
	var game: Game = await _hunt_with(sim)
	if game == null:
		return
	var bot: MineBot = MineBot.of(MineBot.Style.CAREFUL)
	var stays: int = STAYS if sim.journey.kind() < NatureTable.DROWNED else STAYS_LONG
	var last: int = -1000
	var shown: int = last
	var shots: int = 0
	var asked: Dictionary[String, int] = {}
	var thought: int = -1
	var from: int = game.sim.ticks
	while game.sim.ticks - from < PATIENCE * (3 if hall else 1):
		# Up at a winch the rock below may change: the mine waits until he chose.
		if game.overlay() is RelicPopup:
			_release_all()
			await _wait(0.5)
			await _take_relic(game.overlay() as RelicPopup)
		var tick: int = game.sim.ticks - from
		# With the buttons, as a person: the game itself steps the mine.
		if tick != thought:
			thought = tick
			bot.decide(game.sim)
			game.sim.air = game.sim.gear.air_ticks
		_apply(bot.move, bot.reel, bot.piton and thought % 6 < 3, bot.dynamite)
		_set_action(MinerHands.SEND, game.sim.send_now)
		_set_action(MinerHands.STRIKE, game.sim.strike_now)
		var second: JourneySecond = game.sim.journey.second
		var asks: String = JourneySecond.IDS[second.kind()] if second != null else ""
		if not asks.is_empty() and not asked.has(asks):
			asked[asks] = tick
		for event: Vector4i in game.sim.events:
			if event.x == MineSim.Ev.JOURNEY and tick - last > 200 and shots < 8:
				last = tick
		await get_tree().process_frame
		if asked.get(asks, 0) > 0 and tick - asked[asks] > UNDER_WAY:
			asked[asks] = -1
			await _shot("%s_%s" % [label, asks])
		if tick - last >= SOON / 4 and shown != last:
			shown = last
			shots += 1
			await _shot("%s_%d" % [label, shots])
		if game.sim.journey.is_done(number) and tick - last > (stays if hall else SOON):
			break
		if game.sim.state != MineSim.State.PLAYING or game.sim.tally.has("heart_lost"):
			break
	_release_all()
	_check(game.sim.journey.is_done(number), "%s is done" % label)
	await _shot("%s_end" % label)
	await _leave_to_menu()
