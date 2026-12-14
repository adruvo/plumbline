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
