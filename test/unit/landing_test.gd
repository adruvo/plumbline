extends GdUnitTestSuite
## Slate Landing and what a common mine borrows from the natures: CareerGenerator, MineRows and the
## winch of MineHalls that waits at the top of the shale.

const X: int = MineWorld.SHAFT_X
const SEEDS: int = 24
const SEAM: int = CareerGenerator.SEAM


func _dive(sim: MineSim, row: int) -> void:
	for tick: int in 9000:
		if sim.cell.y >= row and sim.move_left == 0:
			return
		var way: Vector2i = Vector2i.DOWN if sim.cell.y < row else Vector2i.ZERO
		var below: Vector2i = sim.cell + way
		if sim.world.is_solid(below.x, below.y):
			sim.world.set_tile(below.x, below.y, Tiles.EMPTY)
		sim.air = float(sim.gear.air_ticks)
		sim.step(way, false, false, false)


func test_every_mine_of_a_career_has_an_open_landing() -> void:
	for world_seed: int in SEEDS:
		var world: MineWorld = MineWorld.generate_career(world_seed, NatureTable.PLAIN)
		assert_bool(world.has_landing).is_true()
		var area: Rect2i = MineRows.LANDING_AREA
		for y: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				assert_bool(world.is_solid(x, y)).is_false()
				assert_bool(world.water.has(MineWorld.index(x, y))).is_false()
			assert_bool(world.is_solid(area.position.x - 1, y)).is_true()
			assert_bool(world.is_solid(area.end.x, y)).is_true()
		for x: int in range(area.position.x, area.end.x):
			assert_bool(world.is_solid(x, area.end.y)).is_true()
		for room: Vector4i in world.rooms:
			var place: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
			assert_bool(place.intersects(area)).is_false()
	assert_int(MineRows.layer_of(MineWorld.LANDING.y)).is_equal(2)


func test_nobody_loses_a_chest_to_the_landing() -> void:
	for world_seed: int in SEEDS:
		var before: MineWorld = MineWorld.generate_charted(world_seed, NatureTable.DROWNED)
		var after: MineWorld = MineWorld.generate_career(world_seed, NatureTable.DROWNED)
		assert_int(after.count_of(Tiles.RELIC)).is_equal(before.count_of(Tiles.RELIC))


func test_the_cable_of_whoever_walks_in_hangs_there() -> void:
	var world: MineWorld = MineWorld.generate_career(5, NatureTable.PLAIN)
	var sim: MineSim = MineSim.new(5, {"cable": 2, "tank": 3}, world, CableTable.LINE)
	sim.goal_layer = 9
	_dive(sim, 20)
	assert_bool(sim.landing).is_false()
	assert_object(sim.anchor).is_equal(MineSim.ANCHOR)
	sim.cargo[0] = 3
	_dive(sim, MineWorld.LANDING.y)
	assert_bool(sim.landing).is_true()
	assert_object(sim.anchor).is_equal(MineWorld.LANDING)
	assert_bool(sim.at_base()).is_true()
	# Sold down there, and it is a winch like any other from now on.
	assert_int(sim.cargo_count()).is_equal(0)
	assert_int(sim.tally.get("landing", 0)).is_equal(1)
	assert_int(sim.stations).is_equal(0)
	var again: MineSim = MineSnapshot.restore(MineSnapshot.save(sim))
	assert_bool(again.landing).is_true()
	assert_bool(again.world.has_landing).is_true()
	assert_object(again.anchor).is_equal(MineWorld.LANDING)
	_dive(sim, MineWorld.LANDING.y + 12)
	assert_object(MineHalls.winch_at(sim)).is_equal(MineSim.ANCHOR)
	assert_int(int(sim.rope.length())).is_between(11, 13)


## The landing lies on the way to half of what is asked for in the shale.
func test_a_job_under_the_landing_goes_on_through_it() -> void:
	var world: MineWorld = MineWorld.generate_career(5, NatureTable.PLAIN)
	var sim: MineSim = MineSim.new(5, {"cable": 4, "tank": 3}, world, CableTable.LINE)
	sim.goal_layer = 9
	sim.tales.open = true
	var slip: JobSlip = JobSlip.new()
	slip.layer = 2
	slip.spot = Vector2i(X, MineWorld.LANDING.y + 9)
	sim.board.slips.append(slip)
	sim.board.choose(0)
	_dive(sim, MineWorld.LANDING.y)
	assert_object(sim.board.job()).is_same(slip)
	assert_bool(sim.board.built).is_true()
	_dive(sim, slip.spot.y)
	assert_bool(slip.is_done()).is_true()
	for tick: int in 3000:
		if sim.at_base() and sim.move_left == 0:
			break
		sim.step(Vector2i.ZERO, true, false, false)
	assert_int(sim.board.last).is_equal(JobTable.Kind.PLUMB)
	assert_bool(sim.board.last_won).is_true()
	for tick: int in JobTable.COUNT + 1:
		sim.step(Vector2i.ZERO, false, false, false)
	assert_int(sim.board.slips.size()).is_equal(JobTable.SLIPS)


func test_only_a_career_has_one() -> void:
	assert_bool(MineWorld.generate_charted(5).has_landing).is_false()
	var sim: MineSim = MineSim.new(5, {})
	sim.goal_layer = 9
	_dive(sim, MineWorld.LANDING.y)
	assert_object(sim.anchor).is_equal(MineSim.ANCHOR)


## Two mines without a nature are not the same shale any more.
func test_a_common_mine_borrows_two_rules() -> void:
	var ribs: int = 0
	var seams: int = 0
	var lakes: int = 0
	var plates: int = 0
	for world_seed: int in SEEDS:
		var world: MineWorld = MineWorld.generate_career(world_seed, NatureTable.PLAIN)
		var hot: int = 0
		var wet: int = 0
		var hard: int = 0
		for y: int in range(34, 54):
			var plate: int = 0
			for x: int in range(1, MineWorld.WIDTH - 1):
				hot += 1 if world.tile(x, y) == Tiles.HOTROCK else 0
				plate += 1 if world.tile(x, y) == Tiles.BEDROCK else 0
				wet += 1 if world.water.has(MineWorld.index(x, y)) else 0
			hard = maxi(hard, plate)
		ribs += 1 if world.has_rib else 0
		seams += 1 if hot >= SEAM else 0
		lakes += 1 if wet >= 12 else 0
		plates += 1 if hard >= 15 else 0
		assert_bool(world.has_rib or hot >= SEAM).is_true()
	for many: int in [ribs, seams, lakes, plates]:
		assert_int(many).is_greater_equal(SEEDS / 6)
