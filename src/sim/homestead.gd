class_name Homestead
extends RefCounted
## What the player has had built in the yard, see HomeTable, and how many trips ago: a garden
## grows while he is below. Part of the Profile. It changes no rule of the mine.

## Trips since each thing came, by its id.
var built: Dictionary[StringName, int] = {}
## The color of the roof, 0 for the old red.
var roof: int = 0


static func from_dict(source: Variant) -> Homestead:
	var home: Homestead = Homestead.new()
	var data: Dictionary = Loose.dict(source)
	var things: Dictionary = Loose.dict(data.get("built", {}))
	for id: StringName in HomeTable.IDS:
		if things.has(String(id)):
			home.built[id] = maxi(Loose.whole(things[String(id)]), 0)
	if home.has(HomeTable.PAINT):
		home.roof = clampi(Loose.whole(data.get("roof", 0)), 0, HomeTable.ROOFS - 1)
	return home


func to_dict() -> Dictionary:
	var things: Dictionary = {}
	for id: StringName in built:
		things[String(id)] = built[id]
	return {"built": things, "roof": roof}


func has(id: StringName) -> bool:
	return built.has(id)


func trips(id: StringName) -> int:
	return built.get(id, 0)


## The keeper has it on his list: the miner was deep enough to care for such things.
static func is_offered(profile: Profile, id: StringName) -> bool:
	return profile.home.has(id) or profile.deepest_layer >= HomeTable.LAYERS[id]


## There is something on the list at all.
static func is_open(profile: Profile) -> bool:
	return HomeTable.IDS.any(func(id: StringName) -> bool: return is_offered(profile, id))


static func can_buy(profile: Profile, id: StringName) -> bool:
	if not HomeTable.is_valid(id) or profile.home.has(id) or not is_offered(profile, id):
		return false
	return profile.money >= HomeTable.price(id)


static func buy(profile: Profile, id: StringName) -> bool:
	if not can_buy(profile, id) or not profile.pay(HomeTable.price(id)):
		return false
	profile.home.built[id] = 0
	if id == HomeTable.PAINT:
		profile.home.roof = 1
	return true


## Another color for a roof that was paid for: as often as he likes, for nothing.
func repaint() -> bool:
	if not has(HomeTable.PAINT):
		return false
	roof = (roof + 1) % HomeTable.ROOFS
	return true


## The cheapest thing he could still have built, empty when there is none.
static func next_wish(profile: Profile) -> StringName:
	for id: StringName in HomeTable.IDS:
		if not profile.home.has(id) and is_offered(profile, id):
			return id
	return &""


func trip_over() -> void:
	for id: StringName in built:
		built[id] += 1
