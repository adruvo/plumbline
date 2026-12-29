class_name KeeperSays
extends PanelContainer
## The old keeper on his bench talks before every trip: what became of the last one, and what
## may wait down there. The words stand beside his head and stay readable while the miner goes
## down. In the halls below his voice comes out of the brass tube beside the winch.

## He has begun a line, and how long it will stand there.
signal began(words: String, seconds: float)

## Seconds a line stays: a start, and more for every letter.
const SECONDS: float = 3.0
const LETTER: float = 0.062
const WAIT: float = 0.7
const WIDTH: float = 430.0
## His head in tiles, from the mouth of the shaft.
const HEAD: Vector2 = Vector2(18.6, -1.75)
## The mouth of the tube, from a winch in a hall.
const TUBE: Vector2 = Vector2(3.5, -0.9)
const TOP: float = 60.0
const GAP: float = 10.0
const TAIL: Vector2 = Vector2(22.0, 20.0)
const KEYS: PackedStringArray = [
	"KEEPER_MAP", "KEEPER_CHEST", "KEEPER_TREMOR", "KEEPER_KNOCK", "KEEPER_VEIN"
]
## What he has to say about nothing in particular.
const TALK: int = 8
## Ways to say what can happen trip after trip.
const WAYS: int = 3
## A bag worth this much more than the money in the drawer makes him look twice.
const RICH: int = 60

## The lamp went out on the last trip: he knows it in the next mine.
static var _pulled_up: bool = false
static var _talked: int = 0

## Asked before he begins, true when he has the word: nobody else is being read. Empty: always.
var may_speak: Callable

var _words: Label
var _mouth: Vector2 = HEAD
var _age: float = -1.0
var _seconds: float = SECONDS
## What is still to be said at this winch.
var _next: PackedStringArray = PackedStringArray()
## The trip he spoke about last, in which mine, and what that one had counted by then.
var _told_trip: int = 0
var _mine: MineSim
var _cuts: int = 0
var _banked: int = 0
var _head_at: float = 70.0
## 0 beside his head .. 1 at the edge of the screen.
var _side: float = 0.0
var _points: bool = true


func _ready() -> void:
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_words = Label.new()
	_words.theme_type_variation = &"TipLabel"
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD
	_words.custom_minimum_size.x = WIDTH
	add_child(_words)
	add_to_group(Toast.AVOID)


func is_talking() -> bool:
	return _age >= 0.0


## Call every frame. quiet: something else is on the screen.
func refresh(delta: float, view: MineView, hud: GameHud, quiet: bool) -> void:
	var sim: MineSim = view.sim
	if sim.state == MineSim.State.LOST:
		_pulled_up = true
	if _age < 0.0:
		if quiet or not sim.at_base() or sim.move_left > 0 or sim.away > 0:
			return
		if may_speak.is_valid() and not may_speak.call():
			return
		if _next.is_empty():
			# The fifth trip stays the opening of its mine: from then on the tales count.
			var early: bool = sim.tales.trip == 0 and sim.tales.opening <= KEYS.size()
			_next = _first_words(sim, hud) if early else _words_for(sim)
		if not _next.is_empty():
			_begin(_next[0], sim)
			_next.remove_at(0)
		return
	_age += delta
	if not _next.is_empty() and not sim.at_base():
		# He is on his way: only what waits down there still matters.
		if not may_speak.is_valid() or may_speak.call():
			_begin(_next[_next.size() - 1], sim)
		_next.clear()
	if _age > _seconds or sim.state != MineSim.State.PLAYING:
		_age = -1.0
		visible = false
		return
	visible = _age > WAIT and not quiet
	modulate.a = clampf(minf((_age - WAIT) * 4.0, (_seconds - _age) * 2.0), 0.0, 1.0)
	reset_size()
	var room: Vector2 = get_viewport_rect().size
	var head: Vector2 = view.to_screen(_mouth)
	# Under the purse and the goal.
	var top: float = maxf(TOP, hud.goal_foot() + GAP)
	for panel: Rect2 in hud.blockers():
		if panel.get_center().x > room.x * 0.6 and panel.end.y < room.y * 0.5:
			top = maxf(top, panel.end.y + GAP)
	# Once he is out of sight his words go to the edge, away from the miner and the ore.
	var gone: bool = head.y < top
	_points = not gone
	var edge: float = room.x - size.x - 24.0
	var spot: Vector2 = Vector2(
		clampf(head.x - 70.0, 24.0, edge), maxf(head.y - size.y - TAIL.y, top)
	)
	if gone:
		_side = minf(_side + delta * 3.0, 1.0)
	position = spot.lerp(Vector2(edge - SafeArea.insets(self).z, top), smoothstep(0.0, 1.0, _side))
	_head_at = head.x - position.x
	queue_redraw()


func _begin(words: String, sim: MineSim) -> void:
	_words.text = words
	_age = 0.0
	_side = 0.0
	_seconds = WAIT + SECONDS + LETTER * Phrase.reading_length(words)
	_mouth = HEAD if sim.at_surface() else Vector2(sim.anchor) + TUBE
	Audio.play_sfx_pitched(TaleSounds.voice_name(_talked), 1.0, -9.0)
	_talked += 1
	began.emit(words, _seconds)


## One line before each of the first trips.
func _first_words(sim: MineSim, hud: GameHud) -> PackedStringArray:
	var trip: int = sim.tales.opening - 1
	if trip >= KEYS.size() or not sim.at_surface() or not hud.profile.claim_hint(KEYS[trip]):
		return PackedStringArray()
	return PackedStringArray([tr(KEYS[trip])])


## What he says at the winch before this trip: about the last one, then about this one.
func _words_for(sim: MineSim) -> PackedStringArray:
	var tales: MineTales = sim.tales
	if sim == _mine and tales.trip == _told_trip:
		return PackedStringArray()
	var keys: PackedStringArray = keys_for(sim, _cuts, _banked, sim != _mine and _pulled_up)
	_mine = sim
	_pulled_up = false
	_told_trip = tales.trip
	_cuts = sim.tally.get("cuts", 0)
	_banked = sim.banked
	if not tales.open:
		return PackedStringArray()
	var lines: PackedStringArray = PackedStringArray()
	for key: String in keys:
		lines.append(tr(key).format(_facts(sim)))
	return lines


## cuts, banked: what this mine had counted when he spoke last. pulled_up: the lamp went out.
static func keys_for(
	sim: MineSim, cuts: int, banked: int, pulled_up: bool = false
) -> PackedStringArray:
	var tales: MineTales = sim.tales
	var keys: PackedStringArray = PackedStringArray()
	if pulled_up:
		keys.append("KEEPER_BACK")
	elif JobTable.is_valid(sim.board.last):
		keys.append(_varied("KEEPER_JOB_WON" if sim.board.last_won else "KEEPER_JOB_LOST", sim))
	elif TaleTable.is_valid(tales.last) and tales.last_end == MineTales.End.MET:
		keys.append(TaleTable.after_key(tales.last))
	elif tales.trip > 1:
		if sim.tally.get("cuts", 0) > cuts:
			keys.append(_varied("KEEPER_CUT", sim))
		elif sim.log.was_narrow():
			keys.append(_varied("KEEPER_CLOSE", sim))
		elif sim.empty_dives > 0:
			keys.append(_varied("KEEPER_EMPTY", sim))
		elif sim.banked - banked > maxi(RICH, banked):
			keys.append(_varied("KEEPER_RICH", sim))
	if sim.tally.has(EndlessRules.PACK) and tales.trip <= 1:
		keys.append("KEEPER_PACK")
	if TaleTable.is_valid(tales.gift):
		keys.append(TaleTable.gift_key(tales.gift))
	if TaleTable.is_valid(tales.now):
		if tales.deeper and tales.known.has(tales.now):
			keys.append(TaleTable.deeper_key(tales.now))
			return keys
		var again: bool = not tales.is_new and not tales.known.has(tales.now)
		keys.append(TaleTable.again_key(tales.now) if again else TaleTable.before_key(tales.now))
	elif keys.is_empty() and tales.trip > 0:
		keys.append("KEEPER_TALK_%d" % (1 + posmod(tales.trip + sim.world.seed_value, TALK)))
	return keys


## What can happen trip after trip has three ways to be said, and no two in a row are the same.
static func _varied(key: String, sim: MineSim) -> String:
	var way: int = posmod(sim.tales.trip + sim.world.seed_value, WAYS)
	return key if way == 0 else "%s_%d" % [key, way + 1]


func _facts(sim: MineSim) -> Dictionary:
	var tales: MineTales = sim.tales
	var left: bool = tales.spot.x < sim.anchor.x
	return {
		"depth": tales.depth_told(sim.depth_offset),
		"side": tr("KEEPER_LEFT" if left else "KEEPER_RIGHT"),
		"pack": sim.tally.get(EndlessRules.PACK, 0),
		"job": tr(JobTable.name_key(maxi(sim.board.last, 0))),
	}


## The corner that points at who speaks.
func _draw() -> void:
	if not _points:
		return
	var fill: Color = Color("10201f")
	var edge: Color = Color("c98a34")
	var x: float = clampf(_head_at, 30.0, size.x - 30.0)
	var foot: float = size.y - 3.0
	var tip: Vector2 = Vector2(x, foot + TAIL.y)
	var left: Vector2 = Vector2(x - TAIL.x * 0.5, foot)
	var right: Vector2 = Vector2(x + TAIL.x * 0.5, foot)
	draw_colored_polygon(PackedVector2Array([left, right, tip]), Color(fill, 1.0))
	draw_polyline(PackedVector2Array([left, tip, right]), edge, 3.0)
