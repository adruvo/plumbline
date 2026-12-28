class_name DemoRules
extends RefCounted
## What the free version may do: the whole first mine down to its heart. When that is up, the
## demo is over (is_over), and all he has goes on in the full game.

const DEMO_CABLES: int = 2
const DEMO_CONTRACTS: int = 4
## The Ember Hall, where the daily dig ends for everybody.
const WALL_LAYER: int = 3
## The goal of a whole mine: the heart under layer 5, brought up to the Living Hall.
const LAST_LAYER: int = 6
## The goal layer of an endless mine: the next round starts under its bottom.
const ENDLESS: int = 8


## The layer that ends a descent as a win. The daily dig ends at the hall, so one leaderboard
## holds comparable runs.
static func goal_layer(daily: bool) -> int:
	return WALL_LAYER if daily else LAST_LAYER


## The first heart is up: every win after it ends on the last page of the demo as well.
static func is_over(hearts: int, full_game: bool) -> bool:
	return not full_game and hearts > 0


## Harder shifts, the weekly dig, charts and starts below belong to the full game.
static func deep_modes_allowed(full_game: bool) -> bool:
	return full_game


static func cable_allowed(cable: int, full_game: bool) -> bool:
	return CableTable.is_valid(cable) and (full_game or cable < DEMO_CABLES)


static func contract_allowed(contract: int, full_game: bool) -> bool:
	return contract >= 0 and (full_game or contract < DEMO_CONTRACTS)
