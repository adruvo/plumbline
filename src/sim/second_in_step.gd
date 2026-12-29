class_name SecondInStep
extends SecondSwing
## Hollow, second gulf, and then: a lantern swings by itself, on a long chain or on a short one. He
## swings in step with it for a while: how fast he swings is how much cable he has out.

## Row the lantern swings from in every round: as long as its chain is, he has to hang.
const LENGTHS: PackedInt32Array = [6, 11, 8, 12, 7, 10]
const WIDE: float = 2.6
## How near he has to stay, for how long, and how fast it is forgotten when he falls out of step.
const NEAR: float = 1.15
const HOLDS: int = 230
const FORGETS: int = 2

var round_at: int = 0
var phase: float = 0.0
var held: int = 0


func kind() -> int:
	return Kind.IN_STEP


func length() -> int:
	return LENGTHS[mini(round_at, LENGTHS.size() - 1)]


func lantern_at() -> float:
	return WIDE * sin(phase)


func is_in_step(swing: JourneySwing) -> bool:
	return absf(off(swing) - lantern_at()) <= NEAR


func update(sim: MineSim, way: Journey) -> bool:
	phase = fposmod(phase + pace(float(length())) * SECOND, TAU)
	return super(sim, way)


func swings(sim: MineSim, swing: JourneySwing) -> bool:
	# Who hangs still is near it twice in every swing: that is no step.
	var moves: bool = width(swing, sim) > WIDE * 0.5
	held = held + 1 if moves and is_in_step(swing) else maxi(held - FORGETS, 0)
	if held < HOLDS:
		return false
	held = 0
	round_at += 1
	_tell(sim, sim.cell, Journey.Second.HIT, round_at)
	return round_at >= Journey.eased(sim, LENGTHS.size())


func goal(_sim: MineSim, way: Journey) -> Vector2i:
	return Vector2i(Journey.SHAFT, way.places[number].y + length())


## Towards where the lantern is going to be a moment from now.
func press(_sim: MineSim, way: Journey) -> Vector2i:
	var swing: JourneySwing = way as JourneySwing
	var its: float = WIDE * cos(phase) * pace(float(length()))
	var lack: float = (lantern_at() - off(swing)) * 1.2 + (its - swing.speed) * 0.7
	return Vector2i.ZERO if absf(lack) < 0.35 else Vector2i(int(signf(lack)), 0)


func progress(_way: Journey) -> Vector2i:
	return Vector2i(round_at, LENGTHS.size())


func save() -> Dictionary:
	return {"round": round_at, "phase": phase}


func restore(data: Dictionary) -> void:
	round_at = clampi(Loose.whole(data.get("round", 0)), 0, LENGTHS.size() - 1)
	phase = fposmod(Loose.number(data.get("phase", 0.0)), TAU)
