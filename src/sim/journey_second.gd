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
}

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
]
const SECOND: float = 1.0 / float(Loadout.TICKS_PER_SECOND)

var number: int = 0


static func of(kind_of_it: int) -> JourneySecond:
	var made: JourneySecond = _of_faulted(kind_of_it)
	if made == null:
		made = _of_drowned(kind_of_it)
	return made if made != null else _of_iron(kind_of_it)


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


## Have and need, for the panel.
func progress(_way: Journey) -> Vector2i:
	return Vector2i.ZERO


func save() -> Dictionary:
	return {}


func restore(_data: Dictionary) -> void:
	pass


func _tell(sim: MineSim, at: Vector2i, what: Journey.Second, value: int = 0) -> void:
	Journey.tell(sim, at, Journey.Sign.SECOND, what + value * Journey.SECOND_STEP)
