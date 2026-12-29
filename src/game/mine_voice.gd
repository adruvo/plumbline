class_name MineVoice
extends RefCounted
## The one voice of the mine: every tip, nameplate and rising word goes through here, and only one
## of them speaks at a time. Danger comes first, then rules, then news; praise waits for the winch.
## See docs/voice.md. Numbers that only count (+6) are no messages and pass, see number.

## A message has left the screen, with the seconds it stood there. For films, tours and tests.
signal spoken(way: Way, text: String, seconds: float)

enum Rank { DANGER, RULE, NEWS, PRAISE }
enum Way { TIP, BANNER, WORD, TOAST, KEEPER }

const TIP_SECONDS: float = 7.0
## A tip counts as told after so long on the screen; one that went sooner comes again.
const TOLD: float = 3.0
## Seconds a letter takes to read, and the longest a tip keeps the others waiting.
const LETTER: float = 0.045
const LONGEST: float = 6.0
const BANNER_SECONDS: float = HudBanner.SECONDS + 0.6
const WORD_SECONDS: float = 1.15
const TOAST_SECONDS: float = Toast.VISIBLE_SECONDS + 0.4
## A breath between two messages.
const BREATH: float = 0.5
const WINDOW: float = 60.0
## How long a warning in words waits for its turn.
const WARNING_PATIENCE: float = 1.5
## Seconds until the same warning is given again, and the same answer to a press.
const WARN_AGAIN: float = 20.0
const ANSWER_AGAIN: float = 2.5
## A word that was said so often is known.
const TIMES: int = 3
## Without a word for so long, with air to spare, he may be told what waits for the winch.
const QUIET: float = 14.0
const QUIET_AIR: float = 0.45
## After so long it has waited enough: it takes the next free moment below.
const LATE: float = 40.0
const MAX_WAITING: int = 12

## What wants an answer now.
const DANGER_TIPS: Array[String] = [
	"TIP_AIR",
	"TIP_GAS",
	"TIP_BOULDER",
	"TIP_HEAT_HIGH",
	"TIP_LAVA",
	"TIP_FLOOD",
	"TIP_ERUPTION",
	"TIP_CUT",
	"TIP_CUT_SPLICE",
	"TIP_HEART",
	"TIP_HEART_LOST",
	"TIP_MOLE",
	"TIP_EEL",
	"TIP_SALAMANDER",
	"TIP_CRAB",
	"TIP_WARDEN",
	"TIP_HUNTER_LINE"
]
## How the game is played at all: even the keeper lets this be read before he begins.
const FIRST: Array[String] = ["TIP_START", "TIP_START_TOUCH", "TIP_DAILY"]
const DANGER_WORDS: Array[String] = [
	"GAME_STRANDED",
	"GAME_SHEATH",
	"GAME_FENDED",
	"GAME_LET_GO",
	"GAME_STRAIN",
	"GAME_HOT_CABLE",
	"GAME_FRAYING",
	"GAME_CRACKING",
	"GAME_GNAWING",
	"GAME_HEARD",
	"GAME_RIG_HUNTED",
	"GAME_RIG_PARTED",
	"GAME_LUMP_FELL",
	"JOB_PULLS",
	"JOB_IS_LOST"
]
const HELD: String = "GAME_HELD_"
## Warnings that are never worn out: what they say costs him something each time.
const ALWAYS: Array[String] = [
	"GAME_STRANDED",
	"GAME_SHEATH",
	"GAME_STRAIN",
	"GAME_FRAYING",
	"GAME_CRACKING",
	"GAME_GNAWING",
	"JOB_PULLS",
	"JOB_IS_LOST"
]

## Messages in any minute, by rank: the last places are kept for danger.
static var most: PackedInt32Array = PackedInt32Array([8, 7, 6, 5])
## How long each way waits for its turn before it is old.
static var patience: PackedFloat32Array = PackedFloat32Array([5.0, 8.0, 0.7, 0.0])

var sim: MineSim
var profile: Profile
var hud: GameHud
var fx: MineFx

var _now: float = 0.0
var _waiting: Array[Note] = []
## What stands on the screen: a tip at the foot, and a nameplate or word.
var _tip: Note
var _loud: Note
var _free_at: float = 0.0
## When something was said last, and all that was said in the last minute.
var _last: float = 0.0
var _said_at: PackedFloat32Array = PackedFloat32Array()
var _warned: Dictionary[String, float] = {}
var _is_dark: bool = false


## A tip, once in a career. action names the key the text mentions.
func tip(id: String, action: StringName = &"") -> void:
	if _knows(id):
		return
	var note: Note = Note.new()
	note.id = id
	note.action = action
	note.rank = Rank.DANGER if DANGER_TIPS.has(id) else Rank.RULE
	note.keeps = TipReasons.KEEPS.has(id)
	_ask(note)


## A tip for the moment it helps in: three times, or until he has done it once, see learned.
func lesson(id: String, action: StringName = &"") -> void:
	if _knows(id):
		return
	var note: Note = Note.new()
	note.id = id
	note.action = action
	note.rank = Rank.RULE
	note.lesson = true
	_ask(note)


func learned(id: String) -> void:
	profile.claim_hint(id)


## A line at the foot that is said every time. text is already translated.
func rule(text: String, rank: Rank = Rank.RULE) -> void:
	if _is_about(text):
		return
	var note: Note = Note.new()
	note.text = text
	note.rank = rank
	_ask(note)


## A warning at the foot that comes back while the danger lasts.
func warn(key: String, action: StringName = &"") -> void:
	if _just_said(key, WARN_AGAIN):
		return
	_warned[key] = _now
	rule(MinerHands.with_key(TranslationServer.translate(key), action), Rank.DANGER)


## Big words across the top. known counts how often this one was said, see TIMES.
func banner(
	title: String, sub: String, color: Color, rank: Rank = Rank.NEWS, known: String = ""
) -> void:
	if _is_worn(known) or _is_about(title):
		return
	var note: Note = Note.new()
	note.way = Way.BANNER
	note.text = title
	note.sub = sub
	note.color = color
	note.rank = Rank.DANGER if color == Palette.negative() else rank
	note.id = known
	note.keeps = note.rank == Rank.PRAISE
	_ask(note)


## Something new is his for good. This plate is not dropped, it waits like the tips that come once.
func gift(title: String, sub: String, color: Color) -> void:
	banner(title, sub, color, Rank.RULE)
	if not _waiting.is_empty() and _waiting[-1].text == title:
		_waiting[-1].keeps = true


## A word over a place in the mine. After the third time it falls silent, unless it is a warning.
func word(at: Vector2, key: String, color: Color, text: String = "") -> void:
	var danger: bool = DANGER_WORDS.has(key) or key.begins_with(HELD)
	var counts: bool = not (ALWAYS.has(key) or key.begins_with(HELD))
	if (danger and _just_said(key, WARN_AGAIN)) or (counts and _is_worn(key)):
		return
	var note: Note = Note.new()
	note.way = Way.WORD
	note.at = at
	note.text = TranslationServer.translate(key) if text.is_empty() else text
	note.color = color
	note.rank = Rank.DANGER if danger else Rank.NEWS
	note.id = key if counts else ""
	if danger:
		_warned[key] = _now
	_ask(note)


## Why something he pressed does not work. He asked, so he is always told, and at once.
func answer(at: Vector2, key: String, color: Color) -> void:
	if _just_said(key, ANSWER_AGAIN) or _is_dark or not _has_room(Rank.DANGER):
		return
	var note: Note = Note.new()
	note.way = Way.WORD
	note.at = at
	note.text = TranslationServer.translate(key)
	note.color = color
	_warned[key] = _now
	_end_loud()
	_speak(note)


## A number that counts something: no message, it only never lies on the miner.
func number(at: Vector2, text: String, color: Color) -> void:
	fx.float_text(at, text, color)


## A medal or a record wants the word. True when it may have it, and then it has it.
func lend() -> bool:
	if not sim.at_base() or _is_speaking() or not _has_room(Rank.PRAISE):
		return false
	_count()
	_free_at = _now + TOAST_SECONDS
	spoken.emit(Way.TOAST, "", TOAST_SECONDS)
	return true


## The keeper at the winch would like to talk: only when nobody else is being read.
func is_free() -> bool:
	for note: Note in _waiting:
		if FIRST.has(note.id):
			return false
	return not _is_speaking() and _has_room(Rank.RULE)


## He has begun a line. The others wait until he is done, see others_talk.
func hear(words: String, seconds: float) -> void:
	_count()
	spoken.emit(Way.KEEPER, words, seconds)


## What was just said is no longer true. about: how the tips begin that this ends, a tip about
## something else is read to its end.
func take_back(about: String) -> void:
	if _tip != null and _tip.id.begins_with(about):
		_end_tip()
	_end_loud()
	hud.fold_banner()


## The air is gone: nothing more to be told down here.
func go_dark() -> void:
	take_back("")
	_waiting.clear()
	_is_dark = true
	hud.go_dark()


## Call every frame while the mine is played. others_talk: the keeper is saying something.
func update(delta: float, others_talk: bool = false) -> void:
	_now += delta
	while not _said_at.is_empty() and _now - _said_at[0] >= WINDOW:
		_said_at.remove_at(0)
	_hold_tip(delta)
	if _loud != null:
		_loud.age += delta
		if _loud.age >= (_loud.hangs + 0.6 if _loud.way == Way.BANNER else WORD_SECONDS):
			_end_loud()
	for at: int in range(_waiting.size() - 1, -1, -1):
		var note: Note = _waiting[at]
		note.age += delta
		if (not note.keeps and note.age > _patience(note)) or not _is_true(note):
			_waiting.remove_at(at)
	var next: int = _pick(others_talk)
	if next >= 0:
		var note: Note = _waiting[next]
		_waiting.remove_at(next)
		_speak(note)


## Messages of the last minute.
func count() -> int:
	return _said_at.size()


## What is still to be said, for tests.
func waiting() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	for note: Note in _waiting:
		all.append(note.id if note.text.is_empty() else note.text)
	return all


func _knows(id: String) -> bool:
	return profile.hints_seen.has(id) or _is_about(id)


## It is on the screen or waits already.
func _is_about(text: String) -> bool:
	for note: Note in _waiting + [_tip, _loud] as Array[Note]:
		if note != null and (note.text == text or note.id == text):
			return true
	return false


func _is_worn(key: String) -> bool:
	return profile.words_said.get(key, 0) >= TIMES if not key.is_empty() else false


func _just_said(key: String, seconds: float) -> bool:
	return _now - _warned.get(key, -INF) < seconds


func _ask(note: Note) -> void:
	if _is_dark:
		return
	if note.way == Way.WORD and note.rank == Rank.NEWS and _is_speaking():
		# A word belongs to its moment: it does not queue behind a line that is being read.
		return
	note.below = not sim.at_base()
	if _waiting.size() >= MAX_WAITING:
		_waiting.remove_at(0)
	_waiting.append(note)


func _patience(note: Note) -> float:
	if note.way == Way.WORD and note.rank == Rank.DANGER:
		return WARNING_PATIENCE
	return patience[note.way]


func _is_speaking() -> bool:
	return _tip != null or _loud != null or _now < _free_at


func _has_room(rank: Rank) -> bool:
	return _said_at.size() < most[rank]


## The next to speak: danger before rules before news, the older one first. -1 for nobody.
func _pick(others_talk: bool) -> int:
	var best: int = -1
	for at: int in _waiting.size():
		var note: Note = _waiting[at]
		if best >= 0 and note.rank >= _waiting[best].rank:
			continue
		if _may_speak(note, others_talk):
			best = at
	return best


func _may_speak(note: Note, others_talk: bool) -> bool:
	if not _has_room(note.rank):
		return false
	if _loud != null:
		# A long rule may be cut short for danger, but never before a plate had its usual time.
		var long: bool = _loud.way == Way.BANNER and _loud.age >= BANNER_SECONDS
		if not long or note.rank != Rank.DANGER:
			return false
	if note.rank == Rank.DANGER:
		# Beside a tip that is still being read a warning may stand, another tip may not.
		return _tip == null or note.way != Way.TIP or _is_read(_tip)
	if others_talk or _now < _free_at or (_tip != null and not _is_read(_tip)):
		return false
	# A tip would lie over what the place shows him, on a phone.
	if note.way == Way.TIP and sim.journey.has_the_word:
		return false
	if note.keeps:
		return _has_time_for(note)
	return not sim.carries_heart or note.rank == Rank.RULE


## At the winch, or for a rule also below when nothing goes on. Never with a heart on the cable.
func _has_time_for(note: Note) -> bool:
	if sim.carries_heart:
		return false
	if sim.at_base():
		return true
	var calm: bool = (_now - _last >= QUIET or note.age >= LATE) and sim.air_fraction() > QUIET_AIR
	return calm and note.rank == Rank.RULE and not HunterPack.holds(sim)


func _speak(note: Note) -> void:
	_count()
	note.age = 0.0
	if note.way == Way.TIP:
		_end_tip()
		if note.text.is_empty():
			note.text = MinerHands.with_key(TranslationServer.translate(note.id), note.action)
		_tip = note
		hud.show_tip(note.text)
		return
	if _tip != null and _is_read(_tip):
		_end_tip()
	if _loud != null:
		_end_loud()
		hud.fold_banner()
	_loud = note
	if not note.id.is_empty():
		var times: int = profile.words_said.get(note.id, 0)
		profile.words_said[note.id] = times + 1
	if note.way == Way.BANNER:
		note.hangs = HudBanner.time_for(note.text, note.sub)
		hud.show_banner(note.text, note.sub, note.color)
	else:
		fx.float_text(note.at, note.text, note.color, true)


func _count() -> void:
	_last = _now
	_said_at.append(_now)


## How long this tip has the foot of the screen for itself.
static func reading_time(text: String) -> float:
	return clampf(Phrase.reading_length(text) * LETTER, TOLD, LONGEST)


func _is_read(note: Note) -> bool:
	return note.age >= reading_time(note.text)


func _hold_tip(delta: float) -> void:
	if _tip == null:
		return
	var before: float = _tip.age
	_tip.age += delta
	if before < TOLD and _tip.age >= TOLD:
		_note_told(_tip)
	if _tip.age >= TIP_SECONDS or (_is_read(_tip) and not _is_true(_tip)):
		_end_tip()


## Its reason is still there, see TipReasons.
func _is_true(note: Note) -> bool:
	return note.way != Way.TIP or TipReasons.still_there(note.id, sim, note.below)


func _note_told(note: Note) -> void:
	if note.id.is_empty():
		return
	if note.lesson:
		var times: int = profile.words_said.get(note.id, 0) + 1
		profile.words_said[note.id] = times
		if times < TIMES:
			return
	profile.claim_hint(note.id)


func _end_tip() -> void:
	if _tip == null:
		return
	hud.hide_tip()
	spoken.emit(Way.TIP, _tip.text, _tip.age)
	_tip = null
	_free_at = _now + BREATH


func _end_loud() -> void:
	if _loud == null:
		return
	spoken.emit(_loud.way, _loud.text, _loud.age)
	_loud = null
	_free_at = _now + BREATH


class Note:
	var way: Way = Way.TIP
	var rank: Rank = Rank.NEWS
	## Hint of a tip, or the word that is counted; "" for what may be said every time.
	var id: String = ""
	var action: StringName = &""
	var text: String = ""
	var sub: String = ""
	var color: Color = Color.WHITE
	var at: Vector2 = Vector2.ZERO
	## It is not dropped: it waits for a winch or a quiet moment.
	var keeps: bool = false
	## A tip that comes three times, or until he has done it.
	var lesson: bool = false
	## Asked for below: up at the winch it is old news.
	var below: bool = false
	## Seconds a plate hangs.
	var hangs: float = HudBanner.SECONDS
	## Seconds it has waited, then seconds it has been on the screen.
	var age: float = 0.0
