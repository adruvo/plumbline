extends GdUnitTestSuite
## What money buys for one mine: OutfitTable, OutfitRules and OutfitScreen.


func _many(sim: MineSim, key: String) -> int:
	var many: int = sim.tally.get(key, 0)
	return many


func _mine(nature: int, profile: Profile) -> MineSim:
	profile.hearts = maxi(profile.hearts, 1)
	var sim: MineSim = MineSim.new(4, profile.levels, MineWorld.generate_career(4, nature))
	GreatWinch.open(profile, sim)
	return sim


func test_every_piece_has_its_words_and_a_price_that_grows() -> void:
	for piece: int in OutfitTable.COUNT:
		assert_bool(OutfitTable.is_valid(piece)).is_true()
		assert_str(tr(OutfitTable.name_key(piece))).is_not_equal(OutfitTable.name_key(piece))
		assert_str(tr(OutfitTable.text_key(piece))).is_not_equal(OutfitTable.text_key(piece))
		assert_int(OutfitTable.price(piece, 4)).is_greater(OutfitTable.price(piece, 1))
	assert_bool(OutfitTable.is_valid(OutfitTable.COUNT)).is_false()


func test_it_is_sold_before_the_first_step_into_a_mine_after_the_first_heart() -> void:
	var profile: Profile = Profile.new()
	profile.money = 20000
	assert_bool(OutfitRules.is_offered(_mine(NatureTable.PLAIN, profile))).is_false()
	var sim: MineSim = _mine(NatureTable.HOLLOW, profile)
	assert_bool(OutfitRules.is_offered(sim)).is_true()
	var price: int = OutfitRules.price(sim, OutfitTable.LAMPS)
	assert_bool(OutfitRules.buy(sim, profile, OutfitTable.LAMPS)).is_true()
	assert_int(profile.money).is_equal(20000 - price)
	assert_bool(OutfitRules.buy(sim, profile, OutfitTable.LAMPS)).is_false()
	profile.money = 0
	assert_bool(OutfitRules.can_buy(sim, profile, OutfitTable.LINE)).is_false()
	sim.step(Vector2i.ZERO, false, false, false)
	assert_bool(OutfitRules.is_offered(sim)).is_false()


func test_the_second_line_holds_once() -> void:
	var profile: Profile = Profile.new()
	profile.money = 20000
	var sim: MineSim = _mine(NatureTable.HOLLOW, profile)
	assert_bool(OutfitRules.holds(sim)).is_false()
	OutfitRules.buy(sim, profile, OutfitTable.LINE)
	sim.begin_at_station(1)
	sim.cell += Vector2i(0, 1)
	sim.cut_cable(sim.cell)
	assert_bool(sim.cable_cut).is_false()
	sim.cut_cable(sim.cell)
	assert_bool(sim.cable_cut).is_true()


func test_the_crew_the_digger_and_the_guide_do_what_they_are_paid_for() -> void:
	var profile: Profile = Profile.new()
	profile.money = 40000
	var sim: MineSim = _mine(NatureTable.HOLLOW, profile)
	var inside: Vector2i = sim.journey.area(2).get_center()
	assert_bool(sim.light.is_explored(inside.x, inside.y)).is_false()
	assert_int(Journey.eased(sim, 9)).is_equal(9)
	OutfitRules.buy(sim, profile, OutfitTable.GUIDE)
	assert_int(Journey.eased(sim, 9)).is_equal(8)
	OutfitRules.buy(sim, profile, OutfitTable.DIGGER)
	var under: int = MineHalls.base_end(MineWorld.STATIONS[0]) + 4
	assert_bool(sim.world.is_solid(MineWorld.SHAFT_X, under)).is_false()
	OutfitRules.buy(sim, profile, OutfitTable.LAMPS)
	assert_int(_many(sim, OutfitTable.tally(OutfitTable.LAMPS))).is_equal(1)


func test_a_mine_without_places_needs_no_guide() -> void:
	var profile: Profile = Profile.new()
	profile.money = 40000
	var sim: MineSim = _mine(NatureTable.BURNING, profile)
	assert_bool(OutfitRules.is_offered(sim)).is_true()
	# A mine out of an older save: every kind of mine has places now.
	sim.journey = Journey.new()
	assert_bool(OutfitRules.sells(sim, OutfitTable.GUIDE)).is_false()
	assert_bool(OutfitRules.buy(sim, profile, OutfitTable.GUIDE)).is_false()


func test_the_page_shows_what_is_packed() -> void:
	var profile: Profile = Profile.new()
	profile.money = 4000
	var page: OutfitScreen = auto_free(OutfitScreen.new())
	page.profile = profile
	page.sim = _mine(NatureTable.HOLLOW, profile)
	add_child(page)
	var asked: Array[int] = []
	page.wanted.connect(asked.append)
	page.card(OutfitTable.GUIDE).pressed.emit()
	assert_array(asked).is_equal([OutfitTable.GUIDE])
	OutfitRules.buy(page.sim, profile, OutfitTable.GUIDE)
	page.refresh()
	var state: Label = page.card(OutfitTable.GUIDE).find_child("State", true, false)
	assert_str(state.text).is_equal(tr("OUTFIT_PACKED"))
	page.refuse(OutfitTable.LINE)
	page.celebrate(OutfitTable.GUIDE)
	var gone: Array[bool] = []
	page.closed.connect(func() -> void: gone.append(true))
	page.close()
	assert_int(gone.size()).is_equal(1)
