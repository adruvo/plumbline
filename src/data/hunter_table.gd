class_name HunterTable
extends RefCounted
## The five beasts that read the cable, see docs/hunters.md. Pure data.

enum Kind { NONE, MOLE, EEL, SALAMANDER, CRAB, WARDEN }

const COUNT: int = 5
## Those with a grip of iron: a tone only shakes them loose, for so many ticks.
const HARDY: Array[int] = [Kind.SALAMANDER, Kind.CRAB, Kind.WARDEN]
const DAZE: int = 300
const IDS: PackedStringArray = ["none", "mole", "eel", "salamander", "crab", "warden"]
## Ticks for a tile through the rock, by kind from the mole on. The winch is faster.
const PACE: PackedInt32Array = [19, 8, 19, 21, 24]
## Ticks each gets ready, with the mark over it.
const READY: PackedInt32Array = [60, 46, 54, 70, 66]
## Ticks it holds on at the longest.
const HOLDS: PackedInt32Array = [1500, 900, 2400, 1800, 2400]
## The ones that may live near the beast of a layer, from the second meeting on.
const NEIGHBORS: Array[Array] = [[], [Kind.MOLE], [Kind.MOLE], [Kind.SALAMANDER], [Kind.CRAB]]
## Chance of a beast he knows on a trip, by layer, and of a neighbor beside any beast.
const AGAIN: PackedFloat32Array = [0.2, 0.55, 0.35, 0.4, 0.5]
const NEIGHBOR: float = 0.45

## Strain a beast that holds the cable adds to it in a second, while the heart hangs there. Until it
## lets go a rest of the winch gives nothing back.
const STRAIN: float = 0.05
## Ticks it holds on then at the longest: nobody has to stand and wait for long.
const RIDE_HOLD: int = 300
## And the jerk when it takes hold.
const JERK: float = 0.18


static func id_of(kind: int) -> String:
	return IDS[clampi(kind, 0, COUNT)]
