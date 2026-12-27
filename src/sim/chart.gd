class_name Chart
extends RefCounted
## One of the mines on offer before a descent: its seed, its nature and the order that comes
## with it. The same profile always gets the same offer until it digs somewhere, so nobody
## can shuffle the charts by leaving and coming back.

const OFFERED: int = 3

var world_seed: int = 0
var nature: int = NatureTable.PLAIN
var order: int = OrderTable.NONE
## The closed relic its order opens, -1 when none is left.
var relic: int = -1


static func of(seed_value: int, kind: int, wanted: int) -> Chart:
	var chart: Chart = Chart.new()
	chart.world_seed = seed_value
	chart.nature = kind
	chart.order = wanted
	return chart


## Three mines of three different natures. last is the nature of the mine before, which does
## not come twice in a row. closed: relics nobody has opened yet, one for each chart.
static func offer(
	base_seed: int,
	last: int = NatureTable.PLAIN,
	closed: PackedInt32Array = PackedInt32Array(),
	wish: int = -1
) -> Array[Chart]:
	var rng: SimRng = SimRng.new(base_seed)
	var natures: Array[int] = []
	for nature: int in range(1, NatureTable.COUNT):
		if nature != last:
			natures.append(nature)
	rng.shuffle(natures)
	if wish > 0 and not natures.slice(0, OFFERED).has(wish):
		# One of the three always leads to a heart that is missing.
		natures.erase(wish)
		natures.push_front(wish)
	var charts: Array[Chart] = []
	var prizes: Array[int] = []
	prizes.assign(Array(closed))
	# Drawn from dice of its own, so the mines stay what they were.
	SimRng.new(base_seed ^ 0x2E11C).shuffle(prizes)
	var orders: Array[int] = []
	for at: int in OFFERED:
		var fitting: Array = NatureTable.ORDERS[natures[at]]
		var order: int = fitting[rng.pick_index(fitting.size())]
		for other: int in fitting:
			if orders.has(order):
				order = other
		orders.append(order)
		charts.append(Chart.of(rng.next_int() & 0x3FFFFFFF, natures[at], order))
		if at < prizes.size():
			charts[at].relic = prizes[at]
	return charts
