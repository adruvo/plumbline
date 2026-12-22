extends GdUnitTestSuite
## The picture of a sale: every kind of ore has its share of the pieces that fly.


func test_a_small_load_flies_piece_by_piece() -> void:
	var colors: Array[Color] = SaleShow.colors_of(PackedInt32Array([2, 0, 1]))
	assert_int(colors.size()).is_equal(3)
	assert_int(colors.count(TileAtlas.ore_color(0))).is_equal(2)
	assert_int(colors.count(TileAtlas.ore_color(2))).is_equal(1)


func test_a_full_bag_is_shown_by_a_few_pieces_in_its_own_mix() -> void:
	var colors: Array[Color] = SaleShow.colors_of(PackedInt32Array([30, 10]))
	assert_int(colors.size()).is_equal(SaleShow.MOST)
	(
		assert_bool(colors.count(TileAtlas.ore_color(0)) > 2 * colors.count(TileAtlas.ore_color(1)))
		. is_true()
	)


func test_an_empty_bag_shows_nothing_and_a_full_one_is_short() -> void:
	assert_array(SaleShow.colors_of(PackedInt32Array([0, 0]))).is_empty()
	assert_float(SaleShow.seconds(0)).is_equal(0.0)
	assert_float(SaleShow.seconds(SaleShow.MOST)).is_less(2.0)


func test_the_pieces_are_gone_after_that_time_and_every_coin_lands() -> void:
	var show: SaleShow = auto_free(SaleShow.new())
	var view: MineView = auto_free(MineView.new())
	view.fx = auto_free(MineFx.new())
	show.view = view
	var landed: Array[int] = [0]
	show.landed = func() -> void: landed[0] += 1
	show.start(Vector2.ZERO, Vector2(-80.0, 0.0), SaleShow.colors_of(PackedInt32Array([5])))
	for frame: int in ceili(SaleShow.seconds(5) * 60.0) + 2:
		show.advance(1.0 / 60.0)
	assert_bool(show.is_quiet()).is_true()
	assert_int(landed[0]).is_equal(5)
