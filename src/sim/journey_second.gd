class_name JourneySecond
extends RefCounted
## The second half of a place of a journey: the same thing asks for something else now. It begins
## when the first half is solved, and only when it is done as well the floor opens. It stands still
## while he is not there, and whatever goes wrong in it can be tried again. See docs/journeys.md.

enum Kind {
	NONE,
	THIEVES,
	HOLES,
	SMALL_PANS,
	DIVE,
	EEL,
	TIDE_BELLS,
	CANNON,
	LURE,
	PULSE,
	ODD_ONE,
	FLOOD,
	INGOTS,
	DRIP,
	ROLLING,
	TOAD,
	LEVER,
	PEARLS,
	MARK,
	VOLLEY,
	TOWERS,
	CRATES,
	SLAG,
	LADLE,
	BELLOWS,
	EBB,
	ANVIL,
	QUENCH,
	PLUG,
	STILL,
	ECHO,
	VALVES,
	NERVES,
	FALSE_BEAT,
	BLIND,
	SILENCE,
	MEND,
	LIFT,
	LAMPS,
	IN_STEP,
	CALM,
	ONE_SIDE,
}

## Ticks in it from which on it asks for less, and those until it asks for next to nothing.
const PATIENT: int = 60 * 90
const TIRES: int = 60 * 150
const IDS: PackedStringArray = [
	"none",
	"thieves",
	"holes",
	"small_pans",
	"dive",
	"eel",
	"tide_bells",
	"cannon",
	"lure",
	"pulse",
	"odd_one",
	"flood",
	"ingots",
	"drip",
	"rolling",
	"toad",
	"lever",
	"pearls",
	"mark",
	"volley",
	"towers",
	"crates",
	"slag",
	"ladle",
	"bellows",
	"ebb",
	"anvil",
	"quench",
	"plug",
	"still",
	"echo",
	"valves",
	"nerves",
	"false_beat",
	"blind",
	"silence",
	"mend",
	"lift",
	"lamps",
	"in_step",
	"calm",
	"one_side",
]
const SECOND: float = 1.0 / float(Loadout.TICKS_PER_SECOND)

## Ticks he has been at it.
var spent: int = 0
var number: int = 0


static func of(kind_of_it: int) -> JourneySecond:
	var made: JourneySecond = _of_faulted(kind_of_it)
	if made == null:
		made = _of_drowned(kind_of_it)
	if made == null:
		made = _of_iron(kind_of_it)
	if made == null:
		made = _of_burning(kind_of_it)
	if made == null:
		made = _of_living(kind_of_it)
	return made if made != null else _of_hollow(kind_of_it)


static func _of_hollow(kind_of_it: int) -> JourneySecond:
	match kind_of_it:
		Kind.LAMPS:
			return SecondLamps.new()
		Kind.IN_STEP:
			return SecondInStep.new()
		Kind.CALM:
			return SecondCalm.new()
		Kind.ONE_SIDE:
			return SecondOneSide.new()
	return null


static func _of_faulted(kind_of_it: int) -> JourneySecond:
	match kind_of_it:
		Kind.THIEVES:
			return SecondThieves.new()
		Kind.TOAD:
			return SecondToad.new()
		Kind.HOLES:
			return SecondHoles.new()
		Kind.LEVER:
			return SecondLever.new()
		Kind.SMALL_PANS:
			return SecondSmallPans.new()
		Kind.DRIP:
			return SecondDrip.new()
		Kind.ODD_ONE:
			return SecondOddOne.new()
	return null


static func _of_drowned(kind_of_it: int) -> JourneySecond:
	match kind_of_it:
		Kind.DIVE:
			return SecondDive.new()
		Kind.PEARLS:
			return SecondPearls.new()
		Kind.EEL:
			return SecondEel.new()
		Kind.MARK:
			return SecondMark.new()
		Kind.TIDE_BELLS:
			return SecondTideBells.new()
		Kind.CRATES:
			return SecondCrates.new()
		Kind.FLOOD:
			return SecondFlood.new()
	return null


static func _of_iron(kind_of_it: int) -> JourneySecond:
	match kind_of_it:
		Kind.CANNON:
			return SecondCannon.new()
		Kind.ROLLING:
			return SecondRolling.new()
		Kind.LURE:
			return SecondLure.new()
		Kind.VOLLEY:
			return SecondVolley.new()
		Kind.PULSE:
			return SecondPulse.new()
		Kind.TOWERS:
			return SecondTowers.new()
		Kind.INGOTS:
			return SecondIngots.new()
	return null


static func _of_burning(kind_of_it: int) -> JourneySecond:
	match kind_of_it:
		Kind.SLAG:
			return SecondSlag.new()
		Kind.LADLE:
			return SecondLadle.new()
		Kind.BELLOWS:
			return SecondBellows.new()
		Kind.EBB:
			return SecondEbb.new()
		Kind.ANVIL:
			return SecondAnvil.new()
		Kind.QUENCH:
			return SecondQuench.new()
		Kind.PLUG:
			return SecondPlug.new()
		Kind.LIFT:
			return SecondLift.new()
	return null


static func _of_living(kind_of_it: int) -> JourneySecond:
	match kind_of_it:
		Kind.STILL:
			return SecondStill.new()
		Kind.ECHO:
			return SecondEcho.new()
		Kind.VALVES:
			return SecondValves.new()
		Kind.NERVES:
			return SecondNerves.new()
		Kind.FALSE_BEAT:
			return SecondFalseBeat.new()
		Kind.BLIND:
			return SecondBlind.new()
		Kind.SILENCE:
			return SecondSilence.new()
		Kind.MEND:
			return SecondMend.new()
	return null


## Share of what it asks for that is left after the time he has spent in it. Nobody is kept in one
## place for good.
func patience() -> float:
	return clampf(1.0 - float(spent - PATIENT) / float(TIRES), 0.0, 1.0)


func kind() -> int:
	return Kind.NONE


## How it is called in locale/strings.csv, with _TEXT for what he has to do.
func key() -> String:
	return "JOURNEY_SECOND_" + IDS[kind()].to_upper()


## What the place wants when this is done as well: another Kind, or NONE.
func next() -> int:
	return Kind.NONE


func begin(_sim: MineSim, _way: Journey) -> void:
	pass


## A tick in which he is there. True when it is done.
func update(_sim: MineSim, _way: Journey) -> bool:
	return false


## He went away in the middle of it.
func leaves(_sim: MineSim, _way: Journey) -> void:
	pass


## The place moves him itself: true when nothing else may.
func leads(_sim: MineSim, _way: Journey, _reel: bool) -> bool:
	return false


## Where the bot goes, and what it presses there.
func goal(_sim: MineSim, _way: Journey) -> Vector2i:
	return Vector2i(-1, -1)


func press(_sim: MineSim, _way: Journey) -> Vector2i:
	return Vector2i.ZERO


## Where the bot waits: right here, or in the middle of the place when he comes back to it.
func _here(sim: MineSim, way: Journey) -> Vector2i:
	return sim.cell if way.place_at(sim.cell) == number else way.area(number).get_center()


## The bot pulls with the winch at the goal, for whoever asks for that.
func reels(_sim: MineSim, _way: Journey) -> bool:
	return false


## Have and need, for the panel.
func progress(_way: Journey) -> Vector2i:
	return Vector2i.ZERO


func save() -> Dictionary:
	return {}


func restore(_data: Dictionary) -> void:
	pass


func _tell(sim: MineSim, at: Vector2i, what: Journey.Second, value: int = 0) -> void:
	Journey.tell(sim, at, Journey.Sign.SECOND, what + value * Journey.SECOND_STEP)
