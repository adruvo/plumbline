class_name HeartSnags
extends RefCounted
## Three times on the way up the heart takes hold of the rock and does not let the miner go on. It
## pulls harder and faster then, and lets go after a few pulls that he stood well. For HeartTowing
## and HeartLeaning.

const MANY: int = 3
const FIRST: int = 9
const APART: int = 13
## Pulls he has to stand at every one of them, and how much shorter their time is.
const PULLS: int = 6
const FASTER: float = 0.62

## Those he is through with, and the pulls he stood at this one. at is -1 while nothing holds him.
var past: int = 0
var stood: int = 0
var is_held: bool = false


func tick(sim: MineSim) -> void:
	var risen: int = sim.heart_home.y - sim.cell.y
	if is_held or past >= MANY or risen < FIRST + APART * past or sim.move_left > 0:
		return
	is_held = true
	stood = 0
	Journey.tell(sim, sim.cell, Journey.Sign.SNAG, 1)


## A pull is over. well: he did what it asked for.
func pulled(sim: MineSim, well: bool) -> void:
	if not is_held:
		return
	stood = stood + 1 if well else maxi(stood - 1, 0)
	if stood < PULLS:
		return
	is_held = false
	past += 1
	Journey.tell(sim, sim.cell, Journey.Sign.SNAG)


func share() -> float:
	return FASTER if is_held else 1.0


func save() -> Array:
	return [past, stood, 1 if is_held else 0]


func restore(saved: Array) -> void:
	if saved.size() != 3:
		return
	past = clampi(Loose.whole(saved[0]), 0, MANY)
	stood = clampi(Loose.whole(saved[1]), 0, PULLS - 1)
	is_held = Loose.whole(saved[2]) == 1 and past < MANY
