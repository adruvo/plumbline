extends GdUnitTestSuite
## The pictures and materials of the mine and of the menus: all of them can be painted, no two
## icons are the same, the effects keep to their buffers and to the comfort settings.


func after_test() -> void:
	Juice.reduced_motion = false
	Juice.fewer_flashes = false


func test_every_relic_cable_and_part_has_its_own_picture() -> void:
	assert_int(Emblem.RELICS.size()).is_equal(RelicTable.COUNT)
	assert_int(Emblem.CABLES.size()).is_equal(CableTable.COUNT)
	var pictures: Array[ImageTexture] = [Emblem.book()]
	for relic: int in RelicTable.COUNT:
		pictures.append(Emblem.relic(relic))
	for cable: int in CableTable.COUNT:
		pictures.append(Emblem.cable(cable))
	for id: StringName in UpgradeTable.IDS:
		pictures.append(Emblem.part(id))
	var seen: Dictionary[int, bool] = {}
	for picture: ImageTexture in pictures:
		var image: Image = picture.get_image()
		var filled: int = 0
		for y: int in image.get_height():
			for x: int in image.get_width():
				filled += 1 if image.get_pixel(x, y).a > 0.5 else 0
		# Enough of it to be seen, and never a full square.
		assert_int(filled).is_between(110, 660)
		seen[hash(image.get_data())] = true
	assert_int(seen.size()).is_equal(pictures.size())


func test_an_emblem_is_drawn_in_hard_pixels_and_can_be_enlarged() -> void:
	var emblem: Emblem = auto_free(Emblem.create(Emblem.relic(RelicTable.BELL), 60.0))
	assert_int(emblem.texture_filter).is_equal(CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_object(emblem.custom_minimum_size).is_equal(Vector2(60.0, 60.0))
	var large: ImageTexture = Emblem.enlarged(Emblem.relic(RelicTable.BELL), 2)
	assert_int(large.get_width()).is_equal((Emblem.GRID + 2) * 2)


func test_every_material_has_a_picture_and_ink_can_be_read_on_paper() -> void:
	for kind: MaterialBox.Kind in MaterialBox.Kind.values():
		var side: int = MaterialBox.SIDE * MaterialBox.PIXEL
		assert_int(MaterialBox.picture_of(kind).get_width()).is_equal(side)
		assert_int(MaterialBox.edge(kind) * 2).is_less(MaterialBox.SIDE)
	for ink: Color in [MaterialBox.INK, MaterialBox.INK_RED, MaterialBox.INK_GREEN]:
		assert_float(_contrast(ink, MaterialBox.PAPER)).is_greater(4.5)
		assert_float(_contrast(ink, MaterialBox.NOTE)).is_greater(4.5)
	assert_float(_contrast(Palette.TEXT, MaterialBox.WOOD[1])).is_greater(7.0)


func _contrast(a: Color, b: Color) -> float:
	var bright: float = a.srgb_to_linear().get_luminance()
	var dark: float = b.srgb_to_linear().get_luminance()
	return (maxf(bright, dark) + 0.05) / (minf(bright, dark) + 0.05)


func test_the_painter_of_the_pages_runs_once_and_is_waited_for() -> void:
	UiArt.prepare(func() -> void: pass)
	UiArt.finish()
	UiArt.finish()
	assert_object(MaterialBox.picture_of(MaterialBox.Kind.PLANK)).is_not_null()


func test_debris_stays_in_its_buffers_and_settles_on_rock() -> void:
	var debris: MineDebris = auto_free(MineDebris.new())
	debris.shatter(Vector2.ZERO, Tiles.STONE, MineDebris.MAX_SHARDS * 2, Vector2.RIGHT, 6.0, 80.0)
	debris.sparks(Vector2.ZERO, MineDebris.MAX_SPARKS * 2, Vector2.ZERO, Color.WHITE)
	debris.dust(Vector2.ZERO, MineDebris.MAX_CLOUDS * 2, Color.WHITE, Vector2.UP, 4.0)
	var most: int = MineDebris.MAX_SHARDS + MineDebris.MAX_SPARKS + MineDebris.MAX_CLOUDS
	assert_int(debris.alive_count()).is_equal(most)
	for tick: int in 180:
		debris._process(1.0 / 60.0)
	assert_int(debris.alive_count()).is_equal(0)


func test_nothing_breaks_off_from_air_and_less_with_reduced_motion() -> void:
	var debris: MineDebris = auto_free(MineDebris.new())
	debris.shatter(Vector2.ZERO, Tiles.EMPTY, 9, Vector2.ZERO, 6.0, 80.0)
	assert_int(debris.alive_count()).is_equal(0)
	Juice.reduced_motion = true
	debris.shatter(Vector2.ZERO, Tiles.STONE, 10, Vector2.ZERO, 6.0, 80.0)
	assert_int(debris.alive_count()).is_equal(4)


func test_the_lamp_dims_with_the_air_and_only_stutters_when_flashes_are_allowed() -> void:
	assert_float(GameMood.lamp_power(0.0, 3.0, false)).is_equal(1.0)
	assert_float(GameMood.lamp_power(1.0, 3.0, true)).is_equal(0.5)
	var lowest: float = 1.0
	for step: int in 400:
		var clock: float = float(step) * 0.05
		assert_float(GameMood.lamp_power(0.8, clock, true)).is_equal_approx(0.6, 0.001)
		lowest = minf(lowest, GameMood.lamp_power(0.8, clock, false))
	assert_float(lowest).is_less(0.4)


func test_lava_moves_and_rests_with_reduced_motion() -> void:
	assert_object(LavaArt.frame(0.0, 0)).is_not_same(LavaArt.frame(0.5, 0))
	Juice.reduced_motion = true
	assert_object(LavaArt.frame(0.0, 0)).is_same(LavaArt.frame(0.5, 0))


func test_boulders_are_facets_and_not_a_smooth_ball() -> void:
	var atlas: TileAtlas = TileAtlas.new()
	BoulderArt.gem(
		atlas,
		Tiles.BOULDER * TileAtlas.VARIANTS + 1,
		["202020", "808080", "c0c0c0", "f0f0f0"],
		Vector2i(4, 4),
		2
	)
	var cell: Rect2i = Rect2i(TileAtlas.region(Tiles.BOULDER * TileAtlas.VARIANTS))
	var tile: Image = atlas.color_image.get_region(cell)
	var tones: Dictionary[Color, bool] = {}
	for y: int in tile.get_height():
		for x: int in tile.get_width():
			tones[tile.get_pixel(x, y)] = true
	# Flat faces of a few tones: a smooth ball had hundreds.
	assert_int(tones.size()).is_between(5, 48)
	assert_float(RockShader.role_of(Tiles.BOULDER)).is_equal(RockShader.FEATURE)


func test_the_door_shuts_and_opens() -> void:
	var doors: LiftDoors = auto_free(LiftDoors.new())
	assert_bool(doors.visible).is_false()
	doors.closed = 0.5
	assert_bool(doors.visible).is_true()
	doors.closed = 0.0
	assert_bool(doors.visible).is_false()


func test_the_results_show_how_it_ended() -> void:
	var loss: EndPicture.Scene = RunEndScreen.picture_of(RunEndScreen.Mode.LOSS)
	var win: EndPicture.Scene = RunEndScreen.picture_of(RunEndScreen.Mode.WIN)
	assert_int(loss).is_equal(EndPicture.Scene.FALLEN)
	assert_int(win).is_equal(EndPicture.Scene.HEART)
	var daily: EndPicture.Scene = RunEndScreen.picture_of(RunEndScreen.Mode.DAILY)
	assert_int(daily).is_equal(EndPicture.Scene.HOME)


func test_the_workshop_shows_the_part_that_is_looked_at() -> void:
	var room: WorkshopView = auto_free(WorkshopView.new())
	room.show_part(UpgradeTable.TANK)
	assert_str(room.shown_part()).is_equal(UpgradeTable.TANK)
	room.fit(UpgradeTable.BAG)
	assert_str(room.shown_part()).is_equal(UpgradeTable.BAG)


func test_the_post_of_the_menu_reaches_around_what_is_visible() -> void:
	var post: MenuPost = auto_free(MenuPost.new())
	add_child(post)
	var shown: Control = auto_free(Control.new())
	var hidden: Control = auto_free(Control.new())
	add_child(shown)
	add_child(hidden)
	shown.position = Vector2(10.0, 20.0)
	shown.size = Vector2(100.0, 30.0)
	hidden.size = Vector2(900.0, 900.0)
	hidden.visible = false
	var parts: Array[Control] = [shown, hidden]
	assert_object(post.reach_of(parts)).is_equal(Rect2(10.0, 20.0, 100.0, 30.0))


func test_simple_effects_throw_no_debris() -> void:
	var debris: MineDebris = auto_free(MineDebris.new())
	Settings.set_simple_effects(true)
	debris.shatter(Vector2(40, 40), Tiles.DIRT, 6, Vector2.UP, 1.0, 60.0)
	debris.dust(Vector2(40, 40), 3, Color.WHITE, Vector2.UP, 6.0)
	assert_int(debris.alive_count()).is_equal(0)
	Settings.set_simple_effects(false)
	assert_bool(Juice.simple_effects).is_false()
	debris.shatter(Vector2(40, 40), Tiles.DIRT, 6, Vector2.UP, 1.0, 60.0)
	assert_int(debris.alive_count()).is_equal(6)
