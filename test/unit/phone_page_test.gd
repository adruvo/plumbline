extends GdUnitTestSuite
## PhonePage: pages fill the safe area of a phone and are drawn larger; desktops keep their centred
## pages and shrink only what does not fit; lists take the height that is left and keep the focused
## row in sight.


func after_test() -> void:
	Mobile.pretend_phone(false)
	SafeArea.forced = Vector4(-1.0, 0.0, 0.0, 0.0)


func _screen() -> Control:
	var screen: Control = auto_free(Control.new())
	screen.size = Vector2(2400.0, 1080.0)
	add_child(screen)
	return screen


func _settle() -> void:
	for frame: int in 3:
		await get_tree().process_frame


func test_a_desktop_keeps_the_centred_page() -> void:
	var screen: Control = _screen()
	var center: Container = PhonePage.frame(screen)
	assert_object(center).is_instanceof(CenterContainer)
	var page: PhonePage = center.get_parent()
	assert_object(page.get_parent()).is_same(screen)
	assert_bool(page.is_in_group(SafeArea.GROUP)).is_true()
	var panel: Control = Control.new()
	panel.custom_minimum_size = Vector2(600.0, 400.0)
	center.add_child(panel)
	await _settle()
	assert_float(page.zoom()).is_equal(1.0)
	assert_vector(panel.get_global_rect().size).is_equal(Vector2(600.0, 400.0))
	# Too much for the screen: all of it is drawn smaller, nothing hangs over the edge.
	panel.custom_minimum_size.y = 1350.0 - 2.0 * PhonePage.AIR
	await _settle()
	assert_float(page.zoom()).is_equal_approx(0.8, 0.001)
	assert_bool(page.get_global_rect().grow(0.5).encloses(panel.get_global_rect())).is_true()
	assert_object(PhonePage.frame(screen, true)).is_instanceof(CenterContainer)
	var scroll: ScrollContainer = auto_free(ScrollContainer.new())
	scroll.custom_minimum_size = Vector2(100.0, 500.0)
	PhonePage.fill(scroll)
	assert_float(scroll.custom_minimum_size.y).is_equal(500.0)
	var button: Button = auto_free(Button.new())
	PhonePage.touch(button)
	assert_float(button.custom_minimum_size.y).is_equal(0.0)


func test_a_phone_draws_a_small_page_at_the_full_zoom() -> void:
	Mobile.pretend_phone(true)
	var screen: Control = _screen()
	var center: Container = PhonePage.frame(screen)
	assert_object(center).is_instanceof(CenterContainer)
	var page: PhonePage = center.get_parent()
	assert_bool(page.is_in_group(SafeArea.GROUP)).is_true()
	var panel: Control = Control.new()
	panel.custom_minimum_size = Vector2(600.0, 400.0)
	center.add_child(panel)
	await _settle()
	assert_float(page.zoom()).is_equal_approx(PhonePage.MAX_ZOOM, 0.001)
	assert_float(center.scale.x).is_equal_approx(PhonePage.MAX_ZOOM, 0.001)
	var inner: Vector2 = page.size / PhonePage.MAX_ZOOM - Vector2(2.0 * PhonePage.SIDE, 0.0)
	assert_vector(center.size).is_equal_approx(inner, Vector2.ONE)
	# The panel lies in the middle of the screen, drawn larger.
	var drawn: Rect2 = panel.get_global_rect()
	assert_float(drawn.size.x).is_equal_approx(600.0 * PhonePage.MAX_ZOOM, 0.5)
	assert_float(drawn.get_center().x).is_equal_approx(page.get_global_rect().get_center().x, 1.0)


func test_a_big_page_is_drawn_only_as_large_as_fits() -> void:
	Mobile.pretend_phone(true)
	var screen: Control = _screen()
	var center: Container = PhonePage.frame(screen)
	var page: PhonePage = center.get_parent()
	var panel: Control = Control.new()
	panel.custom_minimum_size = Vector2(2000.0 - 2.0 * PhonePage.SIDE, 860.0)
	center.add_child(panel)
	await _settle()
	assert_float(page.zoom()).is_equal_approx(1.2, 0.001)
	assert_bool(page.get_global_rect().encloses(panel.get_global_rect())).is_true()


func test_a_list_page_fills_the_phone_and_its_list_takes_the_height() -> void:
	Mobile.pretend_phone(true)
	var screen: Control = _screen()
	var holder: Container = PhonePage.frame(screen, true)
	assert_object(holder).is_instanceof(MarginContainer)
	var page: PhonePage = holder.get_parent()
	var column: VBoxContainer = VBoxContainer.new()
	holder.add_child(column)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, 900.0)
	PhonePage.fill(scroll)
	assert_bool(scroll.follow_focus).is_true()
	column.add_child(scroll)
	var footer: Button = Button.new()
	PhonePage.touch(footer)
	assert_float(footer.custom_minimum_size.y).is_equal(PhonePage.BUTTON_HEIGHT)
	column.add_child(footer)
	var list: VBoxContainer = VBoxContainer.new()
	scroll.add_child(list)
	var rows: Array[Button] = []
	for at: int in 20:
		var row: Button = Button.new()
		row.custom_minimum_size = Vector2(0.0, 90.0)
		list.add_child(row)
		rows.append(row)
	await _settle()
	assert_float(page.zoom()).is_equal_approx(PhonePage.MAX_ZOOM, 0.001)
	assert_float(column.size.y).is_equal_approx(page.room().y - 2.0 * PhonePage.AIR, 1.0)
	assert_float(scroll.size.y).is_greater(page.room().y - 200.0)
	# The last row is scrolled into sight when it takes the focus.
	rows[19].grab_focus()
	await _settle()
	assert_int(scroll.scroll_vertical).is_greater(0)
	assert_bool(scroll.get_global_rect().encloses(rows[19].get_global_rect())).is_true()
	rows[0].grab_focus()
	await _settle()
	assert_int(scroll.scroll_vertical).is_equal(0)
	# A pad or a key gets to every row, also to those out of sight, and the list moves on by no
	# more than a row and its margins.
	for at: int in range(1, 20):
		var below: Control = rows[at - 1].find_valid_focus_neighbor(SIDE_BOTTOM)
		assert_object(below).is_same(rows[at])
		var stood: int = scroll.scroll_vertical
		below.grab_focus()
		await _settle()
		assert_int(scroll.scroll_vertical - stood).is_between(0, 120)
		assert_bool(scroll.get_global_rect().encloses(rows[at].get_global_rect())).is_true()


func test_a_scene_node_moves_into_the_page_in_place() -> void:
	Mobile.pretend_phone(true)
	var screen: Control = _screen()
	var behind: ColorRect = ColorRect.new()
	screen.add_child(behind)
	var content: MarginContainer = MarginContainer.new()
	screen.add_child(content)
	var after: Control = Control.new()
	screen.add_child(after)
	PhonePage.keep(content)
	var page: Node = content.get_parent()
	assert_object(page).is_instanceof(PhonePage)
	assert_int(page.get_index()).is_equal(1)
	assert_int(after.get_index()).is_equal(2)
	await _settle()
	assert_float(content.scale.x).is_equal_approx(PhonePage.MAX_ZOOM, 0.001)


func test_a_desktop_scene_node_shrinks_only_when_it_does_not_fit() -> void:
	var screen: Control = _screen()
	var content: MarginContainer = MarginContainer.new()
	screen.add_child(content)
	PhonePage.keep(content)
	assert_bool(content.get_parent().is_in_group(SafeArea.GROUP)).is_true()
	await _settle()
	assert_float(content.scale.x).is_equal(1.0)
	content.custom_minimum_size.x = 3000.0
	await _settle()
	assert_float(content.scale.x).is_equal_approx(0.8, 0.001)


## Words that wrap have no width before the first layout and ask for a lot of height then; the
## page must still settle at the full zoom.
func test_wrapped_words_do_not_keep_the_page_small() -> void:
	Mobile.pretend_phone(true)
	var screen: Control = _screen()
	var center: Container = PhonePage.frame(screen)
	var page: PhonePage = center.get_parent()
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(760.0, 0.0)
	center.add_child(panel)
	var words: Label = Label.new()
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.text = "Your descent is saved. You can continue it later from the main menu."
	panel.add_child(words)
	await _settle()
	await _settle()
	assert_float(page.zoom()).is_equal_approx(PhonePage.MAX_ZOOM, 0.001)


## On a small phone the words do not fit between the dials and the purse: the plate hangs under
## them, and never over the miner in the middle.
func test_a_narrow_slot_puts_the_banner_beside_the_miner() -> void:
	Mobile.pretend_phone(true)
	var banner: HudBanner = auto_free(HudBanner.new())
	var dials: Control = auto_free(Control.new())
	dials.size = Vector2(1100.0, 100.0)
	add_child(dials)
	banner.left = dials
	banner.size = Vector2(1400.0, 1080.0)
	add_child(banner)
	Juice.reduced_motion = true
	for on_the_left: bool in [true, false]:
		banner.on_the_left = on_the_left
		banner.announce(
			"Two towers", "A plate holds only on the other sign, choose from two", Color.WHITE
		)
		await get_tree().process_frame
		await get_tree().process_frame
		var plate: Rect2 = banner.covers()
		assert_float(plate.position.y).is_greater(100.0)
		var beside: bool = plate.end.x <= 640.0 if on_the_left else plate.position.x >= 760.0
		assert_bool(beside).is_true()
	Juice.reduced_motion = false
