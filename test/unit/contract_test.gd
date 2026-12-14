extends GdUnitTestSuite
## ContractTable, ContractRules, CableTable and DemoRules. The bot plays the contracts it
## understands, so a change of the generator cannot make them impossible unnoticed.

const X: int = MineWorld.SHAFT_X


## Wants nothing but the rooms it has not seen yet.
class RoomBot:
	extends MineBot

	func _worth(sim: MineSim, x: int, y: int) -> float:
		for room: Vector4i in sim.rooms:
			var area: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x)).grow(-1)
			if room.w == 0 and area.has_point(Vector2i(x, y)):
				return 100000.0
		return 0.0


## Plays a contract with the bot until it is judged. Returns the last status.
func _play(
	id: String, minutes: float, heat_limit: float = 0.62, bot: MineBot = MineBot.new()
) -> ContractRules.Status:
	var contract: int = ContractTable.find(id)
	var sim: MineSim = ContractRules.start(contract)
	bot.heat_limit = heat_limit
	for tick: int in int(minutes * 3600.0):
		bot.decide(sim)
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
		var status: ContractRules.Status = ContractRules.status(contract, sim)
		if status != ContractRules.Status.OPEN:
			return status
	return ContractRules.Status.OPEN


func test_the_table_is_complete() -> void:
	assert_int(ContractTable.count()).is_equal(30)
	var seeds: Dictionary[int, bool] = {}
	var last_layer: int = 1
	for contract: int in ContractTable.count():
		assert_int(ContractTable.find(ContractTable.id_of(contract))).is_equal(contract)
		assert_int(ContractTable.table(contract, "need").size()).is_greater(0)
		assert_bool(CableTable.is_valid(ContractTable.number(contract, "cable"))).is_true()
		var kit: Dictionary = ContractTable.table(contract, "kit")
		for id: String in kit:
			var level: int = kit[id]
			assert_int(level).is_between(1, UpgradeTable.max_level(StringName(id)))
		seeds[ContractTable.number(contract, "seed")] = true
		var layer: int = ContractTable.number(contract, "layer")
		assert_int(layer).is_greater_equal(last_layer)
		last_layer = layer
		var full: int = ContractTable.reward(contract, false)
		assert_int(ContractTable.reward(contract, true)).is_between(1, full / 2)
	assert_int(seeds.size()).is_equal(ContractTable.count())
	assert_int(ContractTable.find("nope")).is_equal(-1)


func test_unlocking_follows_the_deepest_layer_and_the_demo() -> void:
	assert_bool(ContractRules.is_unlocked(0, 1)).is_true()
	assert_bool(ContractRules.is_unlocked(ContractTable.find("saw"), 1)).is_false()
	assert_bool(ContractRules.is_unlocked(ContractTable.find("saw"), 2)).is_true()
	assert_bool(ContractRules.is_unlocked(ContractTable.find("gate"), 2)).is_false()
	assert_bool(DemoRules.contract_allowed(DemoRules.DEMO_CONTRACTS - 1, false)).is_true()
	assert_bool(DemoRules.contract_allowed(DemoRules.DEMO_CONTRACTS, false)).is_false()
	assert_bool(DemoRules.contract_allowed(DemoRules.DEMO_CONTRACTS, true)).is_true()
	assert_bool(DemoRules.contract_allowed(-1, true)).is_false()
	# No demo contract starts below the wall.
	for contract: int in DemoRules.DEMO_CONTRACTS:
		assert_int(ContractTable.number(contract, "layer")).is_less(DemoRules.WALL_LAYER)


func test_the_demo_wall_stands_at_layer_three() -> void:
	assert_int(DemoRules.goal_layer(false, false)).is_equal(3)
	assert_int(DemoRules.goal_layer(true, true)).is_equal(3)
	assert_int(DemoRules.goal_layer(true, false)).is_equal(DemoRules.LAST_LAYER)
	assert_bool(DemoRules.cable_allowed(CableTable.SPRING, false)).is_true()
	assert_bool(DemoRules.cable_allowed(CableTable.CHAIN, false)).is_false()
	assert_bool(DemoRules.cable_allowed(CableTable.CHAIN, true)).is_true()
	assert_bool(DemoRules.cable_allowed(9, true)).is_false()


func test_every_cable_has_a_price_a_strength_and_a_weakness() -> void:
	assert_int(CableTable.IDS.size()).is_equal(CableTable.COUNT)
	assert_int(CableTable.PRICE[CableTable.LINE]).is_equal(0)
	assert_str(CableTable.name_key(CableTable.CHAIN)).is_equal("CABLE_CHAIN")
	assert_str(CableTable.good_key(CableTable.LINE)).is_equal("CABLE_LINE_GOOD")
	assert_str(CableTable.bad_key(CableTable.LINE)).is_equal("CABLE_LINE_BAD")
	assert_str(CableTable.good_key(CableTable.LINE)).is_equal("CABLE_LINE_GOOD")
	for cable: int in CableTable.COUNT:
		var gear: Loadout = Loadout.from_levels({"cable": 2}, PackedInt32Array(), cable)
		assert_float(gear.cable_length).is_less_equal(42.0)
		assert_float(gear.heat_rate).is_greater(0.0)


func test_limits_fail_a_contract() -> void:
	var plumb: int = ContractTable.find("plumb")
	var sim: MineSim = ContractRules.start(plumb)
	assert_int(ContractRules.status(plumb, sim)).is_equal(ContractRules.Status.OPEN)
	assert_object(ContractRules.progress(plumb, sim)).is_equal(Vector2i(0, 26))
	sim.peak("bends_peak", 2)
	assert_object(ContractRules.cap(plumb, sim)).is_equal(Vector2i(2, 1))
	assert_int(ContractRules.status(plumb, sim)).is_equal(ContractRules.Status.FAILED)
	var rush: int = ContractTable.find("rush")
	sim = ContractRules.start(rush)
	assert_int(ContractRules.seconds_left(rush, sim)).is_equal(150)
	sim.ticks = 151 * 60
	assert_int(ContractRules.status(rush, sim)).is_equal(ContractRules.Status.FAILED)
	var copper: int = ContractTable.find("copper")
	sim = ContractRules.start(copper)
	assert_int(ContractRules.seconds_left(copper, sim)).is_equal(-1)
	assert_int(ContractRules.dives_left(copper, sim)).is_equal(4)
	sim.dives = 4
	assert_int(ContractRules.status(copper, sim)).is_equal(ContractRules.Status.FAILED)
	sim.count("ore_0", 18)
	assert_int(ContractRules.status(copper, sim)).is_equal(ContractRules.Status.DONE)


## Straight down there is rock the kit cannot bite. Three steps to the right there is not.
func test_the_plumb_line_needs_the_right_column() -> void:
	assert_int(_plumb(0)).is_equal(ContractRules.Status.FAILED)
	assert_int(_plumb(3)).is_equal(ContractRules.Status.DONE)


func _plumb(column: int) -> ContractRules.Status:
	var plumb: int = ContractTable.find("plumb")
	var sim: MineSim = ContractRules.start(plumb)
	while sim.cell.x < X + column:
		sim.step(Vector2i.RIGHT, false, false, false)
	for tick: int in 60 * 60 * 3:
		var down: bool = sim.max_depth < 26
		sim.step(Vector2i.DOWN if down else Vector2i.ZERO, not down, false, false)
		if ContractRules.status(plumb, sim) != ContractRules.Status.OPEN:
			break
	return ContractRules.status(plumb, sim)


func test_the_strongbox_is_in_its_mine() -> void:
	var sim: MineSim = ContractRules.start(ContractTable.find("strongbox"))
	assert_int(sim.items.values().count(RoomTable.Item.STRONGBOX)).is_equal(1)
	assert_int(sim.cable).is_equal(CableTable.SPRING)


func test_layer_three_contracts_start_at_the_lower_winch() -> void:
	var sim: MineSim = ContractRules.start(ContractTable.find("opal"))
	assert_object(sim.cell).is_equal(MineWorld.STATION)
	assert_bool(sim.at_base()).is_true()
	assert_int(sim.goal_layer).is_greater(4)
	assert_int(ContractRules.start(ContractTable.find("gate")).goal_layer).is_equal(4)
	sim = ContractRules.start(ContractTable.find("lock"))
	assert_object(sim.cell).is_equal(MineWorld.DEEP_STATION)
	sim = ContractRules.start(ContractTable.find("pearl"))
	assert_object(sim.cell).is_equal(MineWorld.HEART_STATION)


## The bot digs for ore on its own, which is enough for these goals. A contract without
## cuts needs some luck with loose rock, so it may try other ways down.
func test_the_bot_finishes_the_contracts_it_understands() -> void:
	var goals: Array[String] = [
		"copper",
		"rush",
		"strongbox",
		"silver",
		"saw",
		"gold",
		"opal",
		"gate",
		"steady",
		"sun",
		"stariron",
		"sparks",
		"lock",
		"pearl",
		"heart",
		"plates",
		"pulley",
		"roots",
		"glass",
		"lakes",
		"beads",
		"trolley",
		"wire",
		"pole",
		"healer",
		"shearpin",
	]
	var results: PackedInt32Array = PackedInt32Array()
	results.resize(goals.size())
	var lock: Mutex = Mutex.new()
	var group: int = WorkerThreadPool.add_group_task(
		func(at: int) -> void:
			var status: ContractRules.Status = _try(goals[at])
			lock.lock()
			results[at] = status
			lock.unlock(),
		goals.size()
	)
	WorkerThreadPool.wait_for_group_task_completion(group)
	for at: int in goals.size():
		assert_int(results[at]).override_failure_message(goals[at]).is_equal(
			ContractRules.Status.DONE
		)


## Plays a contract until the bot has done it or has no other way to try.
func _try(id: String) -> ContractRules.Status:
	var status: ContractRules.Status = ContractRules.Status.FAILED
	for stretch: float in [0.5, 0.0, 0.25, 0.8]:
		var bot: MineBot = MineBot.new()
		bot.stretch_use = stretch
		status = _play(id, 20.0, 0.4 if id == "opal" else 0.62, bot)
		if status == ContractRules.Status.DONE:
			break
	return status


## Two steps to the right of the winch the way down is straight, and so is the rope.
func test_a_straight_shaft_keeps_the_old_rope_whole() -> void:
	var contract: int = ContractTable.find("hemp")
	var sim: MineSim = ContractRules.start(contract)
	while sim.cell.x < X + 2:
		sim.step(Vector2i.RIGHT, false, false, false)
	for tick: int in 60 * 120:
		var down: bool = sim.max_depth < 40
		sim.step(Vector2i.DOWN if down else Vector2i.ZERO, not down, false, false)
		if ContractRules.status(contract, sim) != ContractRules.Status.OPEN:
			break
	assert_int(ContractRules.status(contract, sim)).is_equal(ContractRules.Status.DONE)


func test_a_bot_that_looks_for_rooms_finishes_old_places() -> void:
	for id: String in ["rooms", "grubs"]:
		var status: ContractRules.Status = _play(id, 20.0, 0.62, RoomBot.new())
		assert_int(status).override_failure_message(id).is_equal(ContractRules.Status.DONE)
