class_name Loose
extends RefCounted
## Reads values out of a save or an answer whose types nobody promises: the wrong type gives
## the empty value instead of an error.


static func dict(value: Variant) -> Dictionary:
	if value is Dictionary:
		var result: Dictionary = value
		return result
	return {}


static func number(value: Variant) -> float:
	if value is int or value is float:
		var result: float = value
		return result
	return 0.0


## JSON knows only floats, so whole numbers come back as 3.0.
static func whole(value: Variant) -> int:
	return roundi(number(value))


## Two whole numbers, none of them under zero.
static func pair(value: Variant) -> Vector2i:
	if value is Array:
		var list: Array = value
		if list.size() == 2:
			return Vector2i(maxi(whole(list[0]), 0), maxi(whole(list[1]), 0))
	return Vector2i.ZERO


static func list(value: Variant) -> Array:
	if value is Array:
		var result: Array = value
		return result
	return []


## A cell saved as two numbers, the fallback for anything else.
static func cell(value: Variant, fallback: Vector2i) -> Vector2i:
	var row: Array = list(value)
	if row.size() < 2:
		return fallback
	return Vector2i(whole(row[0]), whole(row[1]))


## Whole numbers from 0 up to below most, each one once.
static func numbers(value: Variant, most: int) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for each: Variant in list(value):
		var number_at: int = whole(each)
		if number_at >= 0 and number_at < most and not found.has(number_at):
			found.append(number_at)
	return found


## So many amounts, none of them below 0: 0 for every one that is missing.
static func amounts(value: Variant, many: int) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for each: Variant in list(value):
		if found.size() < many:
			found.append(maxi(whole(each), 0))
	found.resize(many)
	return found
