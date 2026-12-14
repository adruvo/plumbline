class_name GoalRules
extends RefCounted
## What is worth wanting right now, for the goal panel of the HUD. Something the purse and
## the bag already pay for comes first, then the nearest thing to save for, then a cable,
## and for a miner who owns everything the next depth. Never something long affordable
## dressed up as a goal.

enum Kind { BUY, SAVE, CABLE, DEPTH, HEART }

var kind: Kind = Kind.SAVE
## Upgrade line for BUY and SAVE.
var upgrade: StringName = &""
## Cable type for CABLE.
var cable: int = -1
## More things the money would also pay for, one at a time.
var more: int = 0
var have: int = 0
var need: int = 1


## bag is the value of the ore that is on its way up.
static func next(profile: Profile, bag: int, depth: int, full_game: bool = true) -> GoalRules:
	var goal: GoalRules = GoalRules.new()
	goal.have = profile.money + bag
	var dearest: int = -1
	var nearest: int = -1
	for id: StringName in UpgradeTable.IDS:
		var price: int = profile.next_cost(id)
		if price < 0:
			continue
		if price <= goal.have:
			goal.more += 1
			if price > dearest:
				dearest = price
				goal.kind = Kind.BUY
				goal.upgrade = id
				goal.need = price
		elif dearest < 0 and (nearest < 0 or price < nearest):
			nearest = price
			goal.upgrade = id
			goal.need = price
	if dearest >= 0:
		goal.more -= 1
		return goal
	if nearest >= 0:
		return goal
	for type: int in CableTable.COUNT:
		if not profile.owns_cable(type) and DemoRules.cable_allowed(type, full_game):
			goal.kind = Kind.CABLE
			goal.cable = type
			goal.need = CableTable.PRICE[type]
			return goal
	if profile.best_depth > MineWorld.LAYER5_ROW and profile.hearts == 0 and full_game:
		goal.kind = Kind.HEART
		goal.have = mini(depth, MineWorld.HEART_ROW)
		goal.need = MineWorld.HEART_ROW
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
