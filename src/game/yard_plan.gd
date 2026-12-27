class_name YardPlan
extends RefCounted
## What the yard over the mine shows of a player: every part from the shop, every cable, the
## relics, the hearts, the depth record and the wealth of the town, and who lives there because
## of it. Read from the profile and never written back: the yard is a picture of what was
## earned and changes no rule. The hour and the weather go on with every trip.

enum Weather { CLEAR, RAIN, WIND, MIST, SNOW }

const HOURS: int = 5
const DUSK: int = 0
const NIGHT: int = 1
const DAWN: int = 2
const DAY: int = 3
const GOLD: int = 4
## Money earned in all at which the town behind the yard grows by a step.
const TOWN: PackedInt32Array = [150, 1200, 8000, 40000]
## What the sky does, trip after trip. The first trips are clear.
const SKIES: Array[Weather] = [
	Weather.CLEAR,
	Weather.CLEAR,
	Weather.WIND,
	Weather.CLEAR,
	Weather.RAIN,
	Weather.CLEAR,
	Weather.CLEAR,
	Weather.MIST,
	Weather.CLEAR,
	Weather.SNOW,
	Weather.CLEAR,
	Weather.WIND,
	Weather.CLEAR
]
## People from below who come up to stay once he has met them.
const GUESTS: Array[int] = [
	TaleTable.Tale.STOKER, TaleTable.Tale.HERMIT, TaleTable.Tale.CLOCK, TaleTable.Tale.GARDENER
]
const RELICS: StringName = &"relics"
const HEARTS: StringName = &"hearts"
const DEPTH: StringName = &"depth"
const SPOOLS: StringName = &"spools"
const GREAT_WINCH: StringName = &"great_winch"
const TOWN_ID: StringName = &"town"

var levels: Dictionary[StringName, int] = {}
var spools: PackedInt32Array = PackedInt32Array([CableTable.LINE])
var relics: PackedInt32Array = PackedInt32Array()
var hearts: int = 0
## The hearts that hang in the Great Winch.
var hooks: PackedInt32Array = PackedInt32Array()
## Cables that brought a heart up: their colors fly in the yard.
var banners: PackedInt32Array = PackedInt32Array()
## The depth record in metres, 0 for none.
var depth: int = 0
var layer: int = 1
var town: int = 0
## Mines finished: with the trips of this one they turn the day.
var descents: int = 0
## Somebody was brought up alive, see TripDealer.
var rescued: bool = false
## What he has had built, with the trips since then, and the color of the roof.
var home: Dictionary[StringName, int] = {}
var roof: int = 0
## Hunters he has met and got away from, 0 to 4 by their layer.
var hunters: PackedInt32Array = PackedInt32Array()
## People he met below who live in the yard now, as tales of TaleTable.
var guests: PackedInt32Array = PackedInt32Array()


static func of(profile: Profile) -> YardPlan:
	var plan: YardPlan = YardPlan.new()
	for id: StringName in UpgradeTable.IDS:
		plan.levels[id] = profile.level(id)
	plan.spools = profile.cables_owned.duplicate()
	plan.spools.sort()
	plan.relics = profile.relics_seen.duplicate()
	plan.relics.sort()
	plan.hearts = profile.hearts
	plan.hooks = GreatWinch.gifts(profile)
	for cable: int in CableTable.COUNT:
		if profile.cable_shift[cable] >= 0:
			plan.banners.append(cable)
	plan.depth = profile.best_depth
	plan.layer = profile.deepest_layer
	plan.town = town_of(profile.total_sold)
	plan.descents = profile.descents
	plan.rescued = profile.rescued
	plan.home = profile.home.built.duplicate()
	plan.roof = profile.home.roof
	for layer: int in range(1, 6):
		if profile.tales_known.has(TaleTable.hunter_of(layer)):
			plan.hunters.append(layer - 1)
	for tale: int in GUESTS:
		if profile.tales_known.has(tale):
			plan.guests.append(tale)
	return plan


## How far the town has grown, 0 to TOWN.size().
static func town_of(sold: int) -> int:
	var step: int = 0
	while step < TOWN.size() and sold >= TOWN[step]:
		step += 1
	return step


func level(id: StringName) -> int:
	return levels.get(id, 0)


## How much of a thing stands there, so that a change can be seen: 0 for nothing.
func amount(id: StringName) -> int:
	match id:
		RELICS:
			return relics.size()
		HEARTS:
			return hearts
		GREAT_WINCH:
			return hooks.size()
		DEPTH:
			return layer if depth > 0 else 0
		SPOOLS:
			return spools.size() - 1
		TOWN_ID:
			return town
	if HomeTable.is_valid(id):
		return 1 if has_home(id) else 0
	return level(id)


static func things() -> Array[StringName]:
	var all: Array[StringName] = UpgradeTable.IDS.duplicate()
	all.append_array([RELICS, HEARTS, DEPTH, SPOOLS, TOWN_ID, GREAT_WINCH])
	all.append_array(HomeTable.IDS)
	return all


## What is new or larger here than it was before.
func grown_since(before: YardPlan) -> Array[StringName]:
	var grown: Array[StringName] = []
	for id: StringName in things():
		if amount(id) > before.amount(id):
			grown.append(id)
	return grown


## How full the yard is: 0 bare .. 1 with everything there is to buy and to find.
func fullness() -> float:
	var most: int = spools.size() - 1 + mini(relics.size(), 12) + mini(hearts, 1) * 3
	var all: int = CableTable.COUNT - 1 + 12 + 3
	for id: StringName in UpgradeTable.IDS:
		most += level(id)
		all += UpgradeTable.max_level(id)
	return clampf(float(most) / float(all), 0.0, 1.0)


## Who is about in the yard, by the things that brought them here.
func has_smith() -> bool:
	return level(UpgradeTable.DRILL) >= 2


## The man who was behind the rock carries for the yard. Whoever let him sit there gets another
## one when the town has grown.
func has_porter() -> bool:
	return rescued or town >= 3


func has_scholar() -> bool:
	return relics.size() >= 3


func has_children() -> bool:
	return town >= 2


func has_home(id: StringName) -> bool:
	return home.has(id)


func has_guest(tale: TaleTable.Tale) -> bool:
	return guests.has(tale)


## How far the winch house is mended: 0 a shack .. 3 with a room under the roof. It goes with
## the town; nobody paints a roof with holes in it.
func care() -> int:
	return maxi(mini(town, 3), 2 if has_home(HomeTable.PAINT) else 0)


## Hens in the yard, a few more as it gets richer.
func hens() -> int:
	return mini(town, 3)


## The hour before this trip, dusk for the very first one. It only ever grows, SkyHour wraps it.
func hour(trips: int) -> float:
	return float(descents * 2 + trips)


func weather(trips: int) -> Weather:
	return SKIES[posmod(descents * 4 + trips, SKIES.size())]
