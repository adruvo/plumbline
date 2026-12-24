class_name PlaytestLog
extends RefCounted
## What a play log holds: one line of JSON for every round, purchase, loss and long stand, and
## every half minute where the player is, so that the last line says where they left even when
## the game was simply closed. It knows nothing about who plays: no name, no account, no
## address, no computer.
##
## This folder does not know the game either. A game says in its own words what a round, an area
## and a loss is (here MineNotes does); docs/playtest.md tells how another game takes it over.

const VERSION: int = 1
## Seconds without doing anything that count as a long stand.
const LONG_STAND: float = 15.0
const HEARTBEAT: float = 30.0
const MOST_LINES: int = 20000

## Takes one finished line.
var sink: Callable = Callable()
var clock: float = 0.0
var lines: int = 0

## Seconds in every area of the game and on every page, by their names.
var _areas: Dictionary[String, float] = {}
var _pages: Dictionary[String, float] = {}
var _page: String = ""
var _area: String = ""
var _spot: Vector2i = Vector2i.ZERO
var _beat: float = 0.0
var _stood: float = 0.0
var _round_from: float = 0.0
var _stock: Dictionary[String, int] = {}
var _closed: bool = false


## about: version of the game, system, language and what the player holds. "round" and "unit"
## are the words of the game for a round and for how far one gets ("trip", "m").
func open(about: Dictionary) -> void:
	about["format"] = VERSION
	_put("start", about)


## Every frame, with the page that is open: "menu", "pause", "shop", "play".
func tick(delta: float, page: String) -> void:
	if _closed:
		return
	clock += delta
	if page != _page:
		_page = page
		_end_stand()
	var before: float = _pages.get(page, 0.0)
	_pages[page] = before + delta
	_beat += delta
	if _beat >= HEARTBEAT:
		_beat = 0.0
		_put("at", _where())


## Every frame of play: the area and the place in it, and whether the player does anything.
func stand(delta: float, area: String, spot: Vector2i, acts: bool) -> void:
	if _closed:
		return
	var before: float = _areas.get(area, 0.0)
	_areas[area] = before + delta
	if acts or spot != _spot:
		_end_stand()
	else:
		_stood += delta
	_area = area
	_spot = spot


## What the player owns, by name and level: whatever grew since the last look was bought. The
## first look only takes stock. left: money after it.
func own(stock: Dictionary[String, int], left: int) -> void:
	if not _stock.is_empty():
		for id: String in stock:
			if stock[id] > _stock.get(id, 0):
				_put("bought", {"what": id, "level": stock[id], "left": left})
	_stock = stock


## The first steps into a new area.
func reach(area: String) -> void:
	_put("area", {"area": area})


## Something went wrong that did not end the round.
func setback(why: String) -> void:
	_put("setback", {"why": why, "area": _area, "at": _at()})


## The player lost: a death, a failed round, a game over.
func lose(why: String) -> void:
	_put("lost", {"why": why, "area": _area, "at": _at()})


## Anything else worth a line.
func note(what: String) -> void:
	_put("note", {"what": what, "area": _area, "at": _at()})


## best: how far the round got, in the unit of the game. earned: 0 is a round for nothing.
## ended_by: the words of the game for what ended it.
func round_over(best: int, earned: int, ended_by: PackedStringArray) -> void:
	var about: Dictionary = {"s": roundi(clock - _round_from), "best": best, "earned": earned}
	about["ended_by"] = Array(ended_by)
	about.merge(_times())
	_put("round", about)
	_round_from = clock


func win() -> void:
	_put("won", _times())


## The player closed the game or switched the log off.
func close(how: String) -> void:
	if _closed:
		return
	_end_stand()
	var about: Dictionary = _where()
	about["how"] = how
	about.merge(_times())
	_put("end", about)
	_closed = true


func _end_stand() -> void:
	if _stood >= LONG_STAND:
		_put("stood", {"s": roundi(_stood), "area": _area, "at": _at()})
	_stood = 0.0


func _at() -> Array[int]:
	return [_spot.x, _spot.y]


func _where() -> Dictionary:
	return {"page": _page, "area": _area, "at": _at(), "stands": roundi(_stood)}


func _times() -> Dictionary:
	return {"areas": _rounded(_areas), "pages": _rounded(_pages)}


static func _rounded(times: Dictionary[String, float]) -> Dictionary:
	var whole: Dictionary = {}
	for key: String in times:
		whole[key] = roundi(times[key])
	return whole


func _put(kind: String, about: Dictionary) -> void:
	if _closed or lines >= MOST_LINES or not sink.is_valid():
		return
	lines += 1
	var line: Dictionary = {"t": snappedf(clock, 0.1), "e": kind}
	line.merge(about)
	sink.call(JSON.stringify(line, "", false))
