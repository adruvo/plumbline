class_name GoalRules
extends RefCounted
## What is worth wanting right now, for the goal panel of the HUD: the part ShopAdvice names,
## with the ore in the bag as money, then the heart, a cable, and for a miner who owns
## everything the next depth. Never something long affordable
## dressed up as a goal.

enum Kind { BUY, SAVE, CABLE, DEPTH, HEART }

var kind: Kind = Kind.SAVE
## Upgrade line for BUY and SAVE.
var upgrade: StringName = &""
## Cable type for CABLE.
var cable: int = -1
var have: int = 0
var need: int = 1


## bag is the value of the ore that is on its way up.
static func next(profile: Profile, bag: int, depth: int, full_game: bool = true) -> GoalRules:
	var goal: GoalRules = GoalRules.new()
	goal.have = profile.money + bag
	var advice: ShopAdvice = ShopAdvice.of(profile, goal.have)
	if not advice.id.is_empty():
		goal.kind = Kind.BUY if advice.buy else Kind.SAVE
		goal.upgrade = advice.id
		goal.need = advice.price
		return goal
	if profile.best_depth > MineWorld.LAYER5_ROW and profile.hearts == 0 and full_game:
		goal.kind = Kind.HEART
		goal.have = mini(depth, MineWorld.HEART_ROW)
		goal.need = MineWorld.HEART_ROW
		return goal
	for type: int in CableTable.COUNT:
		if not profile.owns_cable(type) and DemoRules.cable_allowed(type, full_game):
			goal.kind = Kind.CABLE
			goal.cable = type
			goal.need = CableTable.PRICE[type]
			return goal
	goal.kind = Kind.DEPTH
	goal.have = depth
	goal.need = _next_depth(profile.best_depth)
	return goal


## The next hall the miner has not seen, and after the last one a little past his record.
static func _next_depth(best: int) -> int:
	for row: int in [MineWorld.LAYER3_ROW, MineWorld.LAYER4_ROW, MineWorld.LAYER5_ROW]:
		if best <= row:
			return row + 1
	return best + 1


func share() -> float:
	return clampf(float(have) / float(maxi(need, 1)), 0.0, 1.0)
