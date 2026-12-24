extends GdUnitTestSuite
## The yard over the mine: what stands there for what was earned, the light of every hour, the
## pictures and the people.


func test_an_empty_profile_has_an_empty_yard() -> void:
	var plan: YardPlan = YardPlan.of(Profile.new())
	for id: StringName in YardPlan.things():
		assert_int(plan.amount(id)).is_equal(0)
	assert_bool(plan.has_smith()).is_false()
	assert_bool(plan.has_porter()).is_false()
	assert_int(plan.hens()).is_equal(0)
	# The very first trip starts in the evening under a clear sky.
	assert_float(plan.hour(0)).is_equal(float(YardPlan.DUSK))
	assert_int(plan.weather(0)).is_equal(YardPlan.Weather.CLEAR)


func test_everything_earned_is_seen_in_the_yard() -> void:
	var profile: Profile = Profile.new()
	var before: YardPlan = YardPlan.of(profile)
	for id: StringName in UpgradeTable.IDS:
		profile.levels[String(id)] = UpgradeTable.max_level(id)
	profile.relics_seen = PackedInt32Array(range(RelicTable.COUNT))
	profile.cables_owned = PackedInt32Array(range(CableTable.COUNT))
	profile.hearts = 2
	profile.best_depth = 140
	profile.deepest_layer = 4
	profile.total_sold = YardPlan.TOWN[1]
	profile.record_heart(CableTable.HEMP, 1, NatureTable.PLAIN)
	for id: StringName in HomeTable.IDS:
		profile.home.built[id] = 0
	var after: YardPlan = YardPlan.of(profile)
	# Not one line of the shop, no relic and no heart is left out.
	assert_array(after.grown_since(before)).is_equal(YardPlan.things())
	assert_array(before.grown_since(after)).is_empty()
	assert_int(after.level(UpgradeTable.CABLE)).is_equal(UpgradeTable.max_level(UpgradeTable.CABLE))
	assert_array(Array(after.banners)).is_equal([CableTable.HEMP])
	assert_bool(after.has_smith() and after.has_scholar() and after.has_children()).is_true()


func test_the_town_grows_with_the_ore_that_was_sold() -> void:
	assert_int(YardPlan.town_of(0)).is_equal(0)
	assert_int(YardPlan.town_of(YardPlan.TOWN[0] - 1)).is_equal(0)
	assert_int(YardPlan.town_of(YardPlan.TOWN[0])).is_equal(1)
	assert_int(YardPlan.town_of(99999999)).is_equal(YardPlan.TOWN.size())
	assert_int(TownArt.STEPS).is_equal(YardPlan.TOWN.size() + 1)


func test_reading_the_yard_never_changes_the_profile() -> void:
	var profile: Profile = Profile.new()
	profile.relics_seen = PackedInt32Array([9, 2, 4])
	profile.cables_owned = PackedInt32Array([3, 0])
	var saved: String = JSON.stringify(profile.to_dict())
	var plan: YardPlan = YardPlan.of(profile)
	plan.relics.append(1)
	plan.spools.append(1)
	assert_str(JSON.stringify(profile.to_dict())).is_equal(saved)


func test_the_day_goes_on_with_every_trip_and_never_back() -> void:
	var plan: YardPlan = YardPlan.of(Profile.new())
	for trip: int in 12:
		assert_float(plan.hour(trip + 1)).is_greater(plan.hour(trip))
	# A whole day later the light is the same.
	var evening: SkyHour = SkyHour.at(0.0)
	var next: SkyHour = SkyHour.at(float(YardPlan.HOURS))
	assert_bool(evening.yard.is_equal_approx(next.yard)).is_true()
	assert_float(evening.lamps).is_equal(next.lamps)


func test_every_hour_has_its_own_light() -> void:
	var night: SkyHour = SkyHour.at(float(YardPlan.NIGHT))
	var day: SkyHour = SkyHour.at(float(YardPlan.DAY))
	assert_float(night.yard.get_luminance()).is_less(day.yard.get_luminance())
	assert_float(night.lamps).is_greater(day.lamps)
	assert_float(night.stars).is_greater(day.stars)
	# The evening is the light everything was painted in.
	assert_that(SkyHour.at(0.0).yard).is_equal(Color.WHITE)
	# The morning after the heart goes over any hour.
	var morning: SkyHour = SkyHour.at(float(YardPlan.NIGHT), 1.0)
	assert_bool(morning.yard.is_equal_approx(SkyHour.at(float(YardPlan.DAWN)).yard)).is_true()
	assert_int(morning.sky_to).is_equal(YardPlan.DAWN)
	var gray: SkyHour = SkyHour.at(float(YardPlan.DAY))
	gray.overcast(1.0)
	assert_float(gray.yard.get_luminance()).is_less(day.yard.get_luminance())


func test_the_pictures_of_the_yard_are_painted() -> void:
	YardArt.prepare()
	var art: YardArt = YardArt.shared()
	assert_object(YardArt.shared()).is_same(art)
	assert_int(art.towns.size()).is_equal(TownArt.STEPS)
	assert_int(art.carts.size()).is_equal(YardArt.LOADS)
	# A place in the case for every relic there is.
	assert_int(YardArt.SHELF.x * YardArt.SHELF.y).is_greater_equal(RelicTable.COUNT)
	var toys: Image = art.toys.get_image()
	for relic: int in RelicTable.COUNT:
		var area: Rect2i = Rect2i(relic * YardArt.TOY.x, 0, YardArt.TOY.x, YardArt.TOY.y)
		assert_bool(toys.get_region(area).is_invisible()).is_false()
	for who: FolkArt.Who in FolkArt.LOOKS:
		for pose: FolkArt.Pose in FolkArt.FRAMES:
			assert_object(FolkArt.person(who, pose, 7)).is_not_null()
	for pet: FolkArt.Pet in FolkArt.Pet.values():
		assert_object(FolkArt.pet(pet, 1)).is_not_null()
	assert_object(YardTools.coil()).is_not_null()


func test_people_walk_there_and_back() -> void:
	# x, the way they look, 1 while they walk.
	assert_vector(YardFolk.stroll(0.0, 10.0, 50.0, 4.0, 2.0)).is_equal(Vector3(10.0, 1.0, 1.0))
	assert_vector(YardFolk.stroll(5.0, 10.0, 50.0, 4.0, 2.0)).is_equal(Vector3(50.0, 1.0, 0.0))
	assert_vector(YardFolk.stroll(8.0, 10.0, 50.0, 4.0, 2.0)).is_equal(Vector3(30.0, -1.0, 1.0))
	assert_vector(YardFolk.stroll(11.0, 10.0, 50.0, 4.0, 2.0)).is_equal(Vector3(10.0, -1.0, 0.0))


func test_the_dog_never_stands_on_the_hatch() -> void:
	var folk: YardFolk = auto_free(YardFolk.new())
	add_child(folk)
	for step: int in 900:
		folk.clock = float(step) * 0.03
		# He walks over the shaft and back, and stands still now and then.
		folk.miner = Vector2(sin(floorf(float(step) / 90.0) * 1.7) * 90.0, -14.0)
		var before: float = folk.dog_x()
		folk.advance()
		# On the way over he may run across it, but he does not stay there.
		if absf(folk.dog_x()) < YardFolk.EDGE - 1.0:
			assert_float(folk.dog_x()).is_not_equal(before)
	folk.cheer()
	assert_bool(folk.is_cheering()).is_true()


func test_weather_eases_in_and_out() -> void:
	var weather: YardWeather = auto_free(YardWeather.new())
	weather.turn_to(YardPlan.Weather.RAIN, false)
	assert_float(weather.overcast()).is_equal(0.0)
	for step: int in 60:
		weather.advance(0.1)
	assert_float(weather.overcast()).is_equal(1.0)
	weather.turn_to(YardPlan.Weather.SNOW, true)
	assert_float(weather.snow()).is_equal(1.0)
	weather.turn_to(YardPlan.Weather.CLEAR, false)
	for step: int in 60:
		weather.advance(0.1)
	assert_float(weather.snow()).is_equal(0.0)


func test_a_new_thing_pushes_up_in_the_yard() -> void:
	var yard: YardView = auto_free(YardView.new())
	add_child(yard)
	var profile: Profile = Profile.new()
	yard.show_plan(YardPlan.of(profile), false)
	assert_bool(yard.is_growing()).is_false()
	profile.levels[String(UpgradeTable.BOOTS)] = 1
	yard.show_plan(YardPlan.of(profile), true)
	assert_bool(yard.is_growing()).is_true()
	yard.clock += 2.0
	assert_bool(yard.is_growing()).is_false()
