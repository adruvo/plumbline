class_name MineHeart
extends RefCounted
## The finale: the heart of the mine is hooked to the cable and has to come up on it. Every
## tile the winch pulls strains the cable, every bend strains it more, a rest lets it
## recover, and each heartbeat jerks at it. At full strain the cable parts and the heart
## sinks back. Under that load a cable saws through any rock it bends around, so the way
## gets straighter while it holds. Static functions on a MineSim.

## Rows over the heart from which he is told that his cable is too short for it.
const CLOSE: int = 24
## The winch takes this many times longer per tile.
const SLOW: float = 5.0
## Extra bite of a loaded cable at every bend.
const SAW: int = 3
const STRAIN_WARN: float = 0.7
## He is warned sooner where one more pull would part the cable, but never before this.
const WARN_LEAST: float = 0.34
const WARN_ROOM: float = 0.06
## Strain left when a sheath held the last strand.
const AFTER_SHEATH: float = 0.5
const BONUS: int = 8000
## Share of a rest that is left while a beast holds the cable.
const HELD_REST: float = 0.4


## The nature whose heart lies here. Every heart is the heavy one until that hangs in the yard, and
## in the mines that are not of a career.
static func kind(sim: MineSim) -> int:
	if DrumRules.is_here(sim):
		return DrumRules.heart(sim)
	if sim.goal_layer != DemoRules.LAST_LAYER or not sim.gifts.has(HeartTable.Gift.UNDER):
		return NatureTable.PLAIN
	return sim.world.nature


## Hooks the heart to the cable. True when it is no longer where it lay.
static func take(sim: MineSim) -> bool:
	if sim.cable_cut:
		return false
	sim.heart = HeartRule.of(sim)
	if not sim.heart.take(sim):
		return true
	RigHands.gather(sim)
	sim.carries_heart = true
	HunterPack.hook(sim)
	sim.tension = 0.0
	sim.count("hooked")
	sim.tally.erase("drum_heart")
	sim.emit(MineSim.Ev.HEART_TAKEN, sim.cell)
	return true


## Tiles of cable he lacks to get to the heart from here, 0 when it is enough or he is far from it.
static func missing(sim: MineSim) -> int:
	var home: int = MineWorld.index(sim.heart_home.x, sim.heart_home.y)
	var off: Vector2i = (sim.heart_home - sim.cell).abs()
	if sim.cable_cut or off.y > CLOSE or not sim.items.has(home):
		return 0
	return maxi(ceili(sim.cable_used() + float(off.x + off.y) - MineCable.reach(sim)), 0)


static func update(sim: MineSim) -> void:
	if not sim.carries_heart:
		sim.tension = 0.0
		return
	if DrumRules.is_here(sim):
		DrumRules.turn(sim)
	sim.heart.tick(sim)
	if not sim.carries_heart:
		return
	var before: float = sim.tension
	if sim.move_left > 0:
		sim.tension += pull(sim) / float(Loadout.TICKS_PER_SECOND)
	else:
		# A rest helps little while something hangs on the cable too, but it never stops helping.
		var share: float = HELD_REST if HunterPack.holds(sim) else 1.0
		var eased: float = sim.heart.rest(sim) * share / float(Loadout.TICKS_PER_SECOND)
		sim.tension = maxf(sim.tension - eased, 0.0)
	_judge(sim, before)


## Strain one second of pulling adds, with the way the cable runs right now.
static func pull(sim: MineSim) -> float:
	var share: float = PaidHelp.HARNESS_PULL if sim.tally.has("harness") else 1.0
	return share * weight(sim) * (sim.heart.pull(sim) + HunterPack.strain(sim))


## Every further heart is stronger than the one before; but one that sank back is tired from it.
static func weight(sim: MineSim) -> float:
	var lost: int = sim.tally.get("heart_lost", 0)
	var much: float = HeartTable.WEIGHT[clampi(sim.gifts.size(), 0, HeartTable.COUNT - 1)]
	return much * (1.0 - HeartTable.TIRED * float(mini(lost, HeartTable.TIRES)))


## A beat of the heart jerks at the cable.
static func kick(sim: MineSim) -> void:
	if sim.carries_heart:
		sim.heart.beat(sim)


## Something pulls at the cable all at once.
static func jerk(sim: MineSim, strain: float) -> void:
	if not sim.carries_heart:
		return
	var before: float = sim.tension
	sim.tension = maxf(sim.tension + strain * (weight(sim) if strain > 0.0 else 1.0), 0.0)
	_judge(sim, before)


## Strain from which one more pull of this heart that he does not stand parts the cable: there the
## mark on the dial is, and there he is warned.
static func edge(sim: MineSim) -> float:
	var left: float = 1.0 - WARN_ROOM - sim.heart.looms(sim) * weight(sim)
	return clampf(left, WARN_LEAST, STRAIN_WARN)


static func _judge(sim: MineSim, before: float) -> void:
	sim.peak("tension_peak", int(minf(sim.tension, 1.0) * 100.0))
	var warns: float = edge(sim)
	if before < warns and sim.tension >= warns:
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
	won(sim)


static func won(sim: MineSim) -> void:
	sim.count("heart")
	if sim.goal_layer == DemoRules.LAST_LAYER:
		var bonus: int = BONUS / 4 if sim.tally.has(Journey.EXPEDITION) else BONUS
		sim.win(DrumRules.BONUS if DrumRules.is_here(sim) else bonus)
