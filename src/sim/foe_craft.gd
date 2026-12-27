class_name FoeCraft
extends RefCounted
## What MineBot does about the beasts, see HunterPack: the answers a player finds. Static functions
## on a MineSim.

## Tiles from which it pays to stand still.
const STILL_REACH: float = 7.0
const STILL_AIR: float = 0.5
## Slack the eel may take before he tears himself loose.
const EEL_MOST: float = 4.0
## Steps to the warden from which he rides up at it.
const WARDEN_NEAR: int = 9


static func calls_for_a_tone(sim: MineSim) -> bool:
	if sim.tales.stitches.size() >= 3:
		return true
	for beast: MineHunter in HunterPack.both(sim):
		if beast.mood == MineHunter.Mood.HOLD and not _has_better(sim, beast):
			return true
	return false


## Iron or the winch finishes this one, the hammer would only shake it.
static func _has_better(sim: MineSim, beast: MineHunter) -> bool:
	if beast.kind == HunterTable.Kind.CRAB or beast.kind == HunterTable.Kind.WARDEN:
		return true
	return beast.kind == HunterTable.Kind.SALAMANDER and sim.pitons_left > 0


## The salamander runs down to him, or the mole digs towards slack cable: a piton stops both.
static func calls_for_iron(sim: MineSim) -> bool:
	for beast: MineHunter in HunterPack.both(sim):
		var last: int = sim.rope.kinds[sim.rope.kinds.size() - 1]
		if last == CableRope.PITON:
			return false
		if beast.kind == HunterTable.Kind.SALAMANDER and beast.mood == MineHunter.Mood.HOLD:
			return true
		if beast.kind == HunterTable.Kind.MOLE and beast.mood == MineHunter.Mood.SEEK:
			return sim.pitons_left > 1
	return false


## On every third trip he remembers what the keeper said: stand still and it forgets you.
static func holds_still(bot: MineBot, sim: MineSim) -> bool:
	if (
		bot.fear <= 0.0
		or sim.tales.trip % 3 != 0
		or sim.air_fraction() < STILL_AIR
		or sim.carries_heart
	):
		return false
	for beast: MineHunter in HunterPack.both(sim):
		if beast.habit.feels(sim, beast):
			# In the water of the eel that is no good.
			return false
		if beast.mood == MineHunter.Mood.SEEK and beast.lure.x < 0:
			if beast.habit.goal(sim, beast) != MineHunter.NOWHERE:
				return Vector2(beast.at).distance_to(Vector2(sim.cell)) < STILL_REACH
	return false


## It is about to strike and he saw it come. In the water he sees it on every other trip only.
static func sees(sim: MineSim, beast: MineHunter) -> bool:
	return beast.kind != HunterTable.Kind.EEL or sim.tales.trip % 2 == 0


static func pulls_free(bot: MineBot, sim: MineSim) -> bool:
	if bot.fear <= 0.0:
		return false
	for beast: MineHunter in HunterPack.both(sim):
		if beast.kind == HunterTable.Kind.EEL and beast.mood == MineHunter.Mood.HOLD:
			return beast.habit.keeps() >= EEL_MOST or sim.cable_left() < 2.0
		if beast.mood != MineHunter.Mood.HOLD:
			continue
		if beast.kind == HunterTable.Kind.CRAB:
			return true
		if beast.kind == HunterTable.Kind.WARDEN and beast.gap_to(sim.cell) <= WARDEN_NEAR:
			return true
	return false
