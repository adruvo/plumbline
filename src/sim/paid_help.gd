class_name PaidHelp
extends RefCounted
## What late money is good for: the second relic of a chest, a cable made whole again at a
## winch, other charts, and relics of the keeper in the endless mine. Every one of them costs
## twice as much the next time or more the longer it was put off, so the purse stays a question
## until the heart. Static functions.

## The pick that means both relics of a chest, see MineSim.offer_pick.
const BOTH: int = 2
## The second relic of the first chest of a mine, twice as much in every chest after it.
const BOTH_PRICE: int = 1500
## One metre of cable that cuts or the worn drum took for the rest of the mine.
const MEND_PRICE: int = 250
## Three other charts, twice as much every time before the same mine.
const REDRAW_PRICE: int = 1000
## A look into the keeper's own chest, in the mine under the heart: one relic of two.
const RELIC_PRICE: int = 3000
const MOST_DOUBLINGS: int = 10


static func both_price(sim: MineSim) -> int:
	var before: int = sim.tally.get("both", 0)
	return BOTH_PRICE << mini(before, MOST_DOUBLINGS)


## Pays for both relics of the open chest. The sim hands them over in its next step.
static func take_both(sim: MineSim, profile: Profile) -> bool:
	if sim.offer.size() < 2 or not profile.pay(both_price(sim)):
		return false
	sim.count("both")
	sim.offer_pick = BOTH
	return true


## Metres the cable has lost until the next hall or for the rest of the mine.
static func metres_lost(sim: MineSim) -> int:
	return ceili(sim.cut_loss + sim.drum_loss - 0.001)


static func mend_price(sim: MineSim) -> int:
	return metres_lost(sim) * MEND_PRICE


static func mend(sim: MineSim, profile: Profile) -> bool:
	if metres_lost(sim) <= 0 or not sim.at_base() or not profile.pay(mend_price(sim)):
		return false
	sim.cut_loss = 0.0
	sim.drum_loss = 0.0
	sim.count("mended")
	return true


static func redraw_price(times: int) -> int:
	return REDRAW_PRICE << clampi(times, 0, MOST_DOUBLINGS)


## What a relic of the keeper costs in this mine, 0 where he sells none.
static func relic_price(sim: MineSim) -> int:
	if not EndlessRules.runs(sim) or _in_the_chest(sim).size() < 2:
		return 0
	var before: int = sim.tally.get("bought", 0)
	return RELIC_PRICE << mini(before, MOST_DOUBLINGS)


static func _in_the_chest(sim: MineSim) -> Array[int]:
	return MineItems.relics_on_offer(sim, MineWorld.layer_of(sim.cell.y + 1))


## Pays, and lays two of them out. The player picks as he does at a chest.
static func buy_relic(sim: MineSim, profile: Profile) -> bool:
	var price: int = relic_price(sim)
	if price <= 0 or not sim.at_base() or not sim.offer.is_empty() or not profile.pay(price):
		return false
	sim.count("bought")
	MineItems.lay_out_relics(sim, sim.cell, _in_the_chest(sim))
	return true
