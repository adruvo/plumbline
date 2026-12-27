class_name PaidHelp
extends RefCounted
## What late money is good for: the second relic of a chest, a cable made whole again at a
## winch, other charts, relics of the keeper at the winches in the depth, and a harness for the
## heart. Most of them cost twice as much the next time or more the longer they were put off, so
## the purse stays a question until the heart. Static functions.

## The pick that means both relics of a chest, see MineSim.offer_pick.
const BOTH: int = 2
## The second relic of the first chest of a mine, twice as much in every chest after it.
const BOTH_PRICE: int = 1500
## One metre of cable that cuts or the worn drum took for the rest of the mine.
const MEND_PRICE: int = 250
## Three other charts, twice as much every time before the same mine.
const REDRAW_PRICE: int = 1000
## A look into the keeper's own chest, sent down the brass tube of a hall and in the mine under
## the heart: one relic of two.
const RELIC_PRICE: int = 3000
## A harness for the heart, from the last hall: in it the heart pulls less at the cable, and the
## winch gets along with it.
const HARNESS_PRICE: int = 9000
const HARNESS_PULL: float = 0.55
const HARNESS_SLOW: float = 0.7
const MOST_DOUBLINGS: int = 10


static func both_price(sim: MineSim) -> int:
	if not sim.offer.is_empty() and not RelicTable.is_found(sim.offer[0]):
		return 0
	var before: int = sim.tally.get("both", 0)
	return BOTH_PRICE << mini(before, MOST_DOUBLINGS)


## Pays for both relics of the open chest. The sim hands them over in its next step.
static func take_both(sim: MineSim, profile: Profile) -> bool:
	if sim.offer.size() < 2 or both_price(sim) <= 0 or not profile.pay(both_price(sim)):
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
	var down: bool = sim.anchor != MineSim.ANCHOR and sim.at_base()
	if not (EndlessRules.runs(sim) or down) or _in_the_chest(sim).size() < 2:
		return 0
	var before: int = sim.tally.get("bought", 0)
	return RELIC_PRICE << mini(before, MOST_DOUBLINGS)


## The Waking heart in the yard: the first one of every mine costs nothing.
static func is_a_gift(sim: MineSim) -> bool:
	return sim.gifts.has(HeartTable.Gift.KEEPER) and not sim.tally.has("bought")


static func _in_the_chest(sim: MineSim) -> Array[int]:
	return MineItems.relics_on_offer(sim, MineWorld.layer_of(sim.cell.y + 1))


## Pays, and lays two of them out. The player picks as he does at a chest.
static func buy_relic(sim: MineSim, profile: Profile) -> bool:
	var price: int = relic_price(sim)
	if price <= 0 or not sim.at_base() or not sim.offer.is_empty():
		return false
	if not is_a_gift(sim) and not profile.pay(price):
		return false
	sim.count("bought")
	MineItems.lay_out_relics(sim, sim.cell, _in_the_chest(sim))
	return true


## What the harness costs here, 0 where there is none: it is made in the hall over the heart, and
## the keeper lets it down the cable to whoever already hangs there with the heart.
static func harness_price(sim: MineSim) -> int:
	var here: bool = sim.anchor == MineWorld.STATIONS[-1] and sim.at_base()
	if (
		not (here or sim.carries_heart)
		or sim.goal_layer != DemoRules.LAST_LAYER
		or sim.tally.has("harness")
	):
		return 0
	return HARNESS_PRICE


static func buy_harness(sim: MineSim, profile: Profile) -> bool:
	var price: int = harness_price(sim)
	if price <= 0 or not profile.pay(price):
		return false
	sim.count("harness")
	return true
