class_name BeatRow
extends RefCounted
## A row of beats the heart of the Living mine knocks, and he knocks it back: on which side, and how
## long after the one before. See JourneyEar.

enum Out { NOTHING, BEAT, KNOCK, RIGHT, WRONG }

## Ticks before the first beat and after the last one, and those of a short and of a long one.
const LEAD: int = 34
const TAIL: int = 24
const SHORT: int = 24
const LONG: int = 48
## How far off he may be, as a share of the time between two beats.
const SLACK: float = 0.4
## Ticks he has for the first knock and, where the time does not count, for every other one.
const PATIENCE: int = 480
const LONGEST: int = 12

## Side of every beat: 0 left, 1 right, 2 down. Ticks from the beat before to this one.
var sides: PackedInt32Array = PackedInt32Array()
var gaps: PackedInt32Array = PackedInt32Array()
## Whether the time between two knocks counts.
var strict: bool = true
var listens: bool = false
var clock: int = 0
## Beats that were played, and the ticks of his knocks since the first one.
var played: int = 0
var knocked: PackedInt32Array = PackedInt32Array()


## A new row. far: how many drums there are.
func write(rng: SimRng, many: int, far: int, in_time: bool) -> void:
	strict = in_time
	sides.clear()
	gaps.clear()
	for beat: int in many:
		var side: int = rng.range_int(0, far - 1)
		if beat > 1 and side == sides[-1] and side == sides[-2]:
			side = (side + 1) % far
		sides.append(side)
		var long: bool = rng.chance(0.5)
		if beat > 2 and gaps[-1] == gaps[-2]:
			long = gaps[-1] == SHORT
		gaps.append(0 if beat == 0 else (LONG if long else SHORT))
	again()


## From the start: the heart knocks it once more.
func again() -> void:
	listens = false
	clock = 0
	played = 0
	knocked.clear()


## Without a sound: he has it in his head.
func ask() -> void:
	again()
	listens = true
	played = sides.size()


func many() -> int:
	return sides.size()


## Tick of a beat, counted from the first one.
func time_of(beat: int) -> int:
	var sum: int = 0
	for at: int in range(1, beat + 1):
		sum += gaps[at]
	return sum


## knock: the side he strikes in this tick, -1 for none.
func tick(knock: int) -> Out:
	clock += 1
	if many() == 0:
		return Out.NOTHING
	if not listens:
		return _play()
	if knock >= 0:
		return _hear(knock)
	var late: bool = clock > PATIENCE
	if strict and not knocked.is_empty():
		late = _since() > _most(knocked.size())
	return Out.WRONG if late and not knocked.is_empty() else Out.NOTHING


func _play() -> Out:
	if played < many() and clock >= LEAD + time_of(played):
		played += 1
		return Out.BEAT
	if clock >= LEAD + time_of(many() - 1) + TAIL:
		listens = true
		clock = 0
	return Out.NOTHING


func _since() -> int:
	return clock - knocked[-1]


func _most(beat: int) -> int:
	return ceili(float(gaps[beat]) * (1.0 + SLACK))


func _hear(knock: int) -> Out:
	var beat: int = knocked.size()
	if knock != sides[beat]:
		return Out.WRONG
	if strict and beat > 0:
		var least: int = floori(float(gaps[beat]) * (1.0 - SLACK))
		if _since() < least or _since() > _most(beat):
			return Out.WRONG
	if beat == 0:
		clock = 0
	knocked.append(clock)
	if not strict:
		clock = 1
		knocked[beat] = 1
	return Out.RIGHT if knocked.size() == many() else Out.KNOCK


## What the bot strikes in this tick, -1 for nothing.
func answer() -> int:
	if not listens or knocked.size() >= many():
		return -1
	if knocked.is_empty():
		return sides[0] if clock >= 16 else -1
	var gap: int = gaps[knocked.size()] if strict else 14
	return sides[knocked.size()] if _since() >= gap - 1 else -1


func save() -> Dictionary:
	return {"sides": Array(sides), "gaps": Array(gaps), "strict": strict, "asks": listens}


## A list out of a save, every number from 0 to most.
static func numbers(value: Variant, most: int) -> PackedInt32Array:
	var all: PackedInt32Array = Loose.amounts(value, mini(Loose.list(value).size(), LONGEST))
	for at: int in all.size():
		all[at] = mini(all[at], most)
	return all


func restore(data: Dictionary) -> void:
	sides = numbers(data.get("sides", []), 2)
	gaps = numbers(data.get("gaps", []), LONG)
	if gaps.size() != sides.size():
		sides.clear()
		gaps.clear()
	strict = data.get("strict", true) == true
	if data.get("asks", false) == true:
		ask()
	else:
		again()
