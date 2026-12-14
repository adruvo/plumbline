extends GdUnitTestSuite
## Nobody may be stuck: from every state of a descent there is a way to the next one, and
## the next mine can be played without any money.

const X: int = MineWorld.SHAFT_X
const TOP: int = MineWorld.VAULT_ROW


## A shaft of soft rock under the Iron Hall, magnets along its lower half, ore at its end.
func _magnet_shaft() -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.STEELROCK)
	for y: int in range(MineWorld.LAYER4_ROW, TOP + 17):
		world.set_tile(X, y, Tiles.EMPTY)
		if y > TOP + 7:
			world.set_tile(X - 1, y, Tiles.MAGNET)
			world.set_tile(X + 1, y, Tiles.MAGNET)
	for x: int in range(1, MineWorld.WIDTH - 1):
		for y: int in range(MineWorld.LAYER4_ROW, TOP):
			world.set_tile(x, y, Tiles.EMPTY)
	world.set_tile(X, TOP + 16, Tiles.STARIRON)
	var sim: MineSim = MineSim.new(1, {"pitons": 1, "drill": 4}, world)
	sim.begin_at_station(2)
	sim.relics.append(RelicTable.AIRPIN)
	sim.gear = Loadout.from_levels(sim.levels, sim.relics, sim.cable, sim.shift)
	return sim


## Career 4 on the chain, careless, stood for an hour like this: an air pin next to it, so the
## air never ran low, and magnets that refused every step.
func test_a_bot_held_by_magnets_next_to_an_air_pin_goes_home() -> void:
	var sim: MineSim = _magnet_shaft()
	var bot: MineBot = MineBot.of(MineBot.Style.CARELESS)
	var deepest: int = 0
	var waited: int = 0
	for tick: int in 60 * 60:
		bot.decide(sim)
		var before: Vector2i = sim.cell
		sim.step(bot.move, bot.reel, sim.cell.y == TOP + 8 and sim.rope.piton_count() == 0, false)
		deepest = maxi(deepest, sim.cell.y)
		waited = waited + 1 if sim.cell == before else 0
		assert_int(waited).is_less(MineBot.BORED + 200)
		if sim.dives > 0:
			break
	assert_int(deepest).is_between(TOP + 7, TOP + 15)
	assert_int(sim.dives).is_equal(1)
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)


func test_who_is_sealed_in_with_endless_air_can_give_up() -> void:
	var sim: MineSim = _magnet_shaft()
	while sim.cell.y < TOP + 6 or sim.move_left > 0:
		sim.step(Vector2i.DOWN, false, false, false)
	sim.step(Vector2i.ZERO, false, true, false)
	for y: int in range(TOP, sim.cell.y):
		sim.world.set_tile(X, y, Tiles.STEELROCK)
	var air: float = sim.air
	for tick: int in 600:
		sim.step(Vector2i.UP, false, false, false)
	assert_float(sim.air).is_equal(air)
	assert_int(sim.state).is_equal(MineSim.State.PLAYING)
	sim.gives_up = true
	sim.step(Vector2i.ZERO, false, false, false)
	assert_int(sim.state).is_equal(MineSim.State.LOST)
	assert_bool(sim.gives_up).is_false()


## Whatever somebody does with the controls, the winch, the climb or giving up ends the dive.
func test_every_state_of_a_wild_dive_has_a_way_out() -> void:
	for run: int in 6:
		var rng: SimRng = SimRng.new(run + 1)
		var levels: Dictionary = {"cable": 2, "drill": 2, "dynamite": 1}
		var sim: MineSim = MineSim.new(run + 50, levels, null, run % CableTable.COUNT)
		sim.blind = true
		var move: Vector2i = Vector2i.DOWN
		for tick: int in 60 * 60:
			if tick % 40 == 0:
				move = MineSim.DIRS[rng.range_int(0, 3)] if rng.chance(0.6) else Vector2i.DOWN
			sim.step(move, rng.chance(0.05), tick % 900 == 0, tick % 1300 == 0)
		var bot: MineBot = MineBot.new()
		var home: bool = sim.at_base()
		for tick: int in 60 * 90:
			if home or sim.state != MineSim.State.PLAYING:
				break
			bot.decide(sim)
			sim.step(bot.move, bot.reel, false, false)
			home = sim.at_base()
		if not home and sim.state == MineSim.State.PLAYING:
			sim.gives_up = true
			sim.step(Vector2i.ZERO, false, false, false)
		assert_bool(home or sim.state != MineSim.State.PLAYING).is_true()


## No money and no gear: every new mine has ore that the first drill and cable can bring up.
func test_every_mine_pays_without_any_gear() -> void:
	for seed_value: int in range(1, 25):
		var sim: MineSim = MineSim.new(seed_value, {})
		sim.blind = true
		var bot: MineBot = MineBot.new()
		for tick: int in 60 * 60 * 2:
			bot.decide(sim)
			sim.step(bot.move, bot.reel, false, false)
			if sim.banked > 0:
				break
		(
			assert_int(sim.banked)
			. override_failure_message("seed %d earned nothing" % seed_value)
			. is_greater(0)
		)
