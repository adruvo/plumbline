class_name RigTable
extends RefCounted
## The numbers of the rigging, see docs/rigging.md: what the miner builds from his own cable.

## Its line in the levels of a profile. Nobody sells it: every piece is found in the mine.
const ID: StringName = &"rig"
const HITCH: int = 1
const HOIST: int = 2
const WEIGHT: int = 3
const LAST: int = 3
## Irons that come with every piece, on top of the pitons.
const IRONS: PackedInt32Array = [0, 2, 3, 4]
## Coins for a new iron in place of one that went with a line, by the layer it went in.
const IRON_PRICE: PackedInt32Array = [15, 80, 1300, 1400, 1600]
## Fixed lines one winch can hold, and tiles of live cable it takes to tie one.
const MOST_LINES: int = 12
const LEAST: float = 4.0
## Trips in a row without a ride on it after which the winch winds a line in.
const IDLE_TRIPS: int = 2
## Ticks between the two presses that pull in every line at a winch.
const TWICE_TICKS: int = 120

## Share of the time of a step he needs to slide down a line.
const SLIDE: float = 0.5
const SPRING_UP: float = 1.5
const WEIGHT_UP: float = 1.6
## Share of the speed of the winch at which the bag of a runner and of the hoist climb a line.
const RUNNER_SPEED: float = 0.7
const HOIST_SPEED: float = 0.55

## Pieces of ore a weight is made of, and ticks between two bites of the line that carries it.
const WEIGHT_PIECES: int = 8
const SAW_TICKS: int = 60

## Hot cells a line bears without getting hotter.
const HEAT_FREE: float = 4.0
const HEAT_WARN: float = 0.55
## Share of the heat of a line that runs into the live cable hanging from it.
const HEAT_RUNS: float = 0.9
## Threads a line of hemp loses for each bend a ride or a bag runs over, in bends of the winch.
const RIDE_WEAR: float = 14.0
## How fast glands and grubs eat a line, from 0 to EATEN_FULL.
const EATEN_FULL: int = 2100
const EATEN_STEP: int = 1
## What the bite of a hunter does to a line.
const BITE_HEAT: float = 0.6
const CLAMP_TICKS: int = 540
## A root line grows on in this many ticks and costs this share of its length then.
const GROW_TICKS: float = 7200.0
const GROWN_COST: float = 0.5
## Cells of a torn common line that are worth keeping.
const SPLICE_LEAST: int = 4
## Ticks between two looks at one line.
const LOOK_TICKS: int = 12


static func level_of(levels: Dictionary) -> int:
	var raw: Variant = levels.get(String(ID), levels.get(ID, 0))
	if raw is int or raw is float:
		var number: float = raw
		return clampi(int(number), 0, LAST)
	return 0
