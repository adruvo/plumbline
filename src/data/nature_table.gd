class_name NatureTable
extends RefCounted
## What kind of mine a chart leads to. A nature lets the rule of one layer into the others,
## or changes how much of the rock is open, so another cable and other relics fit it.
## Pure data; NatureGenerator digs it.

## The mine everybody starts with.
const PLAIN: int = 0
## Great open caverns: the cable hangs long and straight, and loose rock falls far.
const HOLLOW: int = 1
## Plates that no drill bites, with gaps that never lie under one another.
const FAULTED: int = 2
## Lakes: cool, slow and hard on the air.
const DROWNED: int = 3
## Magnet rock in every layer from the Shale Deeps on.
const IRON: int = 4
## Hot seams in the Shale Deeps and in the Magnet Vault too.
const BURNING: int = 5
## The rock heals, slowly, from the Shale Deeps on, and glands grow in it.
const LIVING: int = 6
const COUNT: int = 7

const IDS: PackedStringArray = [
	"plain", "hollow", "faulted", "drowned", "iron", "burning", "living"
]
## Orders that suit a nature, see OrderTable. The first is the one it is known for.
const ORDERS: Array[Array] = [
	[OrderTable.SURVEYOR, OrderTable.WHOLE, OrderTable.OPAL],
	[OrderTable.PLUMB, OrderTable.SURVEYOR, OrderTable.WHOLE],
	[OrderTable.WINDING, OrderTable.PINNED, OrderTable.GRINDER],
	[OrderTable.COLD, OrderTable.OPAL, OrderTable.SURVEYOR],
	[OrderTable.MAGNET, OrderTable.STARIRON, OrderTable.COLLECTOR],
	[OrderTable.COLD, OrderTable.SWIFT, OrderTable.OPAL],
	[OrderTable.HEALED, OrderTable.SWIFT, OrderTable.COLLECTOR],
]
## What the order of a chart pays there, as a share of OrderTable.PAY: the harder, the more.
const PAY: PackedFloat32Array = [1.0, 1.0, 1.4, 1.2, 1.3, 1.4, 1.6]
## The dig of the day has only the first two layers and a small kit.
const DAILY: PackedInt32Array = [PLAIN, HOLLOW, FAULTED, DROWNED]


static func is_valid(nature: int) -> bool:
	return nature >= 0 and nature < COUNT


static func name_key(nature: int) -> String:
	return "NATURE_%s" % IDS[nature].to_upper()


static func text_key(nature: int) -> String:
	return "NATURE_%s_TEXT" % IDS[nature].to_upper()
