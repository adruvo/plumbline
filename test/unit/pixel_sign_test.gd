extends GdUnitTestSuite
## The arrows and the other painted signs: closed, alike on both sides, one drawing for four ways.


func _solid(image: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
		return false
	var color: Color = image.get_pixel(x, y)
	return color.a > 0.5 and color.v > 0.5


## Every painted pixel has its twin on the other side of the middle line.
func _is_even(image: Image) -> bool:
	for y: int in image.get_height():
		for x: int in image.get_width():
			if _solid(image, x, y) != _solid(image, x, image.get_height() - 1 - y):
				return false
	return true


## No painted pixel touches the open: a dark one lies between.
func _is_edged(image: Image) -> bool:
	for y: int in image.get_height():
		for x: int in image.get_width():
			if not _solid(image, x, y):
				continue
			for off: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var at: Vector2i = Vector2i(x, y) + off
				if not Rect2i(Vector2i.ZERO, image.get_size()).has_point(at):
					return false
				if image.get_pixelv(at).a < 0.5:
					return false
	return true


func _row(image: Image, x: int) -> int:
	var many: int = 0
	for y: int in image.get_height():
		many += 1 if _solid(image, x, y) else 0
	return many


func test_the_head_of_an_arrow_closes_to_one_pixel() -> void:
	for head: int in [PixelSign.HEAD, PixelSign.SMALL]:
		for long: int in [0, 3, 6, 21]:
			var image: Image = PixelSign.arrow_image(long, head)
			assert_bool(_is_even(image)).is_true()
			assert_bool(_is_edged(image)).is_true()
			# The head begins right where the shaft ends and loses one pixel on each side a step.
			for step: int in head + 1:
				assert_int(_row(image, long + 1 + step)).is_equal((head - step) * 2 + 1)
			for x: int in range(1, long + 1):
				assert_int(_row(image, x)).is_equal(3 if head == PixelSign.HEAD else 1)


func test_the_wings_meet_in_a_point() -> void:
	var image: Image = PixelSign.wings_image()
	assert_bool(_is_even(image)).is_true()
	assert_bool(_is_edged(image)).is_true()
	for y: int in range(1, image.get_height() - 1):
		var many: int = 0
		for x: int in image.get_width():
			many += 1 if _solid(image, x, y) else 0
		assert_int(many).is_equal(3)


func test_the_four_ways_are_one_drawing() -> void:
	var right: Image = PixelSign.arrow_image(7)
	var size: Vector2i = right.get_size()
	for way: PixelSign.Way in [PixelSign.Way.DOWN, PixelSign.Way.LEFT, PixelSign.Way.UP]:
		var other: Image = PixelSign.arrow_image(7, PixelSign.HEAD, way)
		for y: int in size.y:
			for x: int in size.x:
				var at: Vector2i = Vector2i(x, y)
				if way == PixelSign.Way.LEFT:
					at.x = size.x - 1 - x
				elif way == PixelSign.Way.DOWN:
					at = Vector2i(size.y - 1 - y, x)
				else:
					at = Vector2i(size.y - 1 - y, size.x - 1 - x)
				assert_that(other.get_pixelv(at)).is_equal(right.get_pixel(x, y))


func test_a_ring_is_round_and_fills_up() -> void:
	var full: Image = PixelSign.ring_image(23, PixelSign.STEPS)
	assert_bool(_is_even(full)).is_true()
	assert_bool(_is_edged(full)).is_true()
	var was: int = -1
	for step: int in [0, 12, 24, 36, PixelSign.STEPS]:
		var image: Image = PixelSign.ring_image(23, step)
		var many: int = 0
		for x: int in image.get_width():
			many += _row(image, x)
		assert_int(many).is_greater(was)
		was = many


func test_a_sign_lies_on_the_grid_of_the_pixels() -> void:
	var spot: Vector2 = PixelSign.snapped_to(Vector2(33.3, 71.9)) / PixelSign.ART
	assert_bool(spot.is_equal_approx(spot.round())).is_true()
