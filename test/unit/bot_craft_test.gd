extends GdUnitTestSuite
## BotCraft: the bot uses pitons, dynamite and relics the way somebody who read them would.

const X: int = MineWorld.SHAFT_X


func _sim(relics: Array, kind: int = Tiles.DIRT) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(kind)
	var sim: MineSim = MineSim.new(1, {"cable": 5, "drill": 4, "tank": 5}, world)
	for relic: int in relics:
		MineItems.grant_relic(sim, relic)
	return sim


func _go(sim: MineSim, move: Vector2i, cells: int) -> void:
	for cell: int in cells:
		var from: Vector2i = sim.cell
		for tick: int in 400:
			sim.step(move, false, false, false)
			if sim.cell != from and sim.move_left == 0:
				break


func test_a_piton_goes_where_its_relic_needs_it() -> void:
	var bot: MineBot = MineBot.new()
	var plain: MineSim = _sim([])
	plain.pitons_left = 1
	_go(plain, Vector2i.DOWN, 8)
	assert_bool(BotCraft.wants_a_piton(bot, plain)).is_false()
	var pulley: MineSim = _sim([RelicTable.PULLEY])
	assert_bool(BotCraft.wants_a_piton(bot, pulley)).is_false()
	_go(pulley, Vector2i.DOWN, 8)
	pulley.gear.cable_length = pulley.cable_used() + BotCraft.PULLEY_FROM - 1.0
	assert_bool(BotCraft.wants_a_piton(bot, pulley)).is_true()
	pulley.pitons_left = 0
	assert_bool(BotCraft.wants_a_piton(bot, pulley)).is_false()


func test_a_shaped_charge_goes_into_hard_rock_below() -> void:
	var bot: MineBot = MineBot.new()
	var soft: MineSim = _sim([RelicTable.CHARGE])
	_go(soft, Vector2i.DOWN, 6)
	assert_bool(BotCraft.wants_a_blast(bot, soft)).is_false()
	var hard: MineSim = _sim([RelicTable.CHARGE])
	_go(hard, Vector2i.DOWN, 6)
	for row: int in range(1, 7):
		hard.world.set_tile(hard.cell.x, hard.cell.y + row, Tiles.OBSIDIAN)
	assert_bool(BotCraft.wants_a_blast(bot, hard)).is_true()
	hard.step(Vector2i.ZERO, false, false, true)
	assert_bool(BotCraft.takes_cover(hard)).is_true()
	assert_bool(BotCraft.is_in_the_blast(hard)).is_true()


## Ore on the cable is a bonus: the bot does not stay down longer for it, the winch is slow.
func test_the_trolley_is_no_bigger_bag() -> void:
	var sim: MineSim = _sim([RelicTable.TROLLEY])
	assert_int(BotCraft.room_for_ore(sim)).is_equal(sim.gear.bag_size)


func test_nobody_turns_around_at_the_door_of_a_hall() -> void:
	var sim: MineSim = _sim([])
	var hall: int = MineWorld.range_below(sim.anchor).y
	sim.gear.cable_length = 200.0
	sim.cell = Vector2i(X, hall - BotCraft.DOOR_ROWS - 1)
	assert_bool(BotCraft.is_at_the_door(sim)).is_false()
	sim.cell = Vector2i(X, hall - 3)
	sim.heat = 0.7
	assert_bool(BotCraft.is_at_the_door(sim)).is_true()
	sim.heat = 0.95
	assert_bool(BotCraft.is_at_the_door(sim)).is_false()
	sim.heat = 0.0
	sim.air = 1.0
	assert_bool(BotCraft.is_at_the_door(sim)).is_false()


## A short cable does not get longer by pulling at it: two refusals and the bot goes home.
func test_a_taut_cable_sends_the_bot_home_at_once() -> void:
	var sim: MineSim = _sim([])
	_go(sim, Vector2i.DOWN, 10)
	sim.gear.cable_length = sim.cable_used()
	var bot: MineBot = MineBot.new()
	var turned: int = -1
	for tick: int in 60 * 8:
		bot.decide(sim)
		sim.step(bot.move, bot.reel, bot.piton, bot.dynamite)
		if bot.is_returning():
			turned = tick
			break
	assert_int(turned).is_between(0, 60 * 5)
