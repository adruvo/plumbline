class_name OrderTable
extends RefCounted
## The order that comes with a chart: one goal for the whole mine, about the way the cable
## lies. Whoever fills it gets paid and opens another relic. Pure data; OrderRules judges.
##
## need: counter of MineSim.tally and the value it must reach. cap: a counter that may not
## go above a value while it does.

const NONE: int = -1
const PLUMB: int = 0
const WINDING: int = 1
const GRINDER: int = 2
const SURVEYOR: int = 3
const COLD: int = 4
const WHOLE: int = 5
const MAGNET: int = 6
const STARIRON: int = 7
const OPAL: int = 8
const COLLECTOR: int = 9
const SWIFT: int = 10
const PINNED: int = 11
const HEALED: int = 12
const COUNT: int = 13

const LIST: Array[Dictionary] = [
	{"id": "plumb", "need": ["plumb", 34]},
	{"id": "winding", "need": ["bends_peak", 14]},
	{"id": "grinder", "need": ["sawn", 24]},
	{"id": "surveyor", "need": ["rooms", 9]},
	{"id": "cold", "need": ["halls", 2], "cap": ["heat_peak", 50]},
	{"id": "whole", "need": ["halls", 2], "cap": ["cuts", 0]},
	{"id": "magnet", "need": ["held_peak", 9]},
	{"id": "stariron", "need": ["ore_7", 8]},
	{"id": "opal", "need": ["ore_5", 10]},
	{"id": "collector", "need": ["relics", 5]},
	{"id": "swift", "need": ["halls", 2], "cap": ["minutes", 9]},
	{"id": "pinned", "need": ["pitons", 10]},
	{"id": "healed", "need": ["healed", 120]},
]
## Money for an order, more on the harder shifts.
const PAY: int = 1500
const PAY_STEP: int = 500


static func is_valid(order: int) -> bool:
	return order >= 0 and order < COUNT


static func id_of(order: int) -> String:
	return str(LIST[order]["id"])


static func name_key(order: int) -> String:
	return "ORDER_%s" % id_of(order).to_upper()


static func text_key(order: int) -> String:
	return "ORDER_%s_TEXT" % id_of(order).to_upper()


## (counter, value) of what an order asks for or forbids, an empty name for nothing.
static func counter(order: int, part: String) -> String:
	var pair: Array = LIST[order].get(part, ["", 0])
	return str(pair[0])


static func amount(order: int, part: String) -> int:
	var pair: Array = LIST[order].get(part, ["", 0])
	var value: int = pair[1]
	return value


static func pay(shift: int, nature: int) -> int:
	return roundi(float(PAY) * NatureTable.PAY[nature]) + PAY_STEP * shift
