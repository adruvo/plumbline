class_name TouchControls
extends Control
## On-screen controls for phones and tablets: a steering wheel under the left thumb, the
## cable drum and the tools in an arc around the right one. Every finger is followed on its
## own, so one can steer, reel and set a piton at once. They hold input actions, so the game
## reads touch like keys.

const PAD: float = 384.0
const DRUM: float = 264.0
const LID: float = 152.0
## From the corner of the safe area to the wheel and to the drum.
const EDGE: float = 48.0
const ARC: float = 252.0
## The second row of tools, behind the first.
const FAR_ARC: float = 414.0
## Share of the wheel around its middle where a thumb rests without steering.
const REST: float = 0.16
## How much stronger the other axis has to be pushed before the wheel turns to it.
const STICKY: float = 1.2
const ACTIONS: Dictionary[Vector2i, StringName] = {
	Vector2i.UP: &"move_up",
	Vector2i.DOWN: &"move_down",
	Vector2i.LEFT: &"move_left",
	Vector2i.RIGHT: &"move_right",
}
## Number the real mouse has among the fingers.
const MOUSE: int = -1

## Tests and the screenshot tool show the controls on a desktop.
static var force_visible: bool = false

## False while a screen lies over the game: then they are out of sight as well.
var listens: bool = true:
	set(value):
		listens = value
		mouse.listens = value
		modulate.a = 1.0 if value else 0.0
		if not value:
			release_all()

## Somebody without a touch screen may dig with the mouse. The game gives it its eyes.
var mouse: MouseHand = MouseHand.new()

var _keys: Array[TouchKey] = []
var _pad: TouchKey
var _drum: TouchKey
## The control every finger holds.
var _fingers: Dictionary[int, TouchKey] = {}


func _ready() -> void:
	name = "TouchControls"
	SafeArea.keep(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.pause_changed.connect(func(paused: bool) -> void: listens = not paused)
	visible = force_visible or DisplayServer.is_touchscreen_available()
	if not visible:
		add_child(mouse)
	_pad = TouchKey.create(TouchKey.Look.PAD, PAD)
	_place(_pad, 0.0, Vector2(EDGE + PAD * 0.5, -EDGE - PAD * 0.5))
	_drum = TouchKey.create(TouchKey.Look.DRUM, DRUM, &"action_primary")
	_drum.caption = "HINT_REEL"
	var hub: Vector2 = Vector2(-EDGE - DRUM * 0.5, -EDGE - DRUM * 0.5)
	_place(_drum, 1.0, hub)
	_tool(&"action_secondary", "HINT_PITON", HudIcon.Kind.PITON, hub, 182.0)
	_tool(&"use_dynamite", "HINT_DYNAMITE", HudIcon.Kind.DYNAMITE, hub, 222.0)
	_tool(&"open_shop", "HINT_SHOP", HudIcon.Kind.COIN, hub, 262.0)
	_tool(MinerHands.SEND, "HINT_SEND", HudIcon.Kind.RUNNER, hub, 191.0, FAR_ARC)
	_tool(MinerHands.STRIKE, "HINT_STRIKE", HudIcon.Kind.FORK, hub, 214.0, FAR_ARC)
	if visible:
		_appear()


## The big ones are painted when they are seen first, which takes 30 ms: one a frame, while
## the screen is still black, after the frame in which the HUD is laid out.
func _appear() -> void:
	_pad.hide()
	_drum.hide()
	for frame: int in 2:
		await get_tree().process_frame
	for key: TouchKey in [_pad, _drum]:
		await get_tree().process_frame
		key.show()


func _exit_tree() -> void:
	release_all()
	if mouse.get_parent() == null:
		mouse.free()


## What there is nothing to do with is not there: no tools before the first one is bought,
## no shop away from a winch. prompt names what can be done there, empty for nothing.
func refresh(sim: MineSim, prompt: String) -> void:
	if not visible:
		return
	_drum.cable = sim.cable
	var piton: TouchKey = button(&"action_secondary")
	piton.visible = sim.gear.pitons > 0 or sim.pitons_left > 0 or not sim.rigging.is_empty()
	piton.count = sim.pitons_left
	var bomb: TouchKey = button(&"use_dynamite")
	bomb.visible = sim.gear.dynamite > 0 or sim.dynamite_left > 0
	bomb.count = sim.dynamite_left
	var send: TouchKey = button(MinerHands.SEND)
	var hoists: bool = RigLoads.refusal(sim) == ""
	send.visible = (sim.gear.runner > 0 or hoists) and not sim.at_base()
	send.count = sim.runner.left(sim)
	var strike: TouchKey = button(MinerHands.STRIKE)
	strike.visible = sim.gear.fork > 0.0 and not sim.at_base()
	strike.modulate.a = 1.0 if sim.fork.rest == 0 else 0.55
	var door: TouchKey = button(&"open_shop")
	door.visible = not prompt.is_empty()
	if door.visible:
		door.caption = prompt


## The control of an action. The four ways share the wheel.
func button(action: StringName) -> TouchKey:
	for key: TouchKey in _keys:
		if key.action == action:
			return key
	return _pad


## The controls as rectangles in canvas units, none while they are hidden.
func blockers() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for key: TouchKey in _keys:
		if key.is_visible_in_tree():
			rects.append(key.get_global_rect())
	return rects


func release_all() -> void:
	for finger: int in _fingers.keys():
		_up(finger)


func _input(event: InputEvent) -> void:
	if not visible or not listens:
		return
	var took: bool = false
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		took = _down(touch.index, touch.position) if touch.pressed else _up(touch.index)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		took = _slide(drag.index, drag.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		var click: InputEventMouseButton = event
		if click.button_index == MOUSE_BUTTON_LEFT:
			took = _down(MOUSE, click.position) if click.pressed else _up(MOUSE)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		var motion: InputEventMouseMotion = event
		took = _slide(MOUSE, motion.position)
	if took:
		get_viewport().set_input_as_handled()


func _down(finger: int, at: Vector2) -> bool:
	var nearest: TouchKey = null
	for key: TouchKey in _keys:
		if key.is_touched_by(at) and not _fingers.values().has(key):
			var closer: bool = nearest == null
			if not closer:
				closer = at.distance_to(key.center()) < at.distance_to(nearest.center())
			nearest = key if closer else nearest
	if nearest == null:
		return false
	_fingers[finger] = nearest
	nearest.held = true
	if nearest == _pad:
		_steer(at)
	else:
		Input.action_press(nearest.action)
	return true


## A finger may leave the wheel and goes on steering. A button stays held until it is let go.
func _slide(finger: int, at: Vector2) -> bool:
	if not _fingers.has(finger):
		return false
	if _fingers[finger] == _pad:
		_steer(at)
	return true


func _up(finger: int) -> bool:
	if not _fingers.has(finger):
		return false
	var key: TouchKey = _fingers[finger]
	_fingers.erase(finger)
	key.held = false
	if key == _pad:
		_point(Vector2i.ZERO)
	else:
		Input.action_release(key.action)
	return true


func _steer(at: Vector2) -> void:
	var push: Vector2 = (at - _pad.center()) / (PAD * 0.5)
	_point(way_of(push, _pad.direction))


## The way a thumb pushes, given the one it pushed before. Pure, for the test.
static func way_of(push: Vector2, before: Vector2i) -> Vector2i:
	if push.length() < REST:
		return Vector2i.ZERO
	var across: float = absf(push.x) * (STICKY if before.x != 0 else 1.0)
	var along: float = absf(push.y) * (STICKY if before.y != 0 else 1.0)
	if across > along:
		return Vector2i(int(signf(push.x)), 0)
	return Vector2i(0, int(signf(push.y)))


func _point(way: Vector2i) -> void:
	if way == _pad.direction:
		return
	if ACTIONS.has(_pad.direction):
		Input.action_release(ACTIONS[_pad.direction])
	_pad.direction = way
	if ACTIONS.has(way):
		Input.action_press(ACTIONS[way])


func _tool(
	action: StringName,
	caption: String,
	icon: HudIcon.Kind,
	hub: Vector2,
	degrees: float,
	arc: float = ARC
) -> void:
	var key: TouchKey = TouchKey.create(TouchKey.Look.LID, LID, action)
	key.caption = caption
	key.icon = icon
	key.visible = false
	key.add_to_group(Toast.AVOID)
	_place(key, 1.0, hub + Vector2.from_angle(deg_to_rad(degrees)) * arc)


func _place(key: TouchKey, side: float, center: Vector2) -> void:
	var half: Vector2 = key.size * 0.5
	key.anchor_left = side
	key.anchor_right = side
	key.anchor_top = 1.0
	key.anchor_bottom = 1.0
	key.offset_left = center.x - half.x
	key.offset_top = center.y - half.y
	key.offset_right = center.x + half.x
	key.offset_bottom = center.y + half.y
	add_child(key)
	_keys.append(key)
