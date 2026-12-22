class_name MinerPainter
extends RefCounted
## The miner, painted in code on the 28 pixel grid of the tiles: one pose for everything he
## does. MineActors picks the pose from the sim and owns the canvas.

enum Pose { IDLE, WALK, DIG_SIDE, DIG_DOWN, DIG_UP, HANG, CLIMB, REEL, HURT, BLACKOUT }

const SUIT: Color = Color("2f9c8c")
const SUIT_DARK: Color = Color("1d6b62")
const SUIT_LIGHT: Color = Color("4fc4b0")
const HELMET: Color = Color("f2b33d")
const HELMET_DARK: Color = Color("b87a1e")
const HELMET_LIGHT: Color = Color("ffe08a")
const VISOR: Color = Color("14161c")
const LAMP: Color = Color("fff3c4")
const LAMP_OFF: Color = Color("5a5248")
const METAL: Color = Color("c3ccd6")
const METAL_DARK: Color = Color("6f7a86")
const BAG: Color = Color("8a5730")
const BAG_DARK: Color = Color("5a3620")
const BAG_LIGHT: Color = Color("ab7444")
const SKIN: Color = Color("f0bf94")
const SKIN_DARK: Color = Color("c48f6a")
const BOOT: Color = Color("4a352a")
const BELT: Color = Color("1f2a30")
const HARNESS: Color = Color("f08a3c")
const RING: Color = Color("ffd66b")
const OUTLINE: Color = Color(0.03, 0.02, 0.04, 0.95)
const RIM: Color = Color("ffe2ae")
const HURT: Color = Color("ff6a55")
## World units per art pixel.
const ART: float = 16.0 / 28.0
## Steps of the walk: shift of the front leg, the back leg and the body.
const WALK_FRAMES: Array[Vector3i] = [
	Vector3i(4, -5, 0), Vector3i(1, -2, -1), Vector3i(-4, 3, 0), Vector3i(-1, 0, -1)
]

var pose: Pose = Pose.IDLE
## 1 looks right, -1 looks left.
var flip: float = 1.0
var clock: float = 0.0
## Grows with the way he walked or climbed, in tiles.
var stride: float = 0.0
## 0 empty .. 1 full.
var load_share: float = 0.0
## Color of the best ore in the bag.
var ore: Color = Color("f0a25a")
## Where the cable pulls, from his middle. Only used while he hangs on it.
var pull: Vector2 = Vector2.UP
var hooked: bool = true
var swing: float = 0.0
## Above 0 pressed down on his boots, below 0 stretched along his length.
var squash: float = 0.0
var lamp_on: bool = true
## How strong the light edge around him is, 0 for none.
var rim: float = 0.0

var _rects: Array[Rect2] = []
var _colors: PackedColorArray = PackedColorArray()


## What he is doing right now. digging: the drill bit something a moment ago.
static func pick(sim: MineSim, digging: bool, hurt: bool) -> Pose:
	if sim.state == MineSim.State.LOST:
		return Pose.BLACKOUT
	if hurt:
		return Pose.HURT
	var moving: bool = sim.move_left > 0
	if moving and sim.reeling:
		return Pose.REEL
	if digging and not moving:
		if sim.facing.y == 0:
			return Pose.DIG_SIDE
		return Pose.DIG_DOWN if sim.facing.y > 0 else Pose.DIG_UP
	if moving and sim.cell.y < sim.prev_cell.y:
		return Pose.CLIMB
	if stands(sim):
		return Pose.WALK if moving else Pose.IDLE
	return Pose.CLIMB if sim.cable_cut else Pose.HANG


## True with rock under his boots, on the way too.
static func stands(sim: MineSim) -> bool:
	if sim.cell.y < 0:
		return true
	var floor_row: int = sim.cell.y + 1
	if sim.move_left > 0 and sim.cell.y != sim.prev_cell.y:
		return false
	return sim.world.is_solid(sim.cell.x, floor_row)


## Poses in which the cable carries him.
static func hangs(wanted: Pose) -> bool:
	return wanted == Pose.HANG or wanted == Pose.REEL


## Where the cable is tied to him, from his middle, in world units.
func hook() -> Vector2:
	if hangs(pose):
		return (pull * Vector2(11.0, 14.0)).rotated(swing) * ART
	if pose == Pose.BLACKOUT:
		return Vector2(-3.0 * flip, 5.0) * ART
	return Vector2(-6.5 * flip, -5.5 + _bob()) * ART


func paint(on: CanvasItem, at: Vector2, zoom: float = 1.0) -> void:
	_rects.clear()
	_colors.clear()
	var turn: float = swing if hangs(pose) else 0.0
	if pose == Pose.HURT:
		# Thrown back by the blow.
		turn = -0.16 * flip
	match pose:
		Pose.IDLE:
			_idle()
		Pose.WALK:
			_walk()
		Pose.DIG_SIDE:
			_dig_side()
		Pose.DIG_DOWN:
			_dig_down()
		Pose.DIG_UP:
			_dig_up()
		Pose.HANG:
			_hang()
		Pose.CLIMB:
			_climb()
		Pose.REEL:
			_reel()
		Pose.HURT:
			_hurt()
		Pose.BLACKOUT:
			_blackout()
	var press: Vector2 = Vector2(1.0 + squash * 0.8, 1.0 - squash)
	var foot: Vector2 = Vector2(0.0, 13.0 * ART * squash).rotated(turn)
	on.draw_set_transform((at + foot) * zoom, turn, Vector2(ART * flip, ART) * press * zoom)
	if rim > 0.0:
		# Light from above on everything that faces it, one pixel outside the dark outline.
		var light: Color = Color(RIM, rim)
		for rect: Rect2 in _rects:
			on.draw_rect(Rect2(rect.position - Vector2(0.0, 2.0), rect.size), light)
	for rect: Rect2 in _rects:
		on.draw_rect(rect.grow(1.0), OUTLINE)
	var flash: float = 0.0
	if pose == Pose.HURT:
		flash = 0.45 if Juice.fewer_flashes else (0.65 if fmod(clock * 12.0, 1.0) < 0.5 else 0.25)
	for part: int in _rects.size():
		on.draw_rect(_rects[part], _colors[part].lerp(HURT, flash))
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _bob() -> float:
	match pose:
		Pose.IDLE:
			return roundf(sin(clock * 2.4) * 0.6)
		Pose.WALK:
			return float(_walk_frame().z)
	return 0.0


func _walk_frame() -> Vector3i:
	return WALK_FRAMES[posmod(floori(stride * 4.0), 4)]


func _is_full() -> bool:
	return load_share >= 0.999


func _idle() -> void:
	var bob: float = _bob()
	_bag(-5.0, 6.0)
	_leg(-4.0, 7.0, 0.0)
	_leg(1.0, 7.0, 0.0)
	_torso(0.0, bob)
	# Every few seconds he looks over his shoulder.
	var look: float = -1.0 if fmod(clock, 5.2) > 4.3 else 0.0
	_head(look, bob, fmod(clock, 3.1) > 2.95)
	# The drill leans on the ground beside him.
	_px(5.0, -1.0 + bob, 3.0, 5.0, SUIT_LIGHT)
	_px(6.0, 3.0 + bob, 3.0, 2.0, SKIN)
	_drill(Vector2(7.0, 4.0), Vector2.DOWN, 0)
	if _is_full():
		_sweat()


func _walk() -> void:
	var frame: Vector3i = _walk_frame()
	var lean: float = 1.0 + roundf(load_share * 2.0)
	var bob: float = float(frame.z)
	_bag(-5.0 + lean * 0.5, 6.0 + bob)
	_leg(-2.0, 7.0, float(frame.y), frame.y < -3)
	_leg(0.0, 7.0, float(frame.x), frame.x < -3)
	_torso(lean, bob)
	_head(lean + 1.0, bob, false)
	var arm: float = roundf(float(frame.x) * 0.3)
	_px(1.0 + lean + arm, -1.0 + bob, 3.0, 4.0, SUIT_LIGHT)
	_px(3.0 + lean + arm, 2.0 + bob, 3.0, 2.0, SKIN)
	_drill(Vector2(5.0 + lean + arm, 2.0 + bob), Vector2.RIGHT, 0)
	if _is_full():
		_sweat()


## Feet apart, the whole weight behind the drill.
func _dig_side() -> void:
	var frame: int = int(clock * 24.0) % 2
	var kick: float = float(frame)
	_bag(-6.0 - kick, 6.0 + kick)
	_leg(-4.0, 7.0, -4.0)
	_leg(1.0, 7.0, 3.0)
	# The drill kicks back on every bite and the body takes it.
	_torso(2.0 - kick, 1.0)
	_head(3.0 - kick, 1.0, true)
	_px(2.0 - kick, 0.0, 6.0, 3.0, SUIT_LIGHT)
	_px(7.0 - kick, 0.0, 2.0, 3.0, SKIN)
	_drill(Vector2(8.0 - kick, 1.0), Vector2.RIGHT, frame)
	if frame == 1:
		_px(19.0, -1.0 + float(int(clock * 7.0) % 3), 1.0, 1.0, LAMP)


## Astride the hole with the drill between the boots.
func _dig_down() -> void:
	var frame: int = int(clock * 24.0) % 2
	var bob: float = 1.0 + float(frame)
	_bag(-6.0, 5.0 + bob)
	_leg(-5.0, 7.0, -3.0)
	_leg(2.0, 7.0, 3.0)
	_torso(0.0, bob)
	_head(2.0, bob + 1.0, true)
	_px(4.0, -1.0 + bob, 3.0, 4.0, SUIT_LIGHT)
	_px(1.0, 2.0 + bob, 5.0, 2.0, SKIN)
	_px(-1.0, 3.0 + bob, 7.0, 1.0, HARNESS)
	_drill(Vector2(2.0, 3.0 + bob), Vector2.DOWN, frame)


## On his toes, the drill over his head.
func _dig_up() -> void:
	var frame: int = int(clock * 24.0) % 2
	_bag(-5.0, 7.0)
	_leg(-4.0, 7.0, -1.0)
	_leg(1.0, 7.0, 1.0)
	_torso(0.0, 0.0)
	_head(-2.0, 1.0, true)
	_px(4.0, -7.0, 3.0, 7.0, SUIT_LIGHT)
	_px(4.0, -10.0, 4.0, 3.0, SKIN)
	_drill(Vector2(6.0, -8.0 + float(frame)), Vector2.UP, frame)


## One hand on the cable, the legs swing free.
func _hang() -> void:
	var sway: float = roundf(sin(clock * 1.9) * 1.4 - swing * 6.0)
	_bag(-5.0, 6.0)
	_dangle(-3.0, sway)
	_dangle(1.0, sway + 1.0)
	_torso(0.0, 0.0)
	_head(0.0, 0.0, false)
	_arm_to_cable()
	_px(5.0, -1.0, 3.0, 5.0, SUIT_LIGHT)
	_px(5.0, 4.0, 3.0, 2.0, SKIN)
	_drill(Vector2(6.0, 5.0), Vector2.DOWN, 0)


## The winch has him: stretched along the cable, knees up.
func _reel() -> void:
	var kick: float = roundf(sin(clock * 11.0) * 1.4)
	var side: float = pull.x * flip
	_bag(-5.0, 7.0)
	var trail: float = roundf(-side * 4.0)
	_leg_bent(-4.0 + trail * 0.5, 6.0, kick)
	_leg_bent(0.0 + trail, 7.0, -kick)
	_torso(0.0, 0.0)
	_head(1.0, 0.0, false)
	_arm_to_cable()
	_px(4.0, 0.0, 3.0, 4.0, SUIT_LIGHT)
	_px(5.0, 4.0, 2.0, 2.0, SKIN)
	_drill(Vector2(6.0, 4.0), Vector2.DOWN, 0)


## Hand over hand up the rock.
func _climb() -> void:
	var frame: int = posmod(floori(stride * 3.0), 2)
	var reach: float = 5.0 if frame == 0 else 0.0
	_bag(-5.0, 7.0)
	_leg_bent(-4.0, 7.0 - reach * 0.6, 0.0)
	_leg(1.0, 6.0 + reach * 0.4, 1.0)
	_torso(0.0, 0.0)
	_head(0.0, -1.0 + float(frame), false)
	_px(5.0, -8.0 - reach, 3.0, 9.0, SUIT_LIGHT)
	_px(5.0, -11.0 - reach, 3.0, 3.0, SKIN)
	_px(-7.0, -13.0 + reach, 3.0, 10.0, SUIT)
	_px(-7.0, -15.0 + reach, 3.0, 3.0, SKIN)


func _hurt() -> void:
	_bag(-7.0, 8.0)
	_leg(-5.0, 7.0, -3.0)
	_leg(2.0, 6.0, 4.0)
	_torso(-1.0, 1.0)
	_head(-3.0, 1.0, true)
	_px(4.0, -6.0, 5.0, 3.0, SUIT_LIGHT)
	_px(8.0, -9.0, 3.0, 4.0, SKIN)
	_px(-9.0, -6.0, 5.0, 3.0, SUIT)
	_px(-11.0, -9.0, 3.0, 4.0, SKIN)
	_drill(Vector2(9.0, 2.0), Vector2.DOWN, 0)
	# Stars go round his helmet.
	for star: int in 3:
		var angle: float = clock * 7.0 + float(star) * TAU / 3.0
		var spot: Vector2 = Vector2(cos(angle) * 7.0, sin(angle) * 2.0) + Vector2(-2.0, -17.0)
		_px(spot.x, spot.y, 2.0, 2.0, RING if sin(angle) > 0.0 else HELMET_LIGHT)


## Out cold on the ground, the lamp has gone out.
func _blackout() -> void:
	_px(-13.0, 4.0, 6.0, 7.0, HELMET)
	_px(-13.0, 4.0, 6.0, 2.0, HELMET_LIGHT)
	_px(-8.0, 3.0, 2.0, 9.0, HELMET_DARK)
	_px(-12.0, 2.0, 3.0, 2.0, LAMP_OFF)
	_px(-6.0, 5.0, 4.0, 6.0, SKIN)
	_px(-5.0, 6.0, 1.0, 2.0, VISOR)
	_px(-2.0, 4.0, 9.0, 8.0, SUIT)
	_px(-2.0, 10.0, 9.0, 2.0, SUIT_DARK)
	_px(2.0, 4.0, 2.0, 8.0, HARNESS)
	_px(7.0, 5.0, 5.0, 3.0, SUIT_DARK)
	_px(7.0, 9.0, 5.0, 3.0, SUIT_DARK)
	_px(11.0, 4.0, 2.0, 4.0, BOOT)
	_px(11.0, 8.0, 2.0, 4.0, BOOT)
	_px(-3.0, 11.0, 2.0, 2.0, SUIT_LIGHT)
	_px(-6.0, 11.0, 3.0, 2.0, SKIN)
	_drill(Vector2(-2.0, 2.0), Vector2.RIGHT, 0)


func _torso(lean: float, bob: float) -> void:
	_px(-5.0 + lean, -3.0 + bob, 10.0, 10.0 - bob, SUIT)
	_px(-5.0 + lean, -3.0 + bob, 2.0, 10.0 - bob, SUIT_DARK)
	_px(2.0 + lean, -2.0 + bob, 2.0, 4.0, SUIT_LIGHT)
	_px(-5.0 + lean * 0.5, 5.0, 10.0, 2.0, BELT)
	_px(lean * 0.5, 5.0, 2.0, 2.0, RING)
	# Harness: a strap over the shoulder to the ring the cable is clipped to.
	_px(-3.0 + lean, -3.0 + bob, 2.0, 8.0 - bob, HARNESS)
	_px(-6.0 + lean, -4.0 + bob, 3.0, 2.0, HARNESS)
	if hooked and not hangs(pose):
		_px(-8.0, -7.0 + bob, 3.0, 3.0, RING)
		_px(-7.0, -6.0 + bob, 1.0, 1.0, VISOR)


## squint: eyes shut tight, while he drills or gets hit.
func _head(shift: float, bob: float, squint: bool) -> void:
	var x: float = shift
	var y: float = bob
	_px(-3.0 + x, -8.0 + y, 8.0, 5.0, SKIN)
	_px(-3.0 + x, -4.0 + y, 8.0, 1.0, SKIN_DARK)
	_px(-3.0 + x, -7.0 + y, 4.0, 1.0, VISOR)
	if squint:
		_px(1.0 + x, -7.0 + y, 4.0, 1.0, VISOR)
	else:
		_px(1.0 + x, -8.0 + y, 5.0, 3.0, VISOR)
		_px(4.0 + x, -8.0 + y, 1.0, 1.0, Color("6fd3ff"))
		_px(2.0 + x, -7.0 + y, 1.0, 1.0, Color("3a6c8a"))
	_px(-4.0 + x, -13.0 + y, 10.0, 5.0, HELMET)
	_px(-3.0 + x, -14.0 + y, 8.0, 1.0, HELMET)
	_px(-4.0 + x, -12.0 + y, 2.0, 4.0, HELMET_DARK)
	_px(-1.0 + x, -13.0 + y, 3.0, 1.0, HELMET_LIGHT)
	_px(-5.0 + x, -9.0 + y, 12.0, 1.0, HELMET_DARK)
	_px(5.0 + x, -13.0 + y, 2.0, 3.0, METAL_DARK)
	var flicker: float = 0.85 + 0.15 * sin(clock * 17.0)
	_px(7.0 + x, -13.0 + y, 2.0, 3.0, Color(LAMP, flicker) if lamp_on else LAMP_OFF)


## A leg from the hip at x, y to the ground, the boot moved by shift. lifted: the heel is up.
func _leg(x: float, y: float, shift: float, lifted: bool = false) -> void:
	var foot: float = 12.0 if lifted else 13.0
	var knee: float = roundf(shift * 0.5)
	_px(x + knee, y, 3.0, 3.0, SUIT_DARK)
	_px(x + shift, y + 2.0, 3.0, foot - y - 4.0, SUIT_DARK)
	_px(x + shift, foot - 2.0, 5.0, 2.0, BOOT)


func _leg_bent(x: float, y: float, kick: float) -> void:
	_px(x, y, 5.0, 3.0, SUIT_DARK)
	_px(x + 2.0 + kick, y + 2.0, 3.0, 4.0, SUIT_DARK)
	_px(x + 2.0 + kick, y + 5.0, 5.0, 2.0, BOOT)


func _dangle(x: float, sway: float) -> void:
	_px(x, 7.0, 3.0, 3.0, SUIT_DARK)
	_px(x + roundf(sway * 0.5), 9.0, 3.0, 3.0, SUIT_DARK)
	_px(x + sway, 12.0, 4.0, 2.0, BOOT)


## The raised arm, from the shoulder to the hand that holds the cable.
func _arm_to_cable() -> void:
	var hand: Vector2 = pull * Vector2(9.0 * flip, 13.0)
	var shoulder: Vector2 = Vector2(-5.0, -2.0)
	if hand.x > 3.0:
		shoulder.x = 4.0
	for step: int in 4:
		var spot: Vector2 = shoulder.lerp(hand, float(step) / 4.0).round()
		_px(spot.x - 1.0, spot.y - 1.0, 3.0, 3.0, SUIT_LIGHT)
	_px(roundf(hand.x) - 1.0, roundf(hand.y) - 2.0, 3.0, 4.0, SKIN)


## The bag on his back. right is its right edge, foot its lower edge: flat when empty,
## fat and spilling when full.
func _bag(right: float, foot: float) -> void:
	var wide: float = 4.0 + roundf(load_share * 5.0)
	var high: float = 7.0 + roundf(load_share * 6.0)
	var x: float = right - wide
	var y: float = foot - high
	if load_share > 0.0:
		var lumps: int = 1 + int(load_share * 3.0)
		for lump: int in lumps:
			var tall: float = 2.0 + float((lump * 2) % 3)
			var spot: float = x + 1.0 + float(lump) * maxf((wide - 3.0) / 3.0, 1.0)
			_px(spot, y - tall + 1.0, 3.0, tall, ore)
			_px(spot, y - tall + 1.0, 1.0, 1.0, ore.lightened(0.6))
	_px(x, y, wide, high, BAG)
	_px(x, y, 1.0, high, BAG_DARK)
	_px(x, foot - 2.0, wide, 2.0, BAG_DARK)
	_px(x + wide - 2.0, y + 2.0, 1.0, high - 4.0, BAG_LIGHT)
	_px(x, y, wide, 2.0, HARNESS if _is_full() else BAG_DARK)


## The drill from the grip along aim. frame 1 is the bite.
func _drill(grip: Vector2, aim: Vector2, frame: int) -> void:
	var jitter: float = float(frame)
	_box(grip + aim * 3.0, 5.0, METAL_DARK)
	_box(grip + aim * 3.0 - Vector2(1.0, 1.0), 2.0, HARNESS)
	_box(grip + aim * (7.0 + jitter), 4.0, METAL)
	var stripe: Vector2 = Vector2(aim.y, aim.x).abs() * (1.0 if frame == 0 else -1.0)
	_box(grip + aim * (7.0 + jitter) + stripe, 2.0, METAL_DARK)
	_box(grip + aim * (10.0 + jitter), 2.0, LAMP if frame == 1 else METAL)


func _sweat() -> void:
	var fall: float = fmod(clock * 1.4, 1.0)
	if fall < 0.7:
		_px(9.0, -8.0 + roundf(fall * 7.0), 1.0, 2.0, Color("8fdcff"))


## A rectangle in art pixels, in the miner's own space.
func _px(x: float, y: float, width: float, height: float, color: Color) -> void:
	if width > 0.0 and height > 0.0:
		_rects.append(Rect2(roundf(x), roundf(y), width, height))
		_colors.append(color)


func _box(center: Vector2, size: float, color: Color) -> void:
	_px(center.x - size * 0.5, center.y - size * 0.5, size, size, color)
