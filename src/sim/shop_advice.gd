class_name ShopAdvice
extends RefCounted
## The one part of the shop that is worth its money most right now, and why: first whatever
## helps against what stopped the last trip, see TripLog, then the biggest step the purse pays
## for, of what every trip needs first, then what is nearest to being paid for. The shop and
## the goal of the HUD name the same.

## Reasons that no trip gives, after those of TripLog.
const VALUE: int = TripLog.COUNT
const NEXT: int = TripLog.COUNT + 1
## Parts that help against a stop, the best first.
const CURES: Dictionary[int, Array] = {
	TripLog.Stop.AIR: [UpgradeTable.TANK, UpgradeTable.WINCH, UpgradeTable.BOOTS],
	TripLog.Stop.BAG: [UpgradeTable.BAG],
	TripLog.Stop.CABLE: [UpgradeTable.CABLE],
	TripLog.Stop.ROCK: [UpgradeTable.DRILL, UpgradeTable.DYNAMITE],
	TripLog.Stop.HEAT: [UpgradeTable.JACKET, UpgradeTable.GREASE],
	TripLog.Stop.BENDS: [UpgradeTable.GREASE, UpgradeTable.PITONS],
}
## Parts that make every trip longer or richer. The others are for a special need.
const DAILY: Array[StringName] = [
	UpgradeTable.CABLE, UpgradeTable.DRILL, UpgradeTable.TANK, UpgradeTable.BAG, UpgradeTable.WINCH
]
## What stopped him is worth saving for up to this many times the price of the nearest part.
const PATIENCE: int = 3

## Empty when there is nothing left to buy.
var id: StringName = &""
var why: int = NEXT
var price: int = 0
## The purse pays for it now.
var buy: bool = false


## purse: the money that counts, with the ore on its way up if it should.
static func of(profile: Profile, purse: int) -> ShopAdvice:
	var advice: ShopAdvice = ShopAdvice.new()
	for stop: int in profile.stops:
		for part: StringName in CURES[stop]:
			var cost: int = _price(profile, part)
			if cost >= 0 and cost <= purse:
				return advice._name(part, stop, cost, true)
	var dearest: StringName = &""
	var nearest: StringName = &""
	for part: StringName in UpgradeTable.IDS:
		var cost: int = _price(profile, part)
		if cost < 0:
			continue
		if cost <= purse and _is_better(profile, part, dearest):
			dearest = part
		if nearest.is_empty() or cost < _price(profile, nearest):
			nearest = part
	if not dearest.is_empty():
		return advice._name(dearest, VALUE, _price(profile, dearest), true)
	if nearest.is_empty():
		return advice
	var low: int = _price(profile, nearest)
	for stop: int in profile.stops:
		var part: StringName = CURES[stop][0]
		var cost: int = _price(profile, part)
		if cost >= 0 and cost <= low * PATIENCE:
			return advice._name(part, stop, cost, false)
	return advice._name(nearest, NEXT, low, false)


static func _is_better(profile: Profile, part: StringName, than: StringName) -> bool:
	if than.is_empty():
		return true
	if DAILY.has(part) != DAILY.has(than):
		return DAILY.has(part)
	return _price(profile, part) > _price(profile, than)


## Short, for the card, and as a sentence.
func tag_key() -> String:
	return "SHOP_TAG_%s" % _word()


func text_key() -> String:
	return "SHOP_WHY_%s" % _word()


func _word() -> String:
	if why < TripLog.COUNT:
		return TripLog.IDS[why].to_upper()
	return "VALUE" if why == VALUE else "NEXT"


func _name(part: StringName, reason: int, cost: int, now: bool) -> ShopAdvice:
	id = part
	why = reason
	price = cost
	buy = now
	return self


## -1 for what is not for sale.
static func _price(profile: Profile, part: StringName) -> int:
	return profile.next_cost(part) if profile.sells(part) else -1
