extends GdUnitTestSuite
## Layer 5: DeepGenerator, MineLiving (rock that heals, glands, valves) and MineHeart.

const X: int = MineWorld.SHAFT_X
const TOP: int = MineWorld.LIVING_ROW
const LEVELS: Dictionary = {"cable": 5}


## Living rock of one kind with a shaft under the winch of the Living Hall.
func _sim(cable: int = CableTable.LINE, bottom: int = TOP + 12) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.MARROW)
	for x: int in range(1, MineWorld.WIDTH - 1):
		for y: int in range(MineWorld.LAYER5_ROW, TOP):
			world.set_tile(x, y, Tiles.EMPTY)
	for y: int in range(TOP, bottom + 1):
		world.set_tile(X, y, Tiles.EMPTY)
	var sim: MineSim = MineSim.new(1, LEVELS, world, cable)
	sim.goal_layer = DemoRules.LAST_LAYER
	sim.begin_at_station(3)
	return sim


func _hold(sim: MineSim, move: Vector2i, ticks: int, reel: bool = false) -> Array[int]:
	var seen: Array[int] = []
	for tick: int in ticks:
		sim.air = float(sim.gear.air_ticks)
		sim.step(move, reel, false, false)
		for event: Vector4i in sim.events:
			seen.append(event.x)
	return seen


func test_the_living_rock_lies_under_an_unchanged_mine() -> void:
	for world_seed: int in 8:
		var above: MineWorld = MineGenerator.new(world_seed).build()
		var world: MineWorld = MineWorld.generate(world_seed)
		# The two new rooms go into layers 3 and 4: layers 1 and 2 stay as they were.
		var rows: int = MineWorld.LAYER3_ROW * MineWorld.WIDTH
		assert_bool(above.tiles.slice(0, rows) == world.tiles.slice(0, rows)).is_true()
		assert_int(world.count_of(Tiles.PEARL)).is_greater(10)
		assert_int(world.count_of(Tiles.ICHOR)).is_greater(3)
		assert_int(world.count_of(Tiles.GLAND)).is_greater(5)
		assert_int(world.valves.size()).is_greater(2)
		for valve: Vector2i in world.valves:
			assert_bool(world.is_solid(valve.x, valve.y)).is_false()
		assert_int(world.heart.y).is_between(MineWorld.HEART_ROW, MineWorld.HEIGHT - 4)
		var deepest: DeepGenerator = DeepGenerator.new(world.duplicate_world())
		assert_object(deepest.world).is_not_null()


func test_a_hole_closes_unless_the_cable_holds_it_open() -> void:
	var sim: MineSim = _sim()
	_hold(sim, Vector2i.DOWN, 500)
	assert_int(sim.cell.y).is_equal(TOP + 12)
	var far: Vector2i = Vector2i(X + 6, TOP + 4)
	var near: Vector2i = Vector2i(X + 1, TOP + 4)
	MineDig.break_tile(sim, far, false)
	MineDig.break_tile(sim, near, false)
	var seen: Array[int] = _hold(sim, Vector2i.ZERO, MineLiving.BEAT * 2)
	assert_array(seen).contains([MineSim.Ev.BEAT])
	assert_bool(sim.world.is_solid(far.x, far.y)).is_false()
	assert_float(MineLiving.closing(sim, far.x, far.y)).is_greater(0.4)
	seen = _hold(sim, Vector2i.ZERO, MineLiving.BEAT * 2)
	assert_array(seen).contains([MineSim.Ev.HEAL])
	assert_int(sim.world.tile(far.x, far.y)).is_equal(Tiles.BUD)
	assert_bool(sim.world.is_solid(near.x, near.y)).is_false()
	assert_int(sim.tally["healed"]).is_equal(1)
	assert_bool(MineLiving.is_alive(MineWorld.LOCK_ROW)).is_false()


## The winch jammed for good when the cable lay along the right wall of a hole.
func test_the_rock_never_grows_over_a_cable_at_either_wall() -> void:
	for side: int in [-1, 1]:
		var sim: MineSim = _sim(CableTable.LINE, TOP + 3)
		# Out to one side, ten down and back under the shaft: the cable hugs the wall between.
		var way: Array[Vector2i] = []
		for y: int in range(TOP + 3, TOP + 14):
			way.append(Vector2i(X + side, y))
		for step: int in 4:
			way.append(Vector2i(X + side - side * (step + 1), TOP + 13))
		for cell: Vector2i in way:
			sim.world.set_tile(cell.x, cell.y, Tiles.EMPTY)
			MineLiving.wound(sim, cell)
		_hold(sim, Vector2i.DOWN, 200)
		_hold(sim, Vector2i(side, 0), 30)
		_hold(sim, Vector2i.DOWN, 300)
		_hold(sim, Vector2i(-side, 0), 60)
		assert_object(sim.cell).is_equal(way[way.size() - 1])
		_hold(sim, Vector2i.ZERO, MineLiving.BEAT * 6)
		for cell: Vector2i in way:
			assert_bool(sim.world.is_solid(cell.x, cell.y)).is_false()
		_hold(sim, Vector2i.ZERO, 400, true)
		assert_bool(sim.at_base()).is_true()


func test_a_gland_swells_at_the_cable_and_cuts_it() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X + 1, TOP + 5, Tiles.GLAND)
	sim.glands.append(Vector2i(X + 1, TOP + 5))
	var seen: Array[int] = _hold(sim, Vector2i.DOWN, 500)
	seen.append_array(_hold(sim, Vector2i.ZERO, 700))
	assert_array(seen).contains([MineSim.Ev.GLAND_WARN, MineSim.Ev.GLAND_BURST, MineSim.Ev.CUT])
	assert_bool(sim.cable_cut).is_true()
	assert_array(sim.glands).is_empty()


func test_a_gland_dug_out_in_time_does_nothing() -> void:
	var sim: MineSim = _sim()
	sim.world.set_tile(X + 1, TOP + 5, Tiles.GLAND)
	sim.glands.append(Vector2i(X + 1, TOP + 5))
	MineDig.break_tile(sim, Vector2i(X + 1, TOP + 5), true)
	assert_int(sim.tally.get("bursts", 0)).is_equal(0)
	assert_array(sim.glands).is_empty()


func test_a_shut_valve_holds_the_cable_and_the_way() -> void:
	var sim: MineSim = _sim()
	var valve: Vector2i = Vector2i(X, TOP + 5)
	_hold(sim, Vector2i.DOWN, 500)
	sim.valves = [valve]
	var held: int = 0
	var moved: bool = false
	for tick: int in MineLiving.VALVE_PERIOD:
		var before: Vector2i = sim.cell
		var phase: int = MineLiving.valve_phase(sim, valve)
		assert_bool(MineLiving.blocks(sim, valve)).is_equal(phase == 2)
		_hold(sim, Vector2i.ZERO, 1, true)
		if sim.pinched:
			held += 1
		elif before != sim.cell:
			moved = true
		if sim.cell.y < valve.y:
			break
	assert_bool(moved or held > 0).is_true()
	sim = _sim()
	_hold(sim, Vector2i.DOWN, 500)
	sim.valves = [valve]
	for phase: int in [1, 2]:
		while MineLiving.valve_phase(sim, valve) != phase:
			_hold(sim, Vector2i.ZERO, 1)
	_hold(sim, Vector2i.ZERO, 12)
	var at: Vector2i = sim.cell
	_hold(sim, Vector2i.ZERO, 40, true)
	assert_bool(sim.pinched).is_true()
	assert_object(sim.cell).is_equal(at)


func test_pulling_strains_the_cable_and_resting_relieves_it() -> void:
	var sim: MineSim = _sim()
	_hold(sim, Vector2i.DOWN, 500)
	sim.heart_home = sim.cell
	assert_bool(MineHeart.take(sim)).is_true()
	_hold(sim, Vector2i.ZERO, 90, true)
	var strained: float = sim.tension
	assert_float(strained).is_greater(0.1)
	_hold(sim, Vector2i.ZERO, 110)
	assert_float(sim.tension).is_less(strained)
	# At full strain the cable parts and the heart sinks back.
	sim.tension = 0.99
	var seen: Array[int] = []
	while not sim.cable_cut:
		seen = _hold(sim, Vector2i.ZERO, 1, true)
	assert_array(seen).contains([MineSim.Ev.CUT, MineSim.Ev.HEART_LOST])
	assert_bool(sim.carries_heart).is_false()
	var home: int = MineWorld.index(sim.heart_home.x, sim.heart_home.y)
	assert_int(sim.items[home]).is_equal(RoomTable.Item.HEART)
	assert_bool(MineHeart.take(sim)).is_false()


func test_the_heart_at_the_winch_ends_the_mine() -> void:
	var sim: MineSim = _sim()
	_hold(sim, Vector2i.DOWN, 30)
	MineHeart.take(sim)
	for tick: int in 4000:
		_hold(sim, Vector2i.ZERO, 1, sim.tension < 0.6)
		if sim.state != MineSim.State.PLAYING:
			break
	assert_int(sim.state).is_equal(MineSim.State.WON)
	assert_int(sim.tally["heart"]).is_equal(1)
	assert_int(sim.banked).is_equal(MineHeart.BONUS)


## The words at the end are chosen by what the cable went through.
func test_the_cable_chooses_the_last_words() -> void:
	var sim: MineSim = _sim()
	sim.tally["tension_peak"] = 40
	assert_str(HeartEnding.verdict_key(sim)).is_equal("ENDING_STRAIGHT")
	sim.tally["tension_peak"] = 75
	assert_str(HeartEnding.verdict_key(sim)).is_equal("ENDING_HELD")
	sim.tally["tension_peak"] = 96
	assert_str(HeartEnding.verdict_key(sim)).is_equal("ENDING_STRAND")
	sim.tally["heart_lost"] = 1
	assert_str(HeartEnding.verdict_key(sim)).is_equal("ENDING_AGAIN")


func test_every_cable_bears_the_heart_in_its_own_way() -> void:
	var pulls: Array[float] = []
	for cable: int in CableTable.COUNT:
		pulls.append(MineHeart.pull(_sim(cable)))
	assert_float(pulls[CableTable.CHAIN]).is_less(pulls[CableTable.LINE])
	assert_float(CableTable.HAUL_KICK[CableTable.SPRING]).is_less(0.05)


func test_the_state_of_the_living_rock_survives_a_save() -> void:
	var sim: MineSim = _sim()
	_hold(sim, Vector2i.DOWN, 300)
	MineDig.break_tile(sim, Vector2i(X + 6, TOP + 4), false)
	_hold(sim, Vector2i.ZERO, MineLiving.BEAT)
	sim.heart_home = Vector2i(X, MineWorld.HEART_ROW)
	MineHeart.take(sim)
	sim.tension = 0.42
	sim.drum_loss = 3.0
	var again: MineSim = MineSnapshot.restore(MineSnapshot.save(sim))
	assert_bool(again.carries_heart).is_true()
	assert_float(again.tension).is_equal_approx(0.42, 0.001)
	assert_float(again.drum_loss).is_equal_approx(3.0, 0.001)
	assert_int(again.scars.size()).is_equal(sim.scars.size())
	assert_object(again.heart_home).is_equal(sim.heart_home)


## The relics of the deep: each one bends a rule of the cable.
func test_relics_of_the_deep() -> void:
	var sim: MineSim = _sim()
	_hold(sim, Vector2i.DOWN, 100)
	var plain: float = MineAir.drain(sim)
	sim.relics = PackedInt32Array([RelicTable.PLUMB])
	sim.set_levels(LEVELS)
	assert_float(MineAir.drain(sim)).is_equal_approx(plain * RelicTable.PLUMB_DRAIN, 0.001)
	sim.relics = PackedInt32Array([RelicTable.GREENLUNG])
	sim.set_levels(LEVELS)
	sim.air = 100.0
	sim.world.set_tile(X + 1, sim.cell.y, Tiles.BUD)
	MineDig.break_tile(sim, Vector2i(X + 1, sim.cell.y), true)
	assert_float(sim.air).is_greater(100.0)
	sim.relics = PackedInt32Array([RelicTable.SHOE])
	sim.set_levels(LEVELS)
	sim.grip = 8.0
	assert_int(PerkRules.power(sim)).is_equal(
		mini(int(8.0 * RelicTable.SHOE_POWER), RelicTable.SHOE_MOST)
	)
	sim.relics = PackedInt32Array([RelicTable.INCH])
	sim.set_levels(LEVELS)
	var hit: int = MineDig.strength(sim, Tiles.MARROW)
	sim.splice_loss = sim.cable_left() - 2.0
	assert_int(MineDig.strength(sim, Tiles.MARROW)).is_equal(hit * 2)
	assert_bool(RelicTable.is_useful(RelicTable.GREENLUNG, 3, CableTable.LINE)).is_false()
	assert_bool(RelicTable.is_useful(RelicTable.SHOE, 4, CableTable.HEMP)).is_false()


func test_endless_rounds_go_deeper_on_less_cable() -> void:
	var first: MineSim = EndlessRules.start(
		7, LEVELS, CableTable.CHAIN, 1, PackedInt32Array([RelicTable.SPOOL])
	)
	assert_bool(EndlessRules.runs(first)).is_true()
	assert_bool(first.gear.has_relic(RelicTable.SPOOL)).is_true()
	assert_int(first.depth()).is_greater(MineWorld.HEART_ROW)
	assert_int(first.items.values().count(RoomTable.Item.HEART)).is_equal(0)
	assert_bool(EndlessRules.is_over(first)).is_false()
	first.cell.y = MineWorld.HEART_ROW + 1
	assert_bool(EndlessRules.is_over(first)).is_true()
	first.cargo[0] = 2
	first.banked = 50
	var second: MineSim = EndlessRules.next(first)
	assert_int(second.round_number).is_equal(1)
	assert_int(second.depth()).is_greater(first.depth() - 4)
	assert_int(second.banked).is_greater(50)
	assert_array(Array(second.relics)).is_equal(Array(first.relics))
	# Not less cable, but something else that is different: see drum_test.
	assert_float(MineCable.limit(second)).is_equal_approx(MineCable.limit(first), 0.001)
	assert_int(second.offer.size()).is_equal(2)
	# From the second round on the dangers mix.
	var glands: int = 0
	for y: int in range(MineWorld.VAULT_ROW, MineWorld.LOCK_ROW):
		for x: int in MineWorld.WIDTH:
			glands += 1 if second.world.tile(x, y) == Tiles.GLAND else 0
	assert_int(glands).is_greater(0)
