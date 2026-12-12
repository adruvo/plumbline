class_name SaveProfile
extends RefCounted
## Typed access to the "profile" part of the save data, so views never touch raw keys.


static func best_score(data: Dictionary) -> int:
	return _value(data, "best_score")


static func runs(data: Dictionary) -> int:
	return _value(data, "runs")


static func pickups(data: Dictionary) -> int:
	return _value(data, "pickups")


## Records a finished run. Returns true when it is a new best score.
static func record_run(data: Dictionary, score: int, run_pickups: int) -> bool:
	var profile: Dictionary = _profile(data)
	var is_best: bool = score > _value(data, "best_score")
	if is_best:
		profile["best_score"] = score
	profile["runs"] = _value(data, "runs") + 1
	profile["pickups"] = _value(data, "pickups") + maxi(run_pickups, 0)
	data["profile"] = profile
	return is_best


static func _profile(data: Dictionary) -> Dictionary:
	var raw: Variant = data.get("profile")
	if raw is Dictionary:
		var profile: Dictionary = raw
		return profile
	return {}


static func _value(data: Dictionary, key: String) -> int:
	var raw: Variant = _profile(data).get(key, 0)
	if raw is int or raw is float:
		var number: float = raw
		return int(number)
	return 0
