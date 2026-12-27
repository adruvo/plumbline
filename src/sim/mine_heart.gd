class_name MineHeart
extends RefCounted
## The finale: the heart of the mine is hooked to the cable and has to come up on it. Every
## tile the winch pulls strains the cable, every bend strains it more, a rest lets it
## recover, and each heartbeat jerks at it. At full strain the cable parts and the heart
## sinks back. Under that load a cable saws through any rock it bends around, so the way
## gets straighter while it holds. Static functions on a MineSim.

## The winch takes this many times longer per tile.
const SLOW: float = 5.0
## Extra bite of a loaded cable at every bend.
const SAW: int = 3
const REST: float = 0.4
const STRAIN_WARN: float = 0.7
## Strain left when a sheath held the last strand.
const AFTER_SHEATH: float = 0.5
const BONUS: int = 8000


## Hooks the heart to the cable. False without a cable to hang it on.
static func take(sim: MineSim) -> bool:
	if sim.cable_cut:
		return false
	RigHands.gather(sim)
	sim.carries_heart = true
	sim.tension = 0.0
	sim.count("hooked")
	sim.emit(MineSim.Ev.HEART_TAKEN, sim.cell)
	return true


static func update(sim: MineSim) -> void:
	if not sim.carries_heart:
		sim.tension = 0.0
		return
	var before: float = sim.tension
	if sim.move_left > 0:
		sim.tension += pull(sim) / float(Loadout.TICKS_PER_SECOND)
	elif HunterPack.strain(sim) == 0.0:
		sim.tension = maxf(sim.tension - REST / float(Loadout.TICKS_PER_SECOND), 0.0)
	_judge(sim, before)


## Strain one second of pulling adds, with the bends the cable has right now.
static func pull(sim: MineSim) -> float:
	var type: int = sim.gear.cable
	var share: float = PaidHelp.HARNESS_PULL if sim.tally.has("harness") else 1.0
	return (
		share
		* (
			CableTable.HAUL[type]
			+ CableTable.HAUL_BEND[type] * float(sim.rope.corner_count())
			+ sim.grip * 0.02
			+ HunterPack.strain(sim)
		)
	)


## A beat of the heart jerks at the cable.
static func kick(sim: MineSim) -> void:
	if not sim.carries_heart or sim.fork.takes_the_beat():
		return
	jerk(sim, CableTable.HAUL_KICK[sim.gear.cable])


## Something pulls at the cable all at once.
static func jerk(sim: MineSim, strain: float) -> void:
	if not sim.carries_heart:
		return
	var before: float = sim.tension
	sim.tension += strain
	_judge(sim, before)


static func _judge(sim: MineSim, before: float) -> void:
	sim.peak("tension_peak", int(minf(sim.tension, 1.0) * 100.0))
	if before < STRAIN_WARN and sim.tension >= STRAIN_WARN:
		sim.emit(MineSim.Ev.STRAIN_WARN, sim.cell)
	if sim.tension < 1.0:
		return
	sim.count("heart_held" if HunterPack.strain(sim) > 0.0 else "heart_strained")
	if not sim.cut_cable(sim.cell):
		sim.tension = AFTER_SHEATH


## The cable is gone, whatever cut it: the heart sinks back to where it lay.
static func drop(sim: MineSim) -> void:
	if not sim.carries_heart:
		return
	sim.carries_heart = false
	sim.tension = 0.0
	sim.items[MineWorld.index(sim.heart_home.x, sim.heart_home.y)] = RoomTable.Item.HEART
	sim.count("heart_lost")
	sim.emit(MineSim.Ev.HEART_LOST, sim.heart_home)


## The miner is at a winch with the heart: that ends a descent that came for it.
static func deliver(sim: MineSim) -> void:
	if not sim.carries_heart:
		return
	sim.carries_heart = false
	sim.tension = 0.0
	sim.count("heart")
	if sim.goal_layer == DemoRules.LAST_LAYER:
		sim.win(BONUS)
