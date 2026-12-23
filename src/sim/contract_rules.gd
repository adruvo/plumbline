class_name ContractRules
extends RefCounted
## Starts the mine of a contract and judges it from the counters of the sim. Static.

enum Status { OPEN, DONE, FAILED }


static func start(contract: int) -> MineSim:
	var wanted: PackedInt32Array = PackedInt32Array()
	var raw: Variant = ContractTable.LIST[contract].get("rooms", [])
	if raw is Array:
		var list: Array = raw
		wanted = PackedInt32Array(list)
	var strongbox: bool = ContractTable.LIST[contract].get("strongbox", false) == true
	var world_seed: int = ContractTable.number(contract, "seed")
	var nature: int = ContractTable.number(contract, "nature", -1)
	var world: MineWorld = (
		MineWorld.generate(world_seed, wanted, strongbox)
		if nature < 0
		else MineWorld.generate_charted(world_seed, nature, wanted, true)
	)
	var cable: int = ContractTable.number(contract, "cable")
	var kit: Dictionary = ContractTable.table(contract, "kit")
	var sim: MineSim = MineSim.new(world_seed, kit, world, cable)
	# No layer ends a contract, only the gate does when it is the goal.
	sim.goal_layer = (
		4 if ContractTable.table(contract, "need").has("gate") else MineSnapshot.NO_GOAL
	)
	var lent: Array = ContractTable.LIST[contract].get("relics", [])
	for relic: int in lent:
		MineItems.grant_relic(sim, relic)
	sim.events.clear()
	# From layer 3 on a contract begins at the winch above its layer.
	var layer: int = ContractTable.number(contract, "layer")
	if layer >= 3:
		sim.begin_at_station(layer - 2)
	return sim


## True once the player has been deep enough to be offered this contract.
static func is_unlocked(contract: int, deepest_layer: int) -> bool:
	return ContractTable.number(contract, "layer") <= maxi(deepest_layer, 1)


static func status(contract: int, sim: MineSim) -> Status:
	var caps: Dictionary = ContractTable.table(contract, "cap")
	for key: String in caps:
		var most: int = caps[key]
		if value(sim, key) > most:
			return Status.FAILED
	if is_complete(contract, sim):
		return Status.DONE
	if sim.state != MineSim.State.PLAYING:
		return Status.FAILED
	var dives: int = ContractTable.number(contract, "dives")
	if dives > 0 and sim.dives >= dives:
		return Status.FAILED
	if ContractTable.number(contract, "seconds") > 0 and seconds_left(contract, sim) <= 0:
		return Status.FAILED
	return Status.OPEN


static func is_complete(contract: int, sim: MineSim) -> bool:
	var needs: Dictionary = ContractTable.table(contract, "need")
	for key: String in needs:
		var wanted: int = needs[key]
		if value(sim, key) < wanted:
			return false
	return true


static func value(sim: MineSim, key: String) -> int:
	return sim.tally.get(key, 0)


## Seconds left on the clock, -1 when the contract has none.
static func seconds_left(contract: int, sim: MineSim) -> int:
	var limit: int = ContractTable.number(contract, "seconds")
	if limit <= 0:
		return -1
	return maxi(limit - sim.ticks / Loadout.TICKS_PER_SECOND, 0)


## Dives left, -1 when there is no limit.
static func dives_left(contract: int, sim: MineSim) -> int:
	var limit: int = ContractTable.number(contract, "dives")
	return maxi(limit - sim.dives, 0) if limit > 0 else -1


## (done, wanted) of the first thing the contract asks for.
static func progress(contract: int, sim: MineSim) -> Vector2i:
	var needs: Dictionary = ContractTable.table(contract, "need")
	for key: String in needs:
		var wanted: int = needs[key]
		return Vector2i(mini(value(sim, key), wanted), wanted)
	return Vector2i.ZERO


## (used, allowed) of the limit on a counter, x is -1 when there is none.
static func cap(contract: int, sim: MineSim) -> Vector2i:
	var caps: Dictionary = ContractTable.table(contract, "cap")
	for key: String in caps:
		var most: int = caps[key]
		return Vector2i(value(sim, key), most)
	return Vector2i(-1, 0)
