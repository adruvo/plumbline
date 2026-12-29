class_name OutfitTable
extends RefCounted
## What money buys for one mine and what is gone with it, see docs/journeys.md. Pure data; the
## rules are in OutfitRules.

enum { LINE, LAMPS, DIGGER, GUIDE }

const COUNT: int = 4
const IDS: PackedStringArray = ["line", "lamps", "digger", "guide"]
## For the second heart, and what every further one in the yard adds to it.
const PRICE: PackedInt32Array = [3000, 2000, 2500, 1500]
const GROWS: float = 1.0
## Up to here: with more hearts it cost more than anybody had, and the money lay about.
const MOST: float = 4.0


static func is_valid(piece: int) -> bool:
	return piece >= 0 and piece < COUNT


## hearts: how many hang in the yard.
static func price(piece: int, hearts: int) -> int:
	var share: float = minf(1.0 + GROWS * float(maxi(hearts - 1, 0)), MOST)
	return roundi(float(PRICE[piece]) * share / 100.0) * 100


## Counter of a mine that has it.
static func tally(piece: int) -> String:
	return "outfit_%s" % IDS[piece]


static func name_key(piece: int) -> String:
	return "OUTFIT_%s" % IDS[piece].to_upper()


static func text_key(piece: int) -> String:
	return name_key(piece) + "_TEXT"
