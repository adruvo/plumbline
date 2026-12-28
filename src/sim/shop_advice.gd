class_name ShopAdvice
extends RefCounted
## The one part of the shop that is worth its money most right now, and why. Every part has a
## weight, what a career of bots showed it to be worth against its price; a part that helps
## against what stopped the last trip, see TripLog, counts for more. Dear is not better: with
## little money the small parts come first. It says to wait only when nothing on the wall comes
## close to what is worth waiting for. The shop and the goal of the HUD name the same, and
## Career can shop by it.

## Reasons that no trip gives, after those of TripLog.
const VALUE: int = TripLog.COUNT
const NEXT: int = TripLog.COUNT + 1
## Parts that help against a stop, the best first.
const CURES: Dictionary[int, Array] = {
	TripLog.Stop.AIR: [UpgradeTable.TANK, UpgradeTable.WINCH],
	TripLog.Stop.BAG: [UpgradeTable.BAG, UpgradeTable.RUNNER],
	TripLog.Stop.CABLE: [UpgradeTable.CABLE],
	TripLog.Stop.ROCK: [UpgradeTable.DRILL, UpgradeTable.DYNAMITE],
	TripLog.Stop.HEAT: [UpgradeTable.CABLE, UpgradeTable.WINCH],
	TripLog.Stop.BENDS: [UpgradeTable.WINCH, UpgradeTable.PITONS],
}
## Price times weight is what a part really costs him: the lower, the better.
const WEIGHTS: Dictionary[StringName, float] = {
	UpgradeTable.CABLE: 0.55,
	UpgradeTable.DRILL: 0.8,
	UpgradeTable.TANK: 0.9,
	UpgradeTable.BAG: 0.8,
	UpgradeTable.LAMP: 3.0,
	UpgradeTable.WINCH: 1.3,
	UpgradeTable.PITONS: 4.0,
	UpgradeTable.DYNAMITE: 3.5,
	UpgradeTable.RUNNER: 2.0,
	UpgradeTable.FORK: 4.0,
}
## What a cure costs him against its price, and how much worse than the best part one may be
## that he can have today.
const CURE: float = 0.7
const TODAY: float = 1.5

## Empty when there is nothing left to buy.
var id: StringName = &""
var why: int = NEXT
var price: int = 0
## The purse pays for it now.
var buy: bool = false


## purse: the money that counts, with the ore on its way up if it should.
static func of(profile: Profile, purse: int) -> ShopAdvice:
	var advice: ShopAdvice = ShopAdvice.new()
	var best: StringName = &""
	var today: StringName = &""
	for part: StringName in UpgradeTable.IDS:
		var cost: int = _price(profile, part)
		if cost < 0:
			continue
		if best.is_empty() or _burden(profile, part) < _burden(profile, best):
			best = part
		if cost <= purse and (today.is_empty() or _burden(profile, part) < _burden(profile, today)):
			today = part
	if best.is_empty():
		return advice
	var now: bool = not today.is_empty()
	now = now and _burden(profile, today) <= _burden(profile, best) * TODAY
	var pick: StringName = today if now else best
	var stop: int = _stop_of(profile, pick)
	if stop < 0:
		stop = VALUE if now else NEXT
	return advice._name(pick, stop, _price(profile, pick), now)


static func _burden(profile: Profile, part: StringName) -> float:
	var cure: float = CURE if _stop_of(profile, part) >= 0 else 1.0
	return float(_price(profile, part)) * WEIGHTS[part] * cure


## What stopped the last trip and this part helps against, -1 for nothing.
static func _stop_of(profile: Profile, part: StringName) -> int:
	for stop: int in profile.stops:
		if CURES[stop].has(part):
			return stop
	return -1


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


## Buys upgrades the way a sensible player would: cheap useful things first.
## Returns the ids bought, in order.
static func shop(profile: Profile) -> Array[StringName]:
	var bought: Array[StringName] = []
	for round: int in 64:
		var pick: StringName = &""
		var pick_price: float = 0.0
		for id: StringName in UpgradeTable.IDS:
			if profile.is_maxed(id) or not profile.sells(id):
				continue
			var price: float = float(profile.next_cost(id)) * WEIGHTS[id]
			if pick == &"" or price < pick_price:
				pick = id
				pick_price = price
		# Saves for the best next step instead of spending on whatever is affordable.
		if pick == &"" or not profile.can_buy(pick):
			break
		profile.buy(pick)
		bought.append(pick)
	return bought
