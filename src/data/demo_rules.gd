class_name DemoRules
extends RefCounted
## What the free version may do. The wall stands at the Ember Hall, the top of layer 3.

const DEMO_CABLES: int = 2
const DEMO_CONTRACTS: int = 4
const WALL_LAYER: int = 3
const LAST_LAYER: int = 4


## The layer that ends a descent as a win. The daily dig ends at the hall for everybody,
## so one leaderboard holds comparable runs.
static func goal_layer(full_game: bool, daily: bool) -> int:
	return LAST_LAYER if full_game and not daily else WALL_LAYER


static func cable_allowed(cable: int, full_game: bool) -> bool:
	return CableTable.is_valid(cable) and (full_game or cable < DEMO_CABLES)


static func contract_allowed(contract: int, full_game: bool) -> bool:
	return contract >= 0 and (full_game or contract < DEMO_CONTRACTS)
