class_name AchievementRules
extends RefCounted
## Who has earned which achievement. Most come from the profile, so a save from before the
## achievements earns what it already did at the first look. A few are about one mine and
## read its counters. Static: the game asks at checkpoints and keeps what is new.


## Achievements met now and not yet in the profile, in the order of AchievementTable.IDS.
static func earned(profile: Profile, sim: MineSim = null) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for id: String in AchievementTable.IDS:
		if profile.feats.has(id):
			continue
		if is_met(id, profile) or (sim != null and is_met_in(id, sim)):
			result.append(id)
	return result


## Writes what is new into the profile. Returns the ids that were new.
static func grant(profile: Profile, sim: MineSim = null) -> PackedStringArray:
	var fresh: PackedStringArray = earned(profile, sim)
	for id: String in fresh:
		profile.feats.append(id)
	return fresh


## True when the profile alone shows the achievement.
static func is_met(id: String, profile: Profile) -> bool:
	match id:
		AchievementTable.FIRST_SALE:
			return profile.total_sold > 0
		AchievementTable.LAYER_2:
			return profile.deepest_layer >= 2
		AchievementTable.EMBER_HALL:
			return profile.deepest_layer >= 3
		AchievementTable.IRON_HALL:
			return profile.deepest_layer >= 4
		AchievementTable.LIVING_HALL:
			return profile.deepest_layer >= 5
		AchievementTable.HEART:
			return profile.hearts > 0
		AchievementTable.SHIFT_2:
			return AchievementRules.cables_with_heart(profile, 2) > 0
		AchievementTable.SHIFT_4:
			return AchievementRules.cables_with_heart(profile, 4) > 0
		AchievementTable.SHIFT_8:
			return AchievementRules.cables_with_heart(profile, ShiftTable.LAST) > 0
		AchievementTable.CABLES_OWNED:
			return profile.cables_owned.size() >= CableTable.COUNT
		AchievementTable.CABLE_HEARTS:
			return AchievementRules.cables_with_heart(profile) >= CableTable.COUNT
		AchievementTable.CABLE_VETERAN:
			var veterans: int = AchievementRules.cables_with_heart(
				profile, AchievementTable.CABLE_VETERAN_SHIFT
			)
			return veterans >= AchievementTable.CABLE_VETERAN_COUNT
		AchievementTable.NATURES:
			return profile.natures_won.size() >= NatureTable.IDS.size()
		AchievementTable.ORDER:
			return profile.orders_done > 0
		AchievementTable.RELICS_OPEN:
			return RelicShelf.still_closed(profile).is_empty()
		AchievementTable.RELICS_SEEN:
			return _has_all_relics(profile)
		AchievementTable.CONTRACT:
			return not profile.contracts_done.is_empty()
		AchievementTable.CONTRACTS_HALF:
			return profile.contracts_done.size() * 2 >= ContractTable.count()
		AchievementTable.CONTRACTS_ALL:
			return profile.contracts_done.size() >= ContractTable.count()
		AchievementTable.ENDLESS:
			return profile.best_endless >= AchievementTable.ENDLESS_DEPTH
		AchievementTable.SEEDED:
			return profile.seeded >= AchievementTable.SEEDED_COUNT
		AchievementTable.RICH:
			return profile.total_sold >= AchievementTable.RICH_SOLD
		AchievementTable.MAXED:
			return _all_maxed(profile)
	return false


## True when this one mine shows the achievement.
static func is_met_in(id: String, sim: MineSim) -> bool:
	var tally: Dictionary[String, int] = sim.tally
	var heart_up: bool = tally.get("heart", 0) > 0
	match id:
		AchievementTable.HEART_STRAIGHT:
			return (
				heart_up and tally.get("heart_lost", 0) == 0 and tally.get("tension_peak", 0) < 65
			)
		AchievementTable.HEART_NO_CUT:
			return heart_up and tally.get("cuts", 0) == 0
		AchievementTable.ROOTS:
			return tally.get("roots", 0) >= AchievementTable.ROOTS_COUNT
		AchievementTable.SPLICE:
			return tally.get("splices", 0) > 0
		AchievementTable.SAW:
			return tally.get("sawn", 0) >= AchievementTable.SAWN_COUNT
		AchievementTable.PLUMB:
			return tally.get("plumb", 0) >= AchievementTable.PLUMB_METRES
		AchievementTable.STRONGBOX:
			return tally.get("strongbox", 0) > 0
		AchievementTable.KNOTS:
			return tally.get("knots", 0) >= AchievementTable.KNOTS_COUNT
	return false


## Cables that brought up a heart on this shift or a harder one.
static func cables_with_heart(profile: Profile, at_least: int = 0) -> int:
	var count: int = 0
	for best: int in profile.cable_shift:
		count += 1 if best >= at_least else 0
	return count


## Those that are still dealt. The others may be on the shelf from before.
static func _has_all_relics(profile: Profile) -> bool:
	for relic: int in RelicTable.dealt():
		if not profile.relics_seen.has(relic):
			return false
	return true


static func _all_maxed(profile: Profile) -> bool:
	for id: StringName in UpgradeTable.IDS:
		if not profile.is_maxed(id):
			return false
	return true


## How many of all there are, for the menu line.
static func progress(profile: Profile) -> Vector2i:
	return Vector2i(profile.feats.size(), AchievementTable.IDS.size())
