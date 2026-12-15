class_name CableTable
extends RefCounted
## The cable types: the choice a player makes before a mine. Each one changes which routes
## are worth digging. Pure data.

## Light and quick. Breaks like any other, but the broken end can be spliced.
const LINE: int = 0
## Stretches past its length and snaps back.
const SPRING: int = 1
## Heavy links: shorter, slow to carry, hard to cut, saws twice as fast.
const CHAIN: int = 2
## Light, quick and not made of iron. Every bend it runs over frays it, a heavy bag twice as
## fast, and a spark sets it smouldering.
const HEMP: int = 3
## Alive: a bend that stands for a while takes root and lets out more cable. Short without
## roots, slow to tear loose, and it burns like kindling.
const ROOT: int = 4
## Carries light, stays cool, and no magnet holds it. Too many bends at once crack it.
const GLASS: int = 5
const COUNT: int = 6

const IDS: PackedStringArray = ["line", "spring", "chain", "hemp", "root", "glass"]
const PRICE: PackedInt32Array = [0, 250, 450, 900, 1400, 2400]
## Share of the cable length upgrade this type gives.
const LENGTH: PackedFloat32Array = [1.0, 0.85, 0.88, 1.0, 0.74, 0.95]
## How far past its length it can be pulled, as a share of the length.
const STRETCH: PackedFloat32Array = [0.0, 0.3, 0.0, 0.0, 0.0, 0.0]
## Multiplier of the friction every bend adds to the winch.
const BEND: PackedFloat32Array = [1.0, 1.3, 1.35, 0.8, 1.0, 0.7]
## Damage a bend does to the rock it is wrapped around, per tile reeled in.
const SAW: PackedInt32Array = [1, 1, 2, 0, 0, 0]
## Multiplier of how fast hot rock heats it.
const HEAT: PackedFloat32Array = [1.25, 1.0, 0.6, 1.6, 1.35, 0.35]
## Cuts it shrugs off per trip on top of the steel sheath.
const ARMOR: PackedInt32Array = [0, 0, 2, 0, 0, 0]
## Heat one spark puts into it. Iron carries the shock on to the miner instead.
const SPARK_HEAT: PackedFloat32Array = [0.0, 0.0, 0.0, 0.4, 0.25, 0.0]
## Extra ticks a step sideways or up costs per tile of cable that is out.
const WEIGHT: PackedFloat32Array = [0.0, 0.0, 0.045, 0.0, 0.0, 0.0]
## Extra ticks the winch needs per tile for every tile of cable that is out.
const LIFT: PackedFloat32Array = [0.0, 0.0, 0.022, 0.0, 0.0, 0.0]
## Tiles of cable every tile next to magnet rock holds on to.
const GRIP: PackedFloat32Array = [1.0, 1.0, 1.6, 0.0, 0.6, 0.0]
## Wear of one tile of cable pulled over one bend, out or in. At 1.0 the cable parts at a bend.
const FRAY: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0006, 0.0, 0.0]
## How much longer a step takes after a cut. An iron stump is something to hold on to, a
## parted rope falls away whole.
const CLIMB: PackedFloat32Array = [2.0, 2.0, 2.0, 2.8, 1.4, 2.0]
## How fast a gland swells where it touches it.
const ACID: PackedFloat32Array = [1.0, 1.1, 0.5, 1.4, 1.3, 0.3]
## The heart on the cable: strain per second of pulling, the same for every bend, and how
## hard a heartbeat jerks. A spring swallows the beat, a chain carries but hates bends.
const HAUL: PackedFloat32Array = [0.2, 0.2, 0.12, 0.17, 0.17, 0.14]
const HAUL_BEND: PackedFloat32Array = [0.03, 0.035, 0.04, 0.04, 0.022, 0.06]
const HAUL_KICK: PackedFloat32Array = [0.14, 0.04, 0.12, 0.14, 0.1, 0.16]
const SPLICE: PackedInt32Array = [1, 0, 0, 0, 0, 0]
## Tiles of cable a splice costs until the miner is back at a winch.
const SPLICE_LOSS: float = 3.0
## Pitons that come with the cable, on top of the ones from the shop.
const PITONS: PackedInt32Array = [0, 0, 0, 0, 0, 2]
## How fast the grubs of a nest gnaw at it. Links and glass are nothing to eat.
const BITE: PackedFloat32Array = [1.0, 1.0, 0.0, 1.3, 1.6, 0.0]
## Bends since the last piton that crack it, 0 for a cable that does not mind.
const BRITTLE: PackedInt32Array = [0, 0, 0, 0, 0, 4]


static func is_valid(cable: int) -> bool:
	return cable >= 0 and cable < COUNT


static func name_key(cable: int) -> String:
	return "CABLE_%s" % IDS[cable].to_upper()


static func good_key(cable: int) -> String:
	return "CABLE_%s_GOOD" % IDS[cable].to_upper()


static func bad_key(cable: int) -> String:
	return "CABLE_%s_BAD" % IDS[cable].to_upper()
