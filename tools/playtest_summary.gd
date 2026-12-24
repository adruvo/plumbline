class_name PlaytestSummary
extends RefCounted
## Turns the files of the play log (PlaytestLog) into a page of plain words: how long, how far,
## why the player lost, what was bought and where they stopped. Several files of one player are
## one game. It knows no game: every name in it comes out of the log.

const SHORT_ROUND: int = 12
const LONGEST: int = 6

var files: int = 0
var broken: int = 0
var seconds: float = 0.0
var rounds: int = 0
var empty_rounds: int = 0
var wins: int = 0
var best: int = 0
var games: Dictionary[String, int] = {}
var areas: Dictionary[String, float] = {}
var pages: Dictionary[String, float] = {}
var losses: Dictionary[String, int] = {}
var setbacks: Dictionary[String, int] = {}
var notes: Dictionary[String, int] = {}
var ended_by: Dictionary[String, int] = {}
var bought: PackedStringArray = PackedStringArray()
## Seconds of play at the first step into an area.
var reached: Dictionary[String, float] = {}
var stands: Array[Dictionary] = []
var ends: PackedStringArray = PackedStringArray()

var _round: String = "round"
var _unit: String = ""


## Adds one file, given as its lines.
func add(lines: PackedStringArray) -> void:
	var last: Dictionary = {}
	var times: Dictionary = {}
	var time: float = 0.0
	files += 1
	for line: String in lines:
		if line.strip_edges().is_empty():
			continue
		# Not parse_string: that one prints an error for the half line of a killed game.
		var json: JSON = JSON.new()
		var data: Dictionary = Loose.dict(json.data) if json.parse(line) == OK else {}
		if not data.has("e"):
			broken += 1
			continue
		time = maxf(time, Loose.number(data.get("t", 0.0)))
		if data.has("areas"):
			times = data
		last = data
		_take(str(data["e"]), data, seconds + time)
	seconds += time
	_sum(areas, Loose.dict(times.get("areas", {})))
	_sum(pages, Loose.dict(times.get("pages", {})))
	if not last.is_empty():
		ends.append(_end_of(last, time))


func _take(kind: String, data: Dictionary, time: float) -> void:
	var place: String = " (%s)" % data.get("area", "")
	match kind:
		"start":
			_round = str(data.get("round", _round))
			_unit = str(data.get("unit", _unit))
			var about: Array = [data.get("game"), data.get("system"), data.get("input")]
			_count(games, "%s on %s, %s" % about)
		"round":
			rounds += 1
			best = maxi(best, Loose.whole(data.get("best", 0)))
			var is_long: bool = Loose.whole(data.get("s", 0)) > SHORT_ROUND
			empty_rounds += int(is_long and Loose.whole(data.get("earned", 0)) == 0)
			var held: Variant = data.get("ended_by", [])
			if held is Array:
				var all: Array = held
				for why: Variant in all:
					_count(ended_by, str(why))
		"area":
			var area: String = str(data.get("area"))
			if not reached.has(area):
				reached[area] = time
		"lost":
			_count(losses, str(data.get("why")) + place)
		"setback":
			_count(setbacks, str(data.get("why")) + place)
		"note":
			_count(notes, str(data.get("what")) + place)
		"bought":
			var what: String = "%s %d" % [data.get("what"), Loose.whole(data.get("level"))]
			bought.append("%s at %s" % [what, clock_text(time)])
		"stood":
			stands.append(data)
		"won":
			wins += 1


func text() -> String:
	var page: PackedStringArray = PackedStringArray()
	page.append("%d files, %s of play, %d %ss" % [files, clock_text(seconds), rounds, _round])
	page.append("Game: %s" % _list(games))
	page.append("Farthest: %d %s, won: %d" % [best, _unit, wins])
	page.append("Time by area: %s" % _clocks(areas, "%s %s"))
	page.append("Areas reached: %s" % _clocks(reached, "%s after %s"))
	page.append("Time on pages: %s" % _clocks(pages, "%s %s"))
	page.append("Lost: %s" % _list(losses))
	page.append("Setbacks: %s" % _list(setbacks))
	page.append("Also: %s" % _list(notes))
	page.append("Empty %ss: %d of %d" % [_round, empty_rounds, rounds])
	page.append("What ended the %ss: %s" % [_round, _list(ended_by)])
	page.append("Bought: %s" % _or_none(bought))
	stands.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return Loose.whole(a.get("s")) > Loose.whole(b.get("s"))
	)
	var long: PackedStringArray = PackedStringArray()
	for stand: Dictionary in stands.slice(0, LONGEST):
		long.append("%d s in %s" % [Loose.whole(stand.get("s")), _spot_of(stand)])
	page.append("Stood still: %d times. Longest: %s" % [stands.size(), _or_none(long)])
	page.append("Stopped playing:")
	for end: String in ends:
		page.append("  " + end)
	if broken > 0:
		page.append("(%d lines could not be read)" % broken)
	return "\n".join(page)


static func clock_text(time: float) -> String:
	var whole: int = roundi(time)
	return "%d:%02d" % [whole / 60, whole % 60]


static func _end_of(last: Dictionary, time: float) -> String:
	var where: String = "after %s" % clock_text(time)
	if last.has("page"):
		where += ", page %s" % last["page"]
		if str(last["page"]) != "menu":
			where += ", %s" % _spot_of(last)
		if Loose.whole(last.get("stands", 0)) > 0:
			where += ", stood there for %d s" % Loose.whole(last.get("stands"))
	return "%s: %s" % [where, last.get("how", "no last line, the game was killed or it crashed")]


static func _spot_of(data: Dictionary) -> String:
	var at: Variant = data.get("at")
	if at is Array:
		var spot: Array = at
		if spot.size() == 2:
			var numbers: Array = [Loose.whole(spot[0]), Loose.whole(spot[1])]
			return "%s at %d, %d" % ([data.get("area")] + numbers)
	return str(data.get("area"))


static func _sum(into: Dictionary[String, float], times: Dictionary) -> void:
	for key: String in times:
		var before: float = into.get(key, 0.0)
		into[key] = before + Loose.number(times[key])


static func _count(into: Dictionary[String, int], key: String) -> void:
	var before: int = into.get(key, 0)
	into[key] = before + 1


static func _clocks(times: Dictionary[String, float], pattern: String) -> String:
	var words: PackedStringArray = PackedStringArray()
	for key: String in times:
		words.append(pattern % [key, clock_text(times[key])])
	return _or_none(words)


## The most frequent first.
static func _list(from: Dictionary[String, int]) -> String:
	var keys: Array = from.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return from[a] > from[b])
	var words: PackedStringArray = PackedStringArray()
	for key: String in keys:
		words.append("%s x%d" % [key, from[key]])
	return _or_none(words)


static func _or_none(words: PackedStringArray) -> String:
	return "none" if words.is_empty() else ", ".join(words)
