class_name NextGoal
extends RefCounted
## The one line on a last screen that says what to go for next, so no descent ends without a
## goal. Before the first heart it is what the goal panel asks for (GoalRules); after it, the
## next seal of the ledger, a harder shift, a contract still open or the depth to beat.

enum Kind {
	BUY, SAVE, HEART, CABLE, DEPTH, SEAL, SHIFT, CONTRACT, ENDLESS, DAILY, WEEKLY, HOOK, DRUM
}
## What just ended.
enum After { MINE, ENDLESS, DAILY, WEEKLY, CONTRACT }

const KEYS: PackedStringArray = [
	"NEXT_BUY",
	"NEXT_SAVE",
	"NEXT_HEART",
	"NEXT_CABLE",
	"NEXT_DEPTH",
	"NEXT_SEAL",
	"NEXT_SHIFT",
	"NEXT_CONTRACT",
	"NEXT_ENDLESS",
	"NEXT_DAILY",
	"NEXT_WEEKLY",
	"NEXT_HOOK",
	"NEXT_DRUM",
]

var kind: Kind = Kind.DEPTH
## Upgrade line for BUY and SAVE.
var upgrade: StringName = &""
## Cable for CABLE and SEAL.
var cable: int = -1
## Shift for SEAL and SHIFT.
var shift: int = 0
## Contract for CONTRACT.
var contract: int = -1
## Heart of HeartTable for HOOK.
var nature: int = 0
var have: int = 0
var need: int = 0


## The goal after a descent of this sort. contract: the one just played, -1 for none.
static func after(
	profile: Profile, what: After, contract: int = -1, full_game: bool = true
) -> NextGoal:
	var goal: NextGoal = NextGoal.new()
	match what:
		After.DAILY:
			goal.kind = Kind.DAILY
			return goal
		After.WEEKLY:
			goal.kind = Kind.WEEKLY
			return goal
		After.ENDLESS:
			goal.kind = Kind.ENDLESS
			goal.have = profile.best_endless
			goal.need = profile.best_endless + 1
			return goal
		After.CONTRACT:
			goal.kind = Kind.CONTRACT
			goal.contract = _open_contract(profile, contract, full_game)
			return goal
	if profile.hearts == 0:
		return _before_heart(profile, full_game)
	return _after_heart(profile, full_game)


## The translation key of the line.
func key() -> String:
	return KEYS[kind]


static func _before_heart(profile: Profile, full_game: bool) -> NextGoal:
	var goal: NextGoal = NextGoal.new()
	var rules: GoalRules = GoalRules.next(profile, 0, profile.best_depth, full_game)
	goal.have = rules.have
	goal.need = rules.need
	goal.upgrade = rules.upgrade
	goal.cable = rules.cable
	match rules.kind:
		GoalRules.Kind.BUY:
			goal.kind = Kind.BUY
		GoalRules.Kind.SAVE:
			goal.kind = Kind.SAVE
		GoalRules.Kind.HEART:
			goal.kind = Kind.HEART
		GoalRules.Kind.CABLE:
			goal.kind = Kind.CABLE
		_:
			goal.kind = Kind.DEPTH
	return goal


## After the first heart: the hearts that are missing, then a shift still closed, then the owned
## cable with the weakest seal, then the deepest endless mine.
static func _after_heart(profile: Profile, full_game: bool) -> NextGoal:
	var goal: NextGoal = NextGoal.new()
	var missing: PackedInt32Array = GreatWinch.missing(profile)
	if full_game and not missing.is_empty():
		goal.kind = Kind.HOOK
		goal.nature = maxi(GreatWinch.wish(profile), missing[0])
		return goal
	if full_game and profile.drums == 0:
		goal.kind = Kind.DRUM
		return goal
	if profile.shifts_open < ShiftTable.LAST:
		goal.kind = Kind.SHIFT
		goal.shift = profile.shifts_open + 1
		return goal
	var weakest: int = -1
	for type: int in CableTable.COUNT:
		if not profile.owns_cable(type) or not DemoRules.cable_allowed(type, full_game):
			continue
		if profile.cable_shift[type] >= ShiftTable.LAST:
			continue
		if weakest < 0 or profile.cable_shift[type] < profile.cable_shift[weakest]:
			weakest = type
	if weakest >= 0:
		goal.kind = Kind.SEAL
		goal.cable = weakest
		goal.shift = mini(maxi(profile.cable_shift[weakest] + 1, 0), ShiftTable.LAST)
		return goal
	goal.kind = Kind.ENDLESS
	goal.have = profile.best_endless
	goal.need = profile.best_endless + 1
	return goal


## The first open contract after this one that is not done yet, this one again when none is.
static func _open_contract(profile: Profile, played: int, full_game: bool) -> int:
	var count: int = ContractTable.count()
	for step: int in range(1, count + 1):
		var next: int = posmod(played + step, count)
		var usable: bool = (
			DemoRules.contract_allowed(next, full_game)
			and ContractRules.is_unlocked(next, profile.deepest_layer)
		)
		if usable and not profile.is_contract_done(next):
			return next
	return maxi(played, 0)
