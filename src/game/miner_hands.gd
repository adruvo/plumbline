class_name MinerHands
extends RefCounted
## What the player asks of the miner right now, read from the input actions once a frame and
## handed to the sim tick by tick. A key that is pressed while he is between two tiles is kept
## for a moment, so nothing pressed is lost.

const LATCH_TICKS: int = 14
const SEND: StringName = &"send_runner"
const STRIKE: StringName = &"strike_cable"

var move: Vector2i = Vector2i.ZERO
var reel: bool = false

var _piton: int = 0
var _bomb: int = 0
var _send: bool = false
var _strike: bool = false


func read() -> void:
	move = _read_move()
	reel = Input.is_action_pressed(&"action_primary")
	if Input.is_action_just_pressed(&"action_secondary"):
		_piton = LATCH_TICKS
	if Input.is_action_just_pressed(&"use_dynamite"):
		_bomb = LATCH_TICKS
	_send = _send or Input.is_action_just_pressed(SEND)
	_strike = _strike or Input.is_action_just_pressed(STRIKE)


## One tick of the sim with all of it.
func act(sim: MineSim) -> void:
	sim.send_now = _send
	sim.strike_now = _strike
	sim.rigging.follows = true
	_send = false
	_strike = false
	sim.step(move, reel, _piton > 0, _bomb > 0)
	_piton = maxi(_piton - 1, 0)
	_bomb = maxi(_bomb - 1, 0)


func piton_is_set() -> void:
	_piton = 0


func bomb_is_set() -> void:
	_bomb = 0


## The pushed direction as one of four, the stronger axis wins.
static func _read_move() -> Vector2i:
	var push: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if push.length() < 0.35:
		return Vector2i.ZERO
	if absf(push.x) > absf(push.y):
		return Vector2i(int(signf(push.x)), 0)
	return Vector2i(0, int(signf(push.y)))


## The words of a tip with the key it speaks of, or the name on the button of a touch screen.
static func with_key(text: String, action: StringName) -> String:
	if action == &"":
		return text
	var key: String = InputHints.glyph(action)
	if key.is_empty():
		var words: Dictionary[StringName, String] = {
			&"action_primary": "HINT_REEL",
			&"open_shop": "HINT_SHOP",
			SEND: "HINT_SEND",
			STRIKE: "HINT_STRIKE"
		}
		var word: String = words.get(action, "HINT_PITON")
		key = '"%s"' % TranslationServer.translate(word)
	return text.format({"key": key})
