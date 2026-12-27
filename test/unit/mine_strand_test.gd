extends GdUnitTestSuite
## MineStrand: roots, brittle cables, nests and ore on the cable, and the relics that work
## through the way the cable lies.

const X: int = MineWorld.SHAFT_X

var _seen: Array[int] = []


func before_test() -> void:
	_seen.clear()


## Soft ground all over, with the levels of somebody who can go far in it.
func _sim(cable: int, relics: Array = [], shift: int = 0, levels: Dictionary = {}) -> MineSim:
	var world: MineWorld = MineWorld.new()
	world.tiles.fill(Tiles.DIRT)
	for y: int in MineWorld.HEIGHT:
		world.set_tile(0, y, Tiles.BEDROCK)
		world.set_tile(MineWorld.WIDTH - 1, y, Tiles.BEDROCK)
	var kit: Dictionary = {"cable": 4, "drill": 5, "tank": 5}
	kit.merge(levels, true)
	var sim: MineSim = MineSim.new(1, kit, world, cable, shift)
	for relic: int in relics:
		MineItems.grant_relic(sim, relic)
	return sim


func _step(sim: MineSim, move: Vector2i, reel: bool = false, piton: bool = false) -> void:
	sim.step(move, reel, piton, false)
	for event: Vector4i in sim.events:
		_seen.append(event.x)


func _go(sim: MineSim, move: Vector2i, cells: int) -> void:
	for cell: int in cells:
		var from: Vector2i = sim.cell
		for tick: int in 200:
			_step(sim, move)
			if sim.cell != from and sim.move_left == 0:
				break


## A staircase: every step down after a step aside bends the cable around a corner.
func _stairs(sim: MineSim, steps: int) -> void:
	_go(sim, Vector2i.DOWN, 3)
	for step: int in steps:
		_go(sim, Vector2i.RIGHT if step % 2 == 0 else Vector2i.LEFT, 3)
		_go(sim, Vector2i.DOWN, 2)


func _wait(sim: MineSim, ticks: int) -> void:
	for tick: int in ticks:
		_step(sim, Vector2i.ZERO)


func test_a_bend_that_stands_takes_root_and_lets_cable_out() -> void:
	var sim: MineSim = _sim(CableTable.ROOT)
	_stairs(sim, 3)
	_wait(sim, MineStrand.ROOT_TICKS + 12)
	var rooted: int = sim.strand.rooted()
	assert_int(rooted).is_equal(sim.rope.corner_count())
	assert_int(rooted).is_greater_equal(3)
	assert_array(_seen).contains([MineSim.Ev.ROOTED])
	assert_float(sim.strand.extra_length(sim)).is_equal_approx(3.0 * float(rooted), 0.01)
	var reach: float = MineCable.reach(sim)
	# Pulling the bends out takes the roots and their cable with them.
	for tick: int in 3000:
		_step(sim, Vector2i.ZERO, true)
		if sim.rope.corner_count() == 0:
			break
	assert_int(sim.strand.rooted()).is_equal(0)
	assert_float(MineCable.reach(sim)).is_less(reach)


func test_a_glass_line_cracks_when_it_is_bent_too_often_and_a_piton_helps() -> void:
	var sim: MineSim = _sim(CableTable.GLASS)
	_stairs(sim, 3)
	assert_int(sim.rope.corner_count()).is_greater(sim.gear.brittle)
	_wait(sim, int(MineStrand.CRACK_TICKS) + 60)
	assert_array(_seen).contains([MineSim.Ev.CRACK_WARN, MineSim.Ev.CRACKED, MineSim.Ev.CUT])
	assert_bool(sim.cable_cut).is_true()
	_seen.clear()
	var pinned: MineSim = _sim(CableTable.GLASS)
	_stairs(pinned, 2)
	_step(pinned, Vector2i.ZERO, false, true)
	_stairs(pinned, 1)
	assert_int(pinned.rope.piton_count()).is_equal(1)
	assert_int(pinned.rope.corner_count()).is_less_equal(pinned.gear.brittle)
	_wait(pinned, 700)
	assert_bool(pinned.cable_cut).is_false()


func test_a_glass_line_lights_the_rock_beside_it() -> void:
	var dark: MineSim = _sim(CableTable.LINE)
	var lit: MineSim = _sim(CableTable.GLASS)
	_go(dark, Vector2i.DOWN, 20)
	_go(lit, Vector2i.DOWN, 20)
	assert_int(dark.light.light_at(X + 1, 6)).is_less(lit.light.light_at(X + 1, 6))
	assert_int(lit.light.light_at(X + 1, 6)).is_greater(60)


func test_the_brittle_shift_cracks_every_cable() -> void:
	var calm: MineSim = _sim(CableTable.CHAIN)
	assert_int(calm.gear.brittle).is_equal(0)
	var hard: MineSim = _sim(CableTable.CHAIN, [], ShiftTable.BRITTLE)
	assert_int(hard.gear.brittle).is_equal(ShiftTable.BRITTLE_BENDS)


func test_grubs_bite_a_cable_that_lies_still_and_leave_a_moving_one() -> void:
	var sim: MineSim = _sim(CableTable.LINE)
	sim.world.set_tile(X + 1, 4, Tiles.NEST)
	sim.has_nests = true
	_go(sim, Vector2i.DOWN, 8)
	assert_float(sim.splice_loss).is_equal(0.0)
	_wait(sim, MineStrand.GNAW_TICKS + 30)
	assert_array(_seen).contains([MineSim.Ev.GNAW_WARN, MineSim.Ev.GNAWED])
	assert_float(sim.splice_loss).is_equal_approx(MineStrand.GNAW_LOSS, 0.01)
	# The chain is iron.
	var chain: MineSim = _sim(CableTable.CHAIN)
	chain.world.set_tile(X + 1, 4, Tiles.NEST)
	chain.has_nests = true
	_go(chain, Vector2i.DOWN, 8)
	_wait(chain, MineStrand.GNAW_TICKS * 2)
	assert_float(chain.splice_loss).is_equal(0.0)


func test_the_pulley_gives_cable_for_pitons() -> void:
	var sim: MineSim = _sim(CableTable.LINE, [RelicTable.PULLEY])
	assert_int(sim.pitons_left).is_equal(1)
	var before: float = MineCable.reach(sim)
	_go(sim, Vector2i.DOWN, 5)
	_step(sim, Vector2i.ZERO, false, true)
	assert_int(sim.rope.piton_count()).is_equal(1)
	assert_float(MineCable.reach(sim) - before).is_equal_approx(RelicTable.PULLEY_LENGTH, 0.01)


func test_the_shear_pin_lets_go_instead_of_the_cable() -> void:
	var sim: MineSim = _sim(CableTable.LINE, [RelicTable.SHEARPIN])
	_go(sim, Vector2i.DOWN, 5)
	_step(sim, Vector2i.ZERO, false, true)
	_go(sim, Vector2i.DOWN, 5)
	assert_bool(sim.cut_cable(Vector2i(X, 3))).is_false()
	assert_int(sim.rope.piton_count()).is_equal(0)
	assert_bool(sim.cable_cut).is_false()
	assert_bool(sim.cut_cable(Vector2i(X, 3))).is_true()
	assert_int(sim.gear.pitons).is_equal(3)


## With the knife a cut costs the cable, not the bag.
func test_the_knife_keeps_the_bag_through_a_cut() -> void:
	for knife: bool in [false, true]:
		var sim: MineSim = _sim(CableTable.SPRING, [RelicTable.KNIFE] if knife else [])
		_go(sim, Vector2i.DOWN, 5)
		sim.cargo[1] = 3
		assert_bool(sim.cut_cable(Vector2i(X, 2))).is_true()
		assert_int(sim.cargo[1]).is_equal(3 if knife else 0)


## With no piton left the knife knots one from the cable, which is shorter until the winch.
func test_the_knife_knots_a_piton_from_the_cable() -> void:
	var sim: MineSim = _sim(CableTable.LINE, [RelicTable.KNIFE])
	_go(sim, Vector2i.DOWN, 4)
	_go(sim, Vector2i.RIGHT, 3)
	_go(sim, Vector2i.DOWN, 3)
	sim.pitons_left = 0
	var limit: float = MineCable.limit(sim)
	_step(sim, Vector2i.ZERO, false, true)
	assert_int(sim.rope.piton_count()).is_equal(1)
	var knotted: float = limit - RelicTable.KNIFE_KNOT + RelicTable.KNIFE_SPARE
	assert_float(MineCable.limit(sim)).is_equal_approx(knotted, 0.01)
	assert_int(sim.pitons_left).is_equal(0)
	assert_int(sim.tally.get("knots", 0)).is_equal(1)


## With the knife every piton in the cable holds a spare metre, and taking it back takes it.
func test_the_knife_splices_spare_cable_at_every_piton() -> void:
	for knife: bool in [false, true]:
		var sim: MineSim = _sim(CableTable.LINE, [RelicTable.KNIFE] if knife else [])
		_go(sim, Vector2i.DOWN, 4)
		_go(sim, Vector2i.RIGHT, 3)
		sim.pitons_left = 2
		var limit: float = MineCable.limit(sim)
		_step(sim, Vector2i.ZERO, false, true)
		assert_int(sim.rope.piton_count()).is_equal(1)
		var spare: float = RelicTable.KNIFE_SPARE if knife else 0.0
		assert_float(MineCable.limit(sim)).is_equal_approx(limit + spare, 0.01)
		assert_bool(MineDig.take_piton(sim)).is_true()
		assert_float(MineCable.limit(sim)).is_equal_approx(limit, 0.01)


func test_without_the_knife_no_piton_means_no_piton() -> void:
	var sim: MineSim = _sim(CableTable.LINE)
	_go(sim, Vector2i.DOWN, 4)
	_go(sim, Vector2i.RIGHT, 3)
	sim.pitons_left = 0
	_step(sim, Vector2i.ZERO, false, true)
	assert_int(sim.rope.piton_count()).is_equal(0)
	assert_bool(MineDig.can_knot(sim)).is_false()


## The hook takes the ore beside a broken tile out of the rock, across the way of the drill.
func test_the_hook_reaps_ore_beside_the_shaft() -> void:
	for hook: bool in [false, true]:
		var sim: MineSim = _sim(CableTable.LINE, [RelicTable.HOOK] if hook else [])
		_go(sim, Vector2i.DOWN, 4)
		var below: Vector2i = sim.cell + Vector2i.DOWN
		sim.world.set_tile(below.x - 1, below.y, Tiles.GOLD)
		sim.world.set_tile(below.x + 1, below.y, Tiles.SILVER)
		sim.world.set_tile(below.x, below.y, Tiles.DIRT)
		sim.world.set_tile(below.x, below.y + 1, Tiles.GOLD)
		sim.cargo.fill(0)
		sim.break_tile(below, true)
		assert_int(sim.cargo[2]).is_equal(1 if hook else 0)
		assert_int(sim.cargo[1]).is_equal(1 if hook else 0)
		var left: int = sim.world.tile(below.x - 1, below.y)
		assert_int(left).is_equal(Tiles.STONE if hook else Tiles.GOLD)
		# Ahead of the drill is not across it.
		assert_int(sim.world.tile(below.x, below.y + 1)).is_equal(Tiles.GOLD)


## The trolley takes the weight of the bag off the winch.
func test_the_trolley_eases_the_winch_under_a_full_bag() -> void:
	var ticks: Array[int] = []
	for relics: Array in [[], [RelicTable.TROLLEY]]:
		var sim: MineSim = _sim(CableTable.LINE, relics)
		_go(sim, Vector2i.DOWN, 10)
		sim.cargo[0] = sim.gear.bag_size
		ticks.append(MineCable.reel_ticks(sim))
	assert_int(ticks[1]).is_less(ticks[0])


## The drag hook pulls in ore that lies near, also when the miner walks up to it.
func test_the_hook_pulls_in_ore_lying_near() -> void:
	var sim: MineSim = _sim(CableTable.LINE, [RelicTable.HOOK])
	_go(sim, Vector2i.DOWN, 5)
	MineItems.add_drop(sim, sim.cell + Vector2i(0, -2), 2, 2)
	assert_int(sim.cargo[2]).is_equal(2)
	assert_bool(sim.drops.is_empty()).is_true()
	sim.cargo.fill(0)
	sim.cargo[0] = sim.gear.bag_size - 1
	MineItems.add_drop(sim, sim.cell + Vector2i(0, -2), 3, 3)
	assert_int(sim.cargo[3]).is_equal(1)
	assert_int(sim.drops.size()).is_equal(1)


func test_the_trolley_hangs_ore_on_the_cable_and_sells_it() -> void:
	var sim: MineSim = _sim(CableTable.LINE, [RelicTable.TROLLEY])
	_go(sim, Vector2i.DOWN, 10)
	MineItems.add_drop(sim, Vector2i(X, 6), 2, 3)
	sim.cargo[0] = sim.gear.bag_size
	for tick: int in 2000:
		_step(sim, Vector2i.ZERO, true)
		if sim.strand.trolley_count() > 0:
			break
	assert_int(sim.strand.trolley[2]).is_equal(3)
	var bag: int = sim.gear.bag_size * Tiles.ORE_VALUE[0]
	for tick: int in 2000:
		_step(sim, Vector2i.ZERO, true)
		if sim.banked > 0:
			break
	assert_int(sim.banked).is_equal(bag + 3 * Tiles.ORE_VALUE[2])
	assert_int(sim.strand.trolley_count()).is_equal(0)


func test_the_string_pays_for_the_bends_of_the_trip() -> void:
	var sim: MineSim = _sim(CableTable.LINE, [RelicTable.BEADS])
	_stairs(sim, 4)
	var bends: int = sim.strand.trip_bends
	assert_int(bends).is_greater_equal(4)
	var pay: float = 1.0 + RelicTable.BEADS_PAY * float(bends)
	assert_float(sim.strand.pay(sim)).is_equal_approx(pay, 0.001)
	sim.strand.trip_bends = 99
	assert_float(sim.strand.pay(sim)).is_less_equal(
		1.0 + RelicTable.BEADS_PAY * float(RelicTable.BEADS_MOST) + 0.001
	)


func test_the_air_hose_is_kind_near_the_winch_and_hard_far_from_it() -> void:
	var used: Array[float] = []
	for relics: Array in [[], [RelicTable.AIRHOSE]]:
		for rows: int in [3, 40]:
			var sim: MineSim = _sim(CableTable.LINE, relics, 0, {"cable": 3})
			_go(sim, Vector2i.DOWN, rows)
			var before: float = sim.air
			_wait(sim, 120)
			used.append(before - sim.air)
	assert_float(used[2]).is_less(used[0] * 0.8)
	assert_float(used[3]).is_greater(used[1] * 1.1)


func test_the_strand_survives_the_save() -> void:
	var sim: MineSim = _sim(CableTable.ROOT, [RelicTable.TROLLEY])
	_stairs(sim, 3)
	_wait(sim, MineStrand.ROOT_TICKS + 12)
	sim.strand.trolley[3] = 2
	sim.strand.stress = 0.4
	sim.order = OrderTable.WINDING
	sim.relics_open = PackedInt32Array([RelicTable.WORM, RelicTable.POLE])
	sim.prize = RelicTable.FUSE
	sim.offer = PackedInt32Array([RelicTable.LUNG, RelicTable.BEADS])
	sim.world.nature = NatureTable.IRON
	var text: String = JSON.stringify(MineSnapshot.save(sim))
	var parsed: Dictionary = JSON.parse_string(text)
	var again: MineSim = MineSnapshot.restore(parsed)
	assert_int(again.strand.rooted()).is_equal(sim.strand.rooted())
	assert_int(again.strand.trolley_count()).is_equal(2)
	assert_float(again.strand.stress).is_equal_approx(0.4, 0.001)
	assert_int(again.strand.trip_bends).is_equal(sim.strand.trip_bends)
	assert_int(again.order).is_equal(OrderTable.WINDING)
	assert_array(Array(again.relics_open)).is_equal([RelicTable.WORM, RelicTable.POLE])
	assert_int(again.prize).is_equal(RelicTable.FUSE)
	assert_array(Array(again.offer)).is_equal(Array(sim.offer))
	assert_int(again.world.nature).is_equal(NatureTable.IRON)
	assert_float(MineCable.reach(again)).is_equal_approx(MineCable.reach(sim), 0.01)


func test_the_trolley_takes_ore_dug_with_a_full_bag() -> void:
	var sim: MineSim = _sim(CableTable.LINE, [RelicTable.TROLLEY])
	_go(sim, Vector2i.DOWN, 4)
	sim.cargo[0] = sim.gear.bag_size
	sim.world.set_tile(X, sim.cell.y + 1, Tiles.COPPER)
	_go(sim, Vector2i.DOWN, 1)
	assert_int(sim.strand.trolley_count()).is_greater(0)
	sim.cut_cable(sim.cell)
	assert_int(sim.strand.trolley_count()).is_equal(0)


## The bot counts the roots the winch will have to tear on the way home.
func test_roots_on_the_cable_cost_winch_time_ahead() -> void:
	assert_int(MineStrand.tear_ticks(MineStrand.ROOT_TICKS - 1)).is_equal(0)
	assert_int(MineStrand.tear_ticks(MineStrand.ROOT_TICKS)).is_equal(MineStrand.TEAR_TICKS)
	var sim: MineSim = _sim(CableTable.ROOT)
	_stairs(sim, 3)
	_wait(sim, MineStrand.ROOT_TICKS + 12)
	assert_int(sim.strand.tear_ahead()).is_equal(sim.strand.rooted() * MineStrand.TEAR_TICKS)
	assert_int(sim.strand.tear_ahead()).is_greater(0)
