class_name GreatWinch
extends RefCounted
## The wheel in the yard with a hook for each of the seven hearts, see docs/hearts.md. What hangs in
## it opens something for good. Static functions on a Profile; MineSim.gifts is what a mine knows.

const HEIRLOOMS: int = 2
## Counter of a mine: the Clinging heart has held the cable once.
const HELD: String = "wheel_held"


static func has(profile: Profile, heart: int) -> bool:
	return profile.hearts > 0 if heart == NatureTable.PLAIN else profile.natures_won.has(heart)


static func count(profile: Profile) -> int:
	return gifts(profile).size()


## The gifts have the numbers of the hearts that bring them.
static func gifts(profile: Profile) -> PackedInt32Array:
	var all: PackedInt32Array = PackedInt32Array()
	for heart: int in HeartTable.COUNT:
		if has(profile, heart):
			all.append(heart)
	return all


## What the wheel shows: the hearts, and the Old Drum on its axle as one more.
static func hooks(profile: Profile) -> PackedInt32Array:
	var all: PackedInt32Array = gifts(profile)
	if profile.drums > 0:
		all.append(HeartTable.COUNT)
	return all


static func missing(profile: Profile) -> PackedInt32Array:
	var all: PackedInt32Array = PackedInt32Array()
	for heart: int in HeartTable.COUNT:
		if not has(profile, heart):
			all.append(heart)
	return all


## The kind of mine one of the three charts leads to: the one he has set the hook for once he has
## the whole map, else one whose heart he has not. -1 when any will do.
static func wish(profile: Profile) -> int:
	if has(profile, HeartTable.Gift.MAP) and profile.wish > 0:
		return profile.wish
	var left: PackedInt32Array = missing(profile)
	left.erase(NatureTable.PLAIN)
	left.erase(profile.last_nature)
	if left.is_empty():
		return -1
	return left[posmod(profile.chart_seed + profile.descents, left.size())]


## Chooses the mine of the next charts, or lets go of the choice. False without the whole map.
static func set_wish(profile: Profile, nature: int) -> bool:
	if not has(profile, HeartTable.Gift.MAP) or nature <= 0 or nature >= NatureTable.COUNT:
		return false
	profile.wish = -1 if profile.wish == nature else nature
	return true


## A mine is about to begin: what hangs in the yard goes down with him.
static func open(profile: Profile, sim: MineSim) -> void:
	sim.gifts = gifts(profile)
	if profile.drums > 0:
		sim.tally[DrumRules.UP] = 1
	if profile.twists > 0:
		sim.tally[TwistRules.HAD] = profile.twists
	JourneyTries.begin(sim, profile)
	Journey.begin(sim)
	if not sim.gifts.has(HeartTable.Gift.HEIRLOOM) or not sim.offer.is_empty():
		return
	var kept: PackedInt32Array = PackedInt32Array()
	for relic: int in profile.heirlooms:
		if not sim.relics.has(relic):
			kept.append(relic)
	if kept.size() == 1:
		MineItems.grant_relic(sim, kept[0])
	elif kept.size() > 1:
		sim.offer = kept
		sim.emit(MineSim.Ev.OFFER, sim.cell, kept[0])


## A mine is over: the last relics he carried may come along into the next one.
static func close(profile: Profile, sim: MineSim) -> void:
	var kept: PackedInt32Array = PackedInt32Array()
	for at: int in range(sim.relics.size() - 1, -1, -1):
		if RelicTable.is_found(sim.relics[at]) and kept.size() < HEIRLOOMS:
			kept.append(sim.relics[at])
	profile.heirlooms = kept
	JourneyTries.close(sim, profile)
	profile.twists |= Loose.whole(sim.tally.get(TwistRules.HAD, 0))
	if sim.world.nature == profile.wish and sim.state == MineSim.State.WON:
		profile.wish = -1


## The Clinging heart holds on: once in every mine the cable does not part. True when it held now.
static func holds(sim: MineSim) -> bool:
	if not sim.gifts.has(HeartTable.Gift.GRIP) or sim.tally.has(HELD):
		return false
	sim.count(HELD)
	return true


## The cable after this one of those he owns, -1 where he cannot change it.
static func next_cable(profile: Profile, sim: MineSim) -> int:
	var winch: bool = sim.anchor != MineSim.ANCHOR and sim.at_base()
	if not winch or not sim.gifts.has(HeartTable.Gift.CABLES) or sim.carries_heart:
		return -1
	var owned: PackedInt32Array = PackedInt32Array()
	for type: int in CableTable.COUNT:
		if profile.owns_cable(type):
			owned.append(type)
	if owned.size() < 2:
		return -1
	return owned[(owned.find(sim.cable) + 1) % owned.size()]


static func change_cable(profile: Profile, sim: MineSim) -> bool:
	var next: int = next_cable(profile, sim)
	if next < 0:
		return false
	sim.cable = next
	MineItems.refit(sim)
	MineCable.restring(sim, sim.anchor)
	sim.restock()
	return true
