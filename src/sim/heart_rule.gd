class_name HeartRule
extends RefCounted
## How the heart of a mine comes up: one file for each kind of mine, see docs/hearts.md. This one is
## the Heavy heart of a common mine, which all the others change something of. MineHeart asks it.

const REST: float = 0.4
## The heavy one has nothing else for him than rests.
const HEAVY_REST: float = 0.5
## How much more a bend strains the cable with this weight on it.
const BEND: float = 2.0


## The rule of the heart of this mine.
static func of(sim: MineSim) -> HeartRule:
	match MineHeart.kind(sim):
		NatureTable.HOLLOW:
			return HeartSwinging.new()
		NatureTable.FAULTED:
			# A mine from before the journeys keeps the rule it was begun with.
			var weighs: bool = sim.journey.kind() == NatureTable.FAULTED
			return HeartWeighed.new() if weighs else HeartBroken.new()
		NatureTable.DROWNED:
			var tows: bool = sim.journey.kind() == NatureTable.DROWNED
			return HeartTowing.new() if tows else HeartFloating.new()
		NatureTable.IRON:
			var leans: bool = sim.journey.kind() == NatureTable.IRON
			return HeartLeaning.new() if leans else HeartClinging.new()
		NatureTable.BURNING:
			var casts: bool = sim.journey.kind() == NatureTable.BURNING
			return HeartKiln.new() if casts else HeartWaking.new()
		NatureTable.LIVING:
			var knocks: bool = sim.journey.kind() == NatureTable.LIVING
			return HeartHearing.new() if knocks else HeartListening.new()
	return HeartRule.new()


## He is at the heart. False when it does not go onto the cable.
func take(_sim: MineSim) -> bool:
	return true


## Every tick while it hangs on the cable.
func tick(_sim: MineSim) -> void:
	pass


## Strain a second of pulling adds.
func pull(sim: MineSim) -> float:
	var type: int = sim.gear.cable
	var bends: float = BEND * CableTable.HAUL_BEND[type] * float(sim.rope.corner_count())
	return CableTable.HAUL[type] + bends + sim.grip * 0.02


## Strain a second of rest takes off.
func rest(_sim: MineSim) -> float:
	return HEAVY_REST


## A beat of the heart.
func beat(sim: MineSim) -> void:
	if not sim.fork.takes_the_beat():
		MineHeart.jerk(sim, CableTable.HAUL_KICK[sim.gear.cable])


## What the next pull of the heart strains when he does nothing against it.
func looms(sim: MineSim) -> float:
	return 0.0 if sim.fork.steady > 0 else CableTable.HAUL_KICK[sim.gear.cable]


## He set a piton with it on the cable.
func nail(_sim: MineSim) -> void:
	pass


## A stick went off.
func blast(_sim: MineSim, _at: Vector2i) -> void:
	pass


## Row the lava has climbed to, -1 for none.
func lava_row() -> float:
	return -1.0


func save() -> Array:
	return []


func restore(_saved: Array) -> void:
	pass
