extends GdUnitTestSuite
## What makes the next mine another one: Chart, NatureTable, NatureGenerator, OrderTable and
## OrderRules, and the two relics of a chest.

const SEEDS: int = 12


func _ways_through(world: MineWorld, first_row: int, bad: Callable) -> int:
	var ways: int = 0
	for x: int in range(1, MineWorld.WIDTH - 1):
		var free: bool = true
		for beside: int in range(x - 1, x + 2):
			for y: int in range(first_row, first_row + 4):
				var found: bool = bad.call(world.tile(beside, y))
				free = free and not found
		ways += 1 if free else 0
	return ways


func test_three_charts_of_three_natures_and_never_the_last_one() -> void:
	for base: int in 60:
		var last: int = base % NatureTable.COUNT
		var charts: Array[Chart] = Chart.offer(base * 31, last)
		assert_int(charts.size()).is_equal(Chart.OFFERED)
		var natures: Dictionary[int, bool] = {}
		var orders: Dictionary[int, bool] = {}
		for chart: Chart in charts:
			assert_int(chart.nature).is_not_equal(last)
			assert_bool(NatureTable.ORDERS[chart.nature].has(chart.order)).is_true()
			natures[chart.nature] = true
			orders[chart.order] = true
		assert_int(natures.size()).is_equal(Chart.OFFERED)
		assert_int(orders.size()).is_equal(Chart.OFFERED)
		var again: Array[Chart] = Chart.offer(base * 31, last)
		assert_int(again[2].world_seed).is_equal(charts[2].world_seed)


func test_charts_open_at_the_magnet_vault_and_stay_until_one_is_dug() -> void:
	var profile: Profile = Profile.new()
	profile.chart_seed = 77
	assert_bool(profile.has_charts()).is_false()
	profile.reach_layer(4)
	assert_bool(profile.has_charts()).is_true()
	var first: int = profile.charts()[0].world_seed
	assert_int(profile.charts()[0].world_seed).is_equal(first)
	profile.record_descent(10, 0, false)
	assert_int(profile.charts()[0].world_seed).is_not_equal(first)


func test_money_buys_three_other_charts() -> void:
	var profile: Profile = Profile.new()
	profile.chart_seed = 12
	assert_bool(profile.redraw_charts()).is_false()
	profile.money = PaidHelp.REDRAW_PRICE + 5
	var before: int = profile.charts()[1].world_seed
	assert_bool(profile.redraw_charts()).is_true()
	assert_int(profile.money).is_equal(5)
	assert_int(profile.charts()[1].world_seed).is_not_equal(before)


func test_orders_and_the_heart_open_the_closed_relics_one_by_one() -> void:
	var profile: Profile = Profile.new()
	assert_array(Array(RelicShelf.open(profile))).is_empty()
	assert_int(RelicShelf.fill_order(profile, RelicTable.BEADS)).is_equal(RelicTable.BEADS)
	profile.hearts = 1
	assert_array(Array(RelicShelf.open(profile))).contains_exactly_in_any_order(
		[RelicTable.PULLEY, RelicTable.WORM, RelicTable.BEADS]
	)
	# One that is open already gives way to the next in the row.
	assert_int(RelicShelf.fill_order(profile, RelicTable.PULLEY)).is_equal(RelicTable.TROLLEY)
	assert_int(profile.orders_done).is_equal(2)
	while not RelicShelf.still_closed(profile).is_empty():
		RelicShelf.fill_order(profile, -1)
	assert_int(RelicShelf.fill_order(profile, -1)).is_equal(-1)


func test_every_chart_opens_a_relic_of_its_own_and_pays_by_its_rock() -> void:
	var closed: PackedInt32Array = RelicTable.closed()
	var charts: Array[Chart] = Chart.offer(77, NatureTable.PLAIN, closed)
	var prizes: Array[int] = []
	for chart: Chart in charts:
		assert_bool(closed.has(chart.relic)).is_true()
		assert_bool(prizes.has(chart.relic)).is_false()
		prizes.append(chart.relic)
	assert_int(Chart.offer(77)[0].relic).is_equal(-1)
	assert_int(Chart.offer(77)[2].world_seed).is_equal(charts[2].world_seed)
	assert_int(OrderTable.pay(0, NatureTable.LIVING)).is_greater(
		OrderTable.pay(0, NatureTable.HOLLOW)
	)


func test_a_chest_holds_two_relics_and_only_open_ones() -> void:
	var taken: Dictionary[int, bool] = {}
	for run: int in 40:
		var sim: MineSim = MineSim.new(run, {}, null)
		sim.relics_open.clear()
		MineItems.open_chest(sim, Vector2i(5, 20))
		assert_int(sim.offer.size()).is_equal(2)
		assert_int(sim.offer[0]).is_not_equal(sim.offer[1])
		var wanted: int = sim.offer[run % 2]
		sim.offer_pick = run % 2
		sim.step(Vector2i.ZERO, false, false, false)
		assert_array(Array(sim.relics)).is_equal([wanted])
		assert_array(Array(sim.offer)).is_empty()
		taken[wanted] = true
	for relic: int in taken:
		assert_int(relic).is_less(RelicTable.FIRST_CLOSED)


func test_every_nature_order_and_relic_has_texts() -> void:
	var keys: Array[String] = []
	for nature: int in NatureTable.COUNT:
		assert_bool(NatureTable.is_valid(nature)).is_true()
		keys.append_array([NatureTable.name_key(nature), NatureTable.text_key(nature)])
	for order: int in OrderTable.COUNT:
		assert_bool(OrderTable.is_valid(order)).is_true()
		keys.append_array([OrderTable.name_key(order), OrderTable.text_key(order)])
		if not OrderTable.counter(order, "cap").is_empty():
			keys.append("ORDER_LIMIT_%s" % OrderTable.id_of(order).to_upper())
	for relic: int in RelicTable.COUNT:
		keys.append_array([RelicTable.name_key(relic), RelicTable.text_key(relic)])
	for key: String in keys:
		assert_str(tr(key)).is_not_equal(key)


func test_an_order_is_done_once_and_lost_for_good() -> void:
	var sim: MineSim = MineSim.new(3, {}, null)
	assert_int(OrderRules.status(sim)).is_equal(OrderRules.Status.NONE)
	sim.order = OrderTable.COLD
	assert_int(OrderRules.status(sim)).is_equal(OrderRules.Status.OPEN)
	assert_vector(OrderRules.progress(sim)).is_equal(Vector2i(0, 2))
	assert_vector(OrderRules.cap(sim)).is_equal(Vector2i(0, 50))
	sim.count("halls", 2)
	sim.ticks = OrderRules.STEP
	OrderRules.update(sim)
	assert_int(OrderRules.status(sim)).is_equal(OrderRules.Status.DONE)
	sim.peak("heat_peak", 90)
	OrderRules.update(sim)
	assert_int(OrderRules.status(sim)).is_equal(OrderRules.Status.DONE)
	var hot: MineSim = MineSim.new(3, {}, null)
	hot.order = OrderTable.COLD
	hot.peak("heat_peak", 51)
	hot.ticks = OrderRules.STEP
	OrderRules.update(hot)
	hot.count("halls", 2)
	OrderRules.update(hot)
	assert_int(OrderRules.status(hot)).is_equal(OrderRules.Status.LOST)


func test_the_same_chart_is_the_same_mine() -> void:
	for nature: int in NatureTable.COUNT:
		var one: MineWorld = MineWorld.generate_charted(8, nature)
		var two: MineWorld = MineWorld.generate_charted(8, nature)
		assert_bool(one.tiles == two.tiles).is_true()
		assert_int(one.nature).is_equal(nature)


func test_every_nature_lets_its_rule_into_the_other_layers() -> void:
	for world_seed: int in SEEDS:
		var plain: MineWorld = MineWorld.generate_charted(world_seed)
		var hollow: MineWorld = (
			NatureGenerator.new(MineWorld.generate(world_seed), NatureTable.HOLLOW).build()
		)
		assert_int(hollow.count_of(Tiles.EMPTY)).is_greater(plain.count_of(Tiles.EMPTY) + 200)
		var drowned: MineWorld = MineWorld.generate_charted(world_seed, NatureTable.DROWNED)
		assert_int(drowned.water.size()).is_greater(plain.water.size() + 150)
		var iron: MineWorld = MineWorld.generate_charted(world_seed, NatureTable.IRON)
		var magnets: int = 0
		for y: int in range(MineWorld.LAYER2_ROW, MineWorld.GATE_ROW):
			for x: int in MineWorld.WIDTH:
				magnets += 1 if iron.tile(x, y) == Tiles.MAGNET else 0
		assert_int(magnets).is_greater(40)


## A hot seam above or below the Kiln has a cool column like the ones in it.
func test_a_burning_mine_keeps_a_cool_way_through_every_seam() -> void:
	for world_seed: int in SEEDS * 2:
		var world: MineWorld = MineWorld.generate_charted(world_seed, NatureTable.BURNING)
		for row: int in NatureGenerator.SEAM_ROWS:
			var ways: int = _ways_through(world, row, Tiles.is_hot)
			assert_int(ways).override_failure_message("%d %d" % [world_seed, row]).is_greater(0)


func test_a_faulted_mine_has_a_gap_in_every_plate() -> void:
	for world_seed: int in SEEDS * 2:
		var world: MineWorld = MineWorld.generate_charted(world_seed, NatureTable.FAULTED)
		for row: int in NatureGenerator.PLATES:
			var open: Array[int] = []
			for x: int in range(1, MineWorld.WIDTH - 1):
				var stone: bool = world.tile(x, row) == Tiles.BEDROCK
				stone = stone or world.tile(x, row + 1) == Tiles.BEDROCK
				if not stone:
					open.append(x)
			(
				assert_int(open.size())
				. override_failure_message("%d %d" % [world_seed, row])
				. is_greater(0)
			)


## In every nature every hall can be reached from the one above it by a full drill.
func test_no_nature_closes_the_way_down() -> void:
	for nature: int in NatureTable.COUNT:
		for world_seed: int in SEEDS:
			var world: MineWorld = MineWorld.generate_charted(world_seed, nature)
			var reached: Dictionary[int, bool] = {}
			var edge: Array[Vector2i] = [Vector2i(MineWorld.SHAFT_X, 0)]
			while not edge.is_empty():
				var cell: Vector2i = edge.pop_back()
				var key: int = MineWorld.index(cell.x, cell.y)
				if reached.has(key):
					continue
				reached[key] = true
				for dir: Vector2i in MineSim.DIRS:
					var next: Vector2i = cell + dir
					if MineWorld.in_grid(next.x, next.y):
						if world.tile(next.x, next.y) != Tiles.BEDROCK:
							edge.append(next)
			for goal: Vector2i in [MineWorld.STATION, MineWorld.HEART_STATION, world.heart]:
				(
					assert_bool(reached.has(MineWorld.index(goal.x, goal.y)))
					. override_failure_message("%d %d %s" % [nature, world_seed, goal])
					. is_true()
				)


func test_the_newer_rooms_are_in_every_mine_of_a_career() -> void:
	var kinds: Dictionary[int, bool] = {}
	for world_seed: int in 30:
		var world: MineWorld = MineWorld.generate_charted(world_seed, world_seed % 7)
		assert_int(world.count_of(Tiles.NEST)).is_between(3, 30)
		for at: int in world.rooms.size():
			var room: Vector4i = world.rooms[at]
			kinds[room.x] = true
			var area: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
			for other: int in at:
				var next: Vector4i = world.rooms[other]
				var beside: Rect2i = Rect2i(Vector2i(next.y, next.z), RoomTable.size(next.x))
				assert_bool(area.intersects(beside)).is_false()
	# All but the rooms of the first trips and of the tales, which are laid out later.
	var wanted: Array = range(RoomTable.KEEPSAKE) + range(RoomTable.SPRING, RoomTable.DRUM + 1)
	assert_array(kinds.keys()).contains_exactly_in_any_order(wanted)


func test_a_lift_below_the_ember_hall_opens_no_shift() -> void:
	var profile: Profile = Profile.new()
	assert_bool(profile.finish_shift(0, 3)).is_false()
	assert_bool(profile.finish_shift(0, 2)).is_false()
	assert_bool(profile.finish_shift(0, 1)).is_true()
	assert_int(profile.shifts_open).is_equal(1)


func test_the_chart_is_drawn_from_the_real_mine() -> void:
	var world: MineWorld = MineWorld.generate_charted(4, NatureTable.BURNING)
	var image: Image = ChartMap.draw_world(world)
	assert_vector(image.get_size()).is_equal(Vector2i(MineWorld.WIDTH, MineWorld.HEIGHT))
	var hot: int = 0
	for y: int in range(30, 58):
		for x: int in MineWorld.WIDTH:
			if _in_a_room(world, Vector2i(x, y)):
				# A dark chamber, whatever stands in it.
				assert_float(image.get_pixel(x, y).r).is_less(0.45)
			elif Tiles.is_hot(world.tile(x, y)):
				hot += 1
				assert_float(image.get_pixel(x, y).r).is_greater(0.8)
	assert_int(hot).is_greater(5)


static func _in_a_room(world: MineWorld, cell: Vector2i) -> bool:
	for room: Vector4i in world.rooms:
		var area: Rect2i = Rect2i(Vector2i(room.y, room.z), RoomTable.size(room.x))
		if area.has_point(cell):
			# Its corners are rounded off.
			var aside: bool = cell.x == area.position.x or cell.x == area.end.x - 1
			var ends: bool = cell.y == area.position.y or cell.y == area.end.y - 1
			return not (aside and ends)
	return false
