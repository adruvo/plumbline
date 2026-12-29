class_name PlaceRule
extends RefCounted
## What a place of a journey asks for, in the words of its nameplate: for the panel under the purse,
## for the pause, and for the plate again when he has failed twice. The static functions read the
## sim; the counting belongs to MineFeedback.

## The first halves say with these that something went wrong.
const FAILS: Array[Journey.Sign] = [
	Journey.Sign.KNOCK, Journey.Sign.GARBLED, Journey.Sign.BURNS, Journey.Sign.SPILLS
]
## Every so many failures at one thing its rule is said again.
const AGAIN: int = 2

var _fails: Dictionary[String, int] = {}


## The place he is in and has not solved, -1 for none.
static func here(sim: MineSim) -> int:
	var number: int = sim.journey.place_at(sim.cell)
	return -1 if number < 0 or sim.journey.is_done(number) else number


## The key of its name, or of its second half. Empty outside.
static func name_key(sim: MineSim) -> String:
	var number: int = here(sim)
	if number < 0:
		return ""
	var second: JourneySecond = sim.journey.second
	if second != null and second.number == number:
		return second.key()
	return RoomTable.name_key(sim.journey.rooms()[number])


static func text_key(sim: MineSim) -> String:
	var name_of_it: String = name_key(sim)
	return "" if name_of_it.is_empty() else name_of_it + "_TEXT"


## The first place on the way down that is not solved, -1 when all of them are.
static func next(sim: MineSim) -> int:
	return sim.journey.done.find(0)


## Rows to it, or to the heart once every place is solved.
static func rows_to_next(sim: MineSim) -> int:
	var number: int = next(sim)
	var row: int = sim.world.heart.y if number < 0 else sim.journey.places[number].y
	return maxi(row - sim.cell.y, 0)


## Name and rule for the pause: of the heart on his cable or of the place he is in. Two empty
## texts when there is nothing to say.
static func for_pause(sim: MineSim) -> PackedStringArray:
	var title: String = name_key(sim)
	var rule: String = text_key(sim)
	if sim.carries_heart:
		title = HeartTable.name_key(MineHeart.kind(sim))
		rule = sim.journey.rule_key(sim)
	if title.is_empty():
		return PackedStringArray(["", ""])
	return PackedStringArray([_tr(title), _tr(rule)])


## Something went wrong where he is.
func failed(to: MineFeedback) -> void:
	var title: String = name_key(to.sim)
	if title.is_empty():
		return
	var times: int = _fails.get(title, 0) + 1
	_fails[title] = times
	if times % AGAIN == 0:
		var rule: String = _tr(text_key(to.sim))
		to.voice.banner(_tr(title), rule, JourneyFeedback.BRASS, MineVoice.Rank.RULE)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
