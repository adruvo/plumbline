class_name Career
extends RefCounted
## Plays descent after descent with the bot and one profile until the first win, the way
## a new player's first hour goes. The balance test and tools/balance_report read the
## numbers to catch tuning regressions.

## Empty dives in a row after which the bot gives the mine up and starts a new one.
const GIVE_UP_DIVES: int = 3
const LAYERS: int = 5
## Share of the purse it gives away for a second relic or other charts, how often it has
## charts redrawn, and the metres of lost cable it has mended.
const SPARE_SHARE: float = 0.4
const REDRAWS: int = 2
const MEND_FROM: int = 3
## Share of the purse it gives for a relic of the keeper while it still saves for a part.
const RELIC_SHARE: float = 0.6
## What it keeps when it buys the outfit of a mine.
const KEEPS: int = 1500
## A person who hangs about for so many ticks pulls and goes home: a bot could wait for ever where
## nothing takes his air.
const HANGS_ABOUT: int = 2700

var profile: Profile = Profile.new()
var total_ticks: int = 0
var descents: int = 0
var losses: int = 0
var abandoned: int = 0
var dives: int = 0
var won: bool = false
var first_sale_tick: int = -1
var first_layer2_tick: int = -1
## Money earned in each descent, in order.
var income: PackedInt32Array = PackedInt32Array()
var depths: PackedInt32Array = PackedInt32Array()
## Cable type every descent of this career uses.
var cable: int = CableTable.LINE
## Layer that ends the career, 3 plays it like the demo.
var goal_layer: int = DemoRules.LAST_LAYER
## Takes the lift to the deepest hall it knows and can pay, like a player who has been
## there. Without it every mine starts at the surface.
var lifts: bool = false
var first_layer3_tick: int = -1
var first_layer4_tick: int = -1
var first_layer5_tick: int = -1
## Times the heart was hooked to the cable, and times it sank back.
var hooked: int = 0
## Hearts he wants to have in the Great Winch, and the tick each one came up at.
var hearts: int = 1
var heart_ticks: PackedInt32Array = PackedInt32Array()
var heart_lost: int = 0
## Orders filled, the natures of the mines in order, and the relics offered and taken.
var orders: int = 0
var natures: PackedInt32Array = PackedInt32Array()
var offered: PackedInt32Array = PackedInt32Array()
var taken: PackedInt32Array = PackedInt32Array()
## Where it took one relic of two: the one it took and the one it left.
var chosen: PackedInt32Array = PackedInt32Array()
var left: PackedInt32Array = PackedInt32Array()
## Digs mines of this nature from the start, -1 for the charts a player gets.
var nature: int = -1
var style: MineBot.Style = MineBot.Style.CAREFUL
## How it chooses from the board at the winch.
var taste: JobCraft.Taste = JobCraft.Taste.JUDGEMENT
## How it uses the rigging, and mines that have none of it: the game before the fixed lines.
var rigs: RigCraft.Use = RigCraft.Use.WELL
var bare: bool = false
## Counters of the rigging over all mines.
var rigged: Dictionary[String, int] = {}
## When he found each piece of the rigging, in ticks: 0 for never.
var rig_ticks: PackedInt32Array = [0, 0, 0, 0]
var shift: int = 0
## The side the bot takes in every hall, empty when it judges for itself, and what it had of each
## hall at the end, -1 for none.
var patents: PackedInt32Array = PackedInt32Array()
var chosen_set: PackedInt32Array = PackedInt32Array([-1, -1, -1])
var last_relics: PackedInt32Array = PackedInt32Array()
## Cables burnt and frayed through, spilled is ore shaken out by a spring line.
var burnt: int = 0
var frayed: int = 0
var spilled: int = 0
var lost_value: int = 0
## Per layer (0 is layer 1): ticks spent there, cables lost there, ore money dug there.
var layer_ticks: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
var layer_cuts: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
var layer_ore: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
var layer_losses: PackedInt32Array = PackedInt32Array([0, 0, 0, 0, 0])
## Money in the purse when layers 2 to 5 were reached first in this career, and at its end.
## -1 for a layer it never came to.
var purse: PackedInt32Array = PackedInt32Array([-1, -1, -1, -1, -1])
## Most ticks in a row without a step, a hit or the winch turning, away from a winch.
var longest_still: int = 0


## Runs until a win or until max_ticks of play. Returns true when the bot won.
func run(career_seed: int, max_ticks: int, caution: float = 1.0) -> bool:
	var seeds: SimRng = SimRng.new(career_seed)
	while not _is_done() and not has_enough() and total_ticks < max_ticks:
		var sim: MineSim = open_mine(seeds)
		var deep: bool = lifts and sim.journey.kind() == NatureTable.PLAIN
		var start: int = _best_start() if deep else 0
		if start > 0 and profile.pay_start(start):
			sim.begin_at_station(start)
			PatentRules.lay_out_skipped(sim)
		var bot: MineBot = _player()
		bot.caution = caution
		bot.rigs = rigs
		play_descent(sim, bot, max_ticks - total_ticks)
	return won


func _is_done() -> bool:
	return won and (goal_layer != DemoRules.LAST_LAYER or GreatWinch.count(profile) >= hearts)


## Who plays, what he buys, and whether he would switch the game off now. PoorCareer has other
## answers.
func _player() -> MineBot:
	var bot: MineBot = MineBot.of(style)
	bot.taste = taste
	bot.patents = patents
	return bot


func _shop() -> Array[StringName]:
	return ShopAdvice.shop(profile)


func has_enough() -> bool:
	return false


func _watch(_sim: MineSim) -> void:
	pass


## A fresh mine: a plain one at first, later one of the charts on offer.
func open_mine(seeds: SimRng) -> MineSim:
	var chart: Chart = Chart.of(seeds.next_int() & 0x3FFFFFFF, maxi(nature, 0), OrderTable.NONE)
	if nature < 0 and profile.has_charts():
		var charts: Array[Chart] = Chart.offer(
			chart.world_seed,
			profile.last_nature,
			RelicShelf.still_closed(profile),
			GreatWinch.wish(profile)
		)
		while profile.redraws < REDRAWS and _spares(profile.redraw_price()):
			profile.redraw_charts()
			charts = Chart.offer(
				seeds.next_int() & 0x3FFFFFFF,
				profile.last_nature,
				RelicShelf.still_closed(profile),
				GreatWinch.wish(profile)
			)
		chart = charts[seeds.pick_index(charts.size())]
		for card: Chart in charts:
			if profile.hearts > 0 and not GreatWinch.has(profile, card.nature):
				chart = card
		profile.last_nature = chart.nature
	natures.append(chart.nature)
	var world: MineWorld = MineWorld.generate_career(chart.world_seed, chart.nature)
	var sim: MineSim = MineSim.new(chart.world_seed, profile.levels, world, cable, shift)
	sim.order = chart.order
	sim.prize = chart.relic
	sim.relics_open = RelicShelf.open(profile)
	sim.goal_layer = goal_layer
	sim.blind = true
	GreatWinch.open(profile, sim)
	sim.rigging.closed = bare
	for piece: int in OutfitTable.COUNT:
		# It is gone with the mine, but so is the reason to save: only the next part comes first.
		if profile.money - OutfitRules.price(sim, piece) >= KEEPS:
			OutfitRules.buy(sim, profile, piece)
	TripDealer.begin(sim, profile)
	return sim


## One descent to its end (or until the tick budget is used up).
func play_descent(sim: MineSim, bot: MineBot, budget: int) -> void:
	var used: int = 0
	var last_cargo: int = 0
	var still: int = 0
	var goes_home: bool = false
	while sim.state == MineSim.State.PLAYING and used < budget and not has_enough():
		if sim.empty_dives >= GIVE_UP_DIVES:
			abandoned += 1
			break
		bot.decide(sim)
		if not sim.offer.is_empty():
			_open_chest(sim)
		goes_home = not sim.at_base() and (goes_home or still > HANGS_ABOUT)
		if goes_home:
			bot.move = Vector2i.ZERO
			bot.reel = true
			bot.piton = false
		last_cargo = sim.cargo_value()
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
		used += 1
		var busy: bool = sim.move_left > 0 or sim.dig_cooldown > 0 or sim.at_base()
		still = 0 if busy else still + 1
		longest_still = maxi(longest_still, still)
		layer_ticks[_layer(sim.cell.y)] += 1
		for event: Vector4i in sim.events:
			_on_event(sim, event)
		_watch(sim)
	total_ticks += used
	for hall: int in PatentTable.HALLS:
		var had: int = PatentRules.taken(sim, hall)
		chosen_set[hall] = had if had < 0 else had - PatentTable.of(hall, 0)
	last_relics = sim.relics.duplicate()
	descents += 1
	income.append(sim.banked)
	depths.append(sim.max_depth)
	dives += sim.dives
	if sim.state == MineSim.State.WON:
		won = true
		if goal_layer == DemoRules.LAST_LAYER:
			profile.record_heart(cable, shift, MineHeart.kind(sim))
			profile.hearts += 1
			heart_ticks.append(total_ticks)
	elif sim.state == MineSim.State.LOST:
		lost_value += last_cargo
		losses += 1
		layer_losses[_layer(sim.cell.y)] += 1
	purse[LAYERS - 1] = profile.money
	for key: String in sim.tally:
		if key.begins_with("rig_"):
			var before: int = rigged.get(key, 0)
			rigged[key] = before + sim.tally[key]
	TripLog.note(profile, sim)
	GreatWinch.close(profile, sim)
	profile.record_descent(sim.max_depth, sim.banked, sim.state == MineSim.State.WON)


func _open_chest(sim: MineSim) -> void:
	if not RelicTable.is_found(sim.offer[0]):
		return
	if _spares(PaidHelp.both_price(sim)) and PaidHelp.take_both(sim, profile):
		return
	if sim.offer.size() == 2:
		chosen.append(sim.offer[sim.offer_pick])
		left.append(sim.offer[1 - sim.offer_pick])


## The set of patents he ended with, as three letters: A left, B right, - none.
func set_name() -> String:
	var name: String = ""
	for side: int in chosen_set:
		name += "-AB"[side + 1]
	return name


## What he ended with: the levels of the shop, the cable and the patents, and the relics if wanted.
func end_state(with_relics: bool) -> String:
	var parts: PackedStringArray = PackedStringArray([set_name(), CableTable.IDS[cable]])
	for id: StringName in UpgradeTable.IDS:
		parts.append(str(profile.level(id)))
	if with_relics:
		var had: Array = Array(last_relics)
		had.sort()
		parts.append(str(had))
	return " ".join(parts)


func minutes() -> float:
	return float(total_ticks) / float(Loadout.TICKS_PER_SECOND) / 60.0


## A player spends on extras only what he will not miss: nothing while he still saves for an
## upgrade, unless the purse is deep.
func _spares(price: int) -> bool:
	return price <= int(float(profile.money) * SPARE_SHARE)


func _best_start() -> int:
	# After the first heart only a start that opens the next shift is worth anything.
	var counted: bool = profile.hearts > 0
	var deepest: int = ShiftTable.DEEPEST_COUNTED_START if counted else ShiftTable.START_ENDLESS - 1
	for start: int in range(deepest, 0, -1):
		if profile.can_start_at(start):
			return start
	return 0


## Things for the yard come after everything that helps in the mine: he keeps the price of the
## next part, and from the fourth layer on that of the harness.
func _build_home(sim: MineSim) -> void:
	var wish: StringName = Homestead.next_wish(profile)
	while not wish.is_empty():
		var kept: int = maxi(ShopAdvice.of(profile, profile.money).price, 0)
		if profile.deepest_layer >= 4 and profile.hearts == 0 and not sim.tally.has("harness"):
			kept = maxi(kept, PaidHelp.HARNESS_PRICE)
		if profile.money - HomeTable.price(wish) < kept or not Homestead.buy(profile, wish):
			return
		wish = Homestead.next_wish(profile)


static func _layer(row: int) -> int:
	return clampi(MineWorld.layer_of(row), 1, LAYERS) - 1


func _on_event(sim: MineSim, event: Vector4i) -> void:
	match event.x:
		MineSim.Ev.SOLD:
			profile.earn(event.w)
			if first_sale_tick < 0:
				first_sale_tick = total_ticks + sim.ticks
		MineSim.Ev.WIN, MineSim.Ev.STATION:
			profile.earn(event.w)
		MineSim.Ev.ORE:
			layer_ore[_layer(event.z)] += Tiles.ORE_VALUE[event.w]
		MineSim.Ev.CUT:
			layer_cuts[_layer(event.z)] += 1
		MineSim.Ev.SURFACE:
			if PaidHelp.metres_lost(sim) >= MEND_FROM:
				PaidHelp.mend(sim, profile)
			if not _shop().is_empty():
				sim.set_levels(profile.levels)
			PaidHelp.buy_harness(sim, profile)
			var price: int = PaidHelp.relic_price(sim)
			if (
				price > 0
				and (PaidHelp.is_a_gift(sim) or price <= int(float(profile.money) * RELIC_SHARE))
			):
				PaidHelp.buy_relic(sim, profile)
			_build_home(sim)
		MineSim.Ev.RIG_FOUND:
			rig_ticks[event.w] = total_ticks + sim.ticks
		MineSim.Ev.LAYER:
			if event.w >= 2 and event.w <= LAYERS and purse[event.w - 2] < 0:
				purse[event.w - 2] = profile.money
			profile.reach_layer(event.w)
			if event.w == 2 and first_layer2_tick < 0:
				first_layer2_tick = total_ticks + sim.ticks
			elif event.w == 3 and first_layer3_tick < 0:
				first_layer3_tick = total_ticks + sim.ticks
			elif event.w == 4 and first_layer4_tick < 0:
				first_layer4_tick = total_ticks + sim.ticks
			elif event.w == 5 and first_layer5_tick < 0:
				first_layer5_tick = total_ticks + sim.ticks
		MineSim.Ev.ORDER_DONE:
			orders += 1
			RelicShelf.fill_order(profile, sim.prize)
			profile.earn(OrderTable.pay(shift, sim.world.nature))
			sim.relics_open = RelicShelf.open(profile)
		MineSim.Ev.OFFER:
			offered.append_array(sim.offer)
		MineSim.Ev.RELIC:
			taken.append(event.w)
		MineSim.Ev.HEART_TAKEN:
			hooked += 1
			PaidHelp.buy_harness(sim, profile)
		MineSim.Ev.HEART_LOST:
			heart_lost += 1
		MineSim.Ev.BURN:
			burnt += 1
		MineSim.Ev.FRAYED:
			frayed += 1
		MineSim.Ev.SPILL:
			spilled += event.w
