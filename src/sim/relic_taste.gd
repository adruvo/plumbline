class_name RelicTaste
extends RefCounted
## How much MineBot likes a relic: what it was measured to be worth (WORTH)
## and what the miner has with him right now. The same relic is good for one cable
## and kit and wasted on another, which is the point of a choice of two.

## What each relic is worth to the bot, in the order of RelicTable, from what
## tools\balance.cmd relics measured. The rest adds what the miner has with him.
const WORTH: PackedFloat32Array = [
	6.6,
	4.9,
	4.9,
	6.4,
	4.5,
	5.5,
	5.5,
	6.5,
	5.6,
	6.0,
	3.8,
	5.4,
	6.0,
	5.0,
	4.4,
	4.0,
	5.9,
	4.0,
	6.0,
	6.0,
	4.1,
	6.5,
	5.5,
	3.2,
	5.0,
	6.5,
	6.2,
	4.5,
	5.1,
	4.0
]

const AIR: PackedInt32Array = [
	RelicTable.LUNG,
	RelicTable.AIRPIN,
	RelicTable.PLUMB,
	RelicTable.GREENLUNG,
	RelicTable.ECHO,
	RelicTable.EATER,
	RelicTable.AIRHOSE,
	RelicTable.CANARY,
	RelicTable.BELL
]
const PINS: PackedInt32Array = [RelicTable.AIRPIN, RelicTable.PULLEY, RelicTable.SHEARPIN]
const BLASTS: PackedInt32Array = [RelicTable.CHARGE, RelicTable.FUSE]
const BITS: PackedInt32Array = [
	RelicTable.BIT, RelicTable.WORM, RelicTable.SHOE, RelicTable.INCH, RelicTable.HOTWIRE
]
const BAGS: PackedInt32Array = [RelicTable.HOOK, RelicTable.TROLLEY, RelicTable.HARVEST]
const WINCHES: PackedInt32Array = [RelicTable.SPOOL, RelicTable.BALLAST, RelicTable.COIL]
## These want bends on the cable, the Plumb bob wants none.
const BENDY: PackedInt32Array = [RelicTable.WORM, RelicTable.BEADS, RelicTable.HARVEST]
## Seconds of air, drill power, pieces in the bag and winch ticks per tile at which help is
## welcome.
const SHORT_AIR: float = 100.0
const WEAK_DRILL: int = 5
const SMALL_BAG: int = 15
const SLOW_WINCH: int = 6


static func of(relic: int, sim: MineSim) -> float:
	var worth: float = WORTH[relic]
	var gear: Loadout = sim.gear
	if AIR.has(relic):
		var seconds: float = float(gear.air_ticks) / float(Loadout.TICKS_PER_SECOND)
		worth += 1.5 if seconds < SHORT_AIR else -1.5
	if PINS.has(relic):
		worth += 1.0 if gear.pitons > 0 else 0.0
		worth += 1.5 if gear.brittle > 0 else 0.0
	if BLASTS.has(relic):
		worth += 1.5 if gear.dynamite > 0 else 0.0
	if BITS.has(relic):
		worth += 1.0 if gear.drill_power < WEAK_DRILL else -1.0
	if BAGS.has(relic):
		worth += 1.0 if gear.bag_size <= SMALL_BAG else -0.5
	if WINCHES.has(relic):
		worth += 1.0 if gear.lift > 0.0 or gear.reel_ticks(0) >= SLOW_WINCH else -0.5
	if BENDY.has(relic):
		worth += 1.5 if sim.cable == CableTable.ROOT else 0.0
		worth -= 2.0 if sim.relics.has(RelicTable.PLUMB) else 0.0
	return worth + _cable(relic, sim.cable) + _rock(relic, sim.world.nature)


## What fits the cable.
static func _cable(relic: int, cable: int) -> float:
	match relic:
		RelicTable.PLUMB:
			return (
				1.5 if cable == CableTable.SPRING else (-2.0 if cable == CableTable.ROOT else 0.0)
			)
		RelicTable.COIL, RelicTable.HOTWIRE:
			return 1.5 if CableTable.HEAT[cable] > 1.1 else 0.0
		RelicTable.SAW, RelicTable.HARVEST:
			return 1.5 if CableTable.SAW[cable] > 1 else 0.0
		RelicTable.SHEARPIN:
			return 1.0 if cable == CableTable.HEMP else 0.0
		RelicTable.SPOOL:
			return 1.0 if cable == CableTable.ROOT else 0.0
	return 0.0


## What fits the mine.
static func _rock(relic: int, nature: int) -> float:
	match nature:
		NatureTable.IRON:
			return 1.5 if [RelicTable.SHOE, RelicTable.POLE, RelicTable.EATER].has(relic) else 0.0
		NatureTable.BURNING:
			return 1.5 if [RelicTable.COIL, RelicTable.HOTWIRE].has(relic) else 0.0
		NatureTable.DROWNED:
			return 1.0 if AIR.has(relic) else 0.0
		NatureTable.FAULTED:
			return 1.0 if BENDY.has(relic) or relic == RelicTable.SPOOL else 0.0
		NatureTable.HOLLOW:
			return 1.5 if [RelicTable.GEODE, RelicTable.PLUMB].has(relic) else 0.0
		NatureTable.LIVING:
			return 1.0 if relic == RelicTable.GREENLUNG else 0.0
	return 0.0


## Which of the two relics on offer it takes: 0 or 1, see RelicTaste.
static func pick(sim: MineSim) -> int:
	var first: float = of(sim.offer[0], sim)
	return 1 if sim.offer.size() > 1 and of(sim.offer[1], sim) > first else 0
