extends GdUnitTestSuite
## Loose: values from a save whose types nobody promises.


func test_the_right_types_come_through() -> void:
	assert_dict(Loose.dict({"a": 1})).is_equal({"a": 1})
	assert_float(Loose.number(2)).is_equal(2.0)
	assert_float(Loose.number(2.5)).is_equal(2.5)
	assert_int(Loose.whole(7.0)).is_equal(7)
	assert_int(Loose.whole(7)).is_equal(7)


func test_everything_else_is_the_empty_value() -> void:
	for value: Variant in [null, "3", [1], true]:
		assert_dict(Loose.dict(value)).is_empty()
		assert_float(Loose.number(value)).is_equal(0.0)
		assert_int(Loose.whole(value)).is_equal(0)
