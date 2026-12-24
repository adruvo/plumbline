extends GdUnitTestSuite
## What can be built in the yard: when it is offered, what it costs, that it grows and is kept,
## and that nothing of it reaches the mine.


func _rich(layer: int = 5) -> Profile:
	var profile: Profile = Profile.new()
	profile.deepest_layer = layer
	profile.money = 100000
	return profile


func test_every_thing_has_a_price_a_layer_and_words() -> void:
	var last: int = 0
	for id: StringName in HomeTable.IDS:
		assert_int(HomeTable.price(id)).is_greater(last)
		last = HomeTable.price(id)
		assert_int(HomeTable.LAYERS[id]).is_between(2, 5)
		for key: String in [HomeTable.name_key(id), HomeTable.text_key(id)]:
			assert_str(tr(key)).is_not_equal(key)
	assert_bool(HomeTable.is_valid(&"cable")).is_false()


func test_the_yard_is_for_sale_once_the_first_parts_are_bought() -> void:
	var fresh: Profile = _rich(1)
	assert_bool(Homestead.is_open(fresh)).is_false()
	assert_bool(Homestead.buy(fresh, HomeTable.FIRE)).is_false()
	assert_int(fresh.money).is_equal(100000)
	assert_bool(Homestead.is_open(_rich(2))).is_true()
	assert_bool(Homestead.can_buy(_rich(2), HomeTable.BALLOON)).is_false()


func test_buying_takes_the_money_once_and_changes_nothing_in_the_mine() -> void:
	var profile: Profile = _rich()
	var levels: String = JSON.stringify(profile.levels)
	for id: StringName in HomeTable.IDS:
		assert_that(Homestead.next_wish(profile)).is_equal(id)
		var before: int = profile.money
		assert_bool(Homestead.buy(profile, id)).is_true()
		assert_int(before - profile.money).is_equal(HomeTable.price(id))
		assert_bool(Homestead.buy(profile, id)).is_false()
	assert_that(Homestead.next_wish(profile)).is_equal(&"")
	assert_str(JSON.stringify(profile.levels)).is_equal(levels)
	profile = _rich()
	profile.money = HomeTable.price(HomeTable.FIRE) - 1
	assert_bool(Homestead.buy(profile, HomeTable.FIRE)).is_false()


func test_the_roof_changes_its_color_for_free() -> void:
	var profile: Profile = _rich()
	assert_bool(profile.home.repaint()).is_false()
	Homestead.buy(profile, HomeTable.PAINT)
	assert_int(profile.home.roof).is_equal(1)
	var money: int = profile.money
	var seen: Array[int] = []
	for turn: int in HomeTable.ROOFS:
		assert_bool(profile.home.repaint()).is_true()
		seen.append(profile.home.roof)
	seen.sort()
	assert_array(seen).is_equal(range(HomeTable.ROOFS))
	assert_int(profile.money).is_equal(money)


func test_the_garden_grows_with_every_trip() -> void:
	var profile: Profile = _rich()
	Homestead.buy(profile, HomeTable.GARDEN)
	assert_int(HomeTable.stage(profile.home.trips(HomeTable.GARDEN))).is_equal(0)
	TripLog.note(profile, MineSim.new(1))
	assert_int(profile.home.trips(HomeTable.GARDEN)).is_equal(1)
	assert_int(HomeTable.stage(1)).is_equal(1)
	assert_int(HomeTable.stage(9999)).is_equal(HomeTable.GROWS.size())


func test_it_is_saved_and_an_old_save_has_none_of_it() -> void:
	var profile: Profile = _rich()
	Homestead.buy(profile, HomeTable.PAINT)
	Homestead.buy(profile, HomeTable.MILL)
	profile.home.roof = 3
	profile.home.trip_over()
	var text: String = JSON.stringify(profile.to_dict())
	var again: Profile = Profile.from_dict(Loose.dict(JSON.parse_string(text)))
	assert_dict(again.home.built).is_equal(profile.home.built)
	assert_int(again.home.roof).is_equal(3)
	var old: Dictionary = profile.to_dict()
	old.erase("home")
	assert_dict(Profile.from_dict(old).home.built).is_empty()
	# Nonsense in the file is dropped.
	var bad: Homestead = Homestead.from_dict({"built": {"fire": -4, "castle": 2}, "roof": 77})
	assert_dict(bad.built).is_equal({HomeTable.FIRE: 0})
	assert_int(bad.roof).is_equal(0)


func test_the_yard_shows_the_house_the_things_the_trophies_and_the_guests() -> void:
	var profile: Profile = Profile.new()
	assert_int(YardPlan.of(profile).care()).is_equal(0)
	for step: int in 3:
		profile.total_sold = YardPlan.TOWN[step]
		assert_int(YardPlan.of(profile).care()).is_equal(step + 1)
	profile = _rich()
	Homestead.buy(profile, HomeTable.PAINT)
	profile.tales_known = PackedInt32Array(
		[TaleTable.Tale.MOLE, TaleTable.Tale.WARDEN, TaleTable.Tale.HERMIT]
	)
	var plan: YardPlan = YardPlan.of(profile)
	assert_bool(plan.has_home(HomeTable.PAINT)).is_true()
	# Nobody paints a roof with holes in it.
	assert_int(plan.care()).is_equal(2)
	assert_array(Array(plan.hunters)).is_equal([0, 4])
	assert_bool(plan.has_guest(TaleTable.Tale.HERMIT)).is_true()
	assert_bool(plan.has_guest(TaleTable.Tale.STOKER)).is_false()
	assert_array(plan.grown_since(YardPlan.new())).contains([HomeTable.PAINT])


func test_every_picture_of_it_is_painted() -> void:
	var house: HouseArt = YardArt.shared().house
	var homes: HomeArt = YardArt.shared().homes
	assert_int(house.roofs.size()).is_equal(HomeTable.ROOFS)
	assert_int(house.trims.size()).is_equal(HomeTable.ROOFS)
	assert_int(house.attics.size()).is_equal(HomeTable.ROOFS)
	assert_int(homes.plaques.size()).is_equal(5)
	for crop: Array in homes.beds:
		assert_int(crop.size()).is_equal(HomeTable.GROWS.size() + 1)
	# The worn roof has holes: less of it is red than of a whole one.
	(
		assert_bool(house.worn_roof.get_image().get_data() == house.roofs[0].get_image().get_data())
		. is_false()
	)


func test_the_painter_draws_a_full_and_an_empty_yard() -> void:
	var view: SurfaceView = auto_free(SurfaceView.new())
	add_child(view)
	# The mine hangs the weather over everything; here nobody does.
	view.add_child(view.weather)
	var profile: Profile = _rich()
	profile.total_sold = 99999
	profile.tales_known = PackedInt32Array(range(TaleTable.COUNT))
	profile.levels = {"drill": 3, "winch": 3}
	for full: bool in [false, true]:
		if full:
			for id: StringName in HomeTable.IDS:
				Homestead.buy(profile, id)
		view.show_plan(YardPlan.of(profile if full else Profile.new()), 3, false)
		for weather: int in YardPlan.Weather.size():
			for hour: int in YardPlan.HOURS:
				view.set_hour(float(hour))
				view.set_weather(weather as YardPlan.Weather)
				view.clock += 0.4
				view.advance(0.016, SurfaceView.MOUTH)
				await get_tree().process_frame
	assert_object(view.homes).is_instanceof(HomePainter)


func test_a_card_shows_each_thing() -> void:
	for id: StringName in HomeTable.IDS:
		var picture: HomePicture = auto_free(HomePicture.create(id, 100.0))
		picture.size = Vector2(300.0, 100.0)
		add_child(picture)
		picture.roof = 2
		await get_tree().process_frame
		assert_that(picture.id).is_equal(id)
