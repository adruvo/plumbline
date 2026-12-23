class_name MinerFrames
extends RefCounted
## One frame of the miner as plain numbers: the pose, how far it has come, his face, where he
## looks, how the cable pulls. paint() turns it into a picture with the points other things are
## tied to. The same numbers give the same picture, so MinerPainter paints each only once.

## Eight ways the cable may pull, from straight ahead round over his feet, and where his hand
## holds it then. He keeps his arm behind his head or in front of it, never across the face.
const HANDS: Array[Vector2] = [
	Vector2(14.0, -1.0),
	Vector2(12.0, 8.0),
	Vector2(-9.0, 11.0),
	Vector2(-13.0, 8.0),
	Vector2(-14.0, -1.0),
	Vector2(-13.0, -9.0),
	Vector2(-9.0, -14.0),
	Vector2(14.0, -8.0)
]
## Where the drill is in a bite, along the way it digs: in the rock, held there, thrown back,
## drawn back, coming on.
const BITE: Array[float] = [4.0, 3.0, -1.0, -3.0, -4.0, 0.0]
const HOP: Array[int] = [3, 0, -2, -3, -3, -2, 0, 3]
const NO_BAG: Vector2i = Vector2i(99, 99)

var pose: MinerPainter.Pose = MinerPainter.Pose.IDLE
var step: int = 0
## Pixels he is pressed down, 0 to 6.
var crouch: int = 0
var face: MinerRig.Face = MinerRig.Face.CALM
var look: Vector2i = Vector2i.ZERO
var heavy: bool = false
var hooked: bool = true
var lamp: bool = true
var rim: bool = false
## He looks over his shoulder.
var away: bool = false
## No ground under him while he digs.
var loose: bool = false
## Index into HANDS.
var reach: int = 6
## How far he swings, -3 to 3, to his back and to his front.
var sway: int = 0

## Where the cable is tied, and the lower right corner of the bag, in pixels.
var hook: Vector2 = Vector2(-7.0, -1.0)
var bag: Vector2i = Vector2i(-4, 7)

var _rig: MinerRig


func key() -> int:
	var number: int = pose
	for part: Vector2i in [
		Vector2i(step, 16),
		Vector2i(crouch, 8),
		Vector2i(face, 8),
		Vector2i(look.x + 1, 3),
		Vector2i(look.y + 1, 3),
		Vector2i(int(heavy), 2),
		Vector2i(int(hooked), 2),
		Vector2i(int(lamp), 2),
		Vector2i(int(rim), 2),
		Vector2i(int(away), 2),
		Vector2i(int(loose), 2),
		Vector2i(reach, 8),
		Vector2i(sway + 3, 7)
	]:
		number = number * part.y + part.x
	return number


## What does not show in a pose is set to one value, so no picture is painted twice.
func settle() -> void:
	step = clampi(step, 0, 15)
	crouch = clampi(crouch, 0, 6)
	look = look.clampi(-1, 1)
	sway = clampi(sway, -3, 3)
	if not MinerPainter.hangs(pose):
		reach = 6
		sway = 0
	if not [MinerRig.Face.CALM, MinerRig.Face.WORRY, MinerRig.Face.FEAR].has(face):
		look = Vector2i.ZERO
	if pose == MinerPainter.Pose.CLIMB:
		face = MinerRig.Face.CALM
		look = Vector2i.ZERO
	if pose == MinerPainter.Pose.HURT:
		face = MinerRig.Face.PAIN
		look = Vector2i.ZERO
	if pose == MinerPainter.Pose.LIMP:
		reach = 6
	if not MinerPainter.digs(pose):
		loose = false
	if pose != MinerPainter.Pose.IDLE and pose != MinerPainter.Pose.GUARD:
		away = false


func paint() -> Image:
	_rig = MinerRig.new()
	hook = Vector2(-7.0, -1.0)
	bag = Vector2i(-4, 7)
	match pose:
		MinerPainter.Pose.IDLE:
			_idle()
		MinerPainter.Pose.WALK:
			_walk()
		MinerPainter.Pose.DIG_SIDE:
			_dig_side()
		MinerPainter.Pose.DIG_DOWN:
			_dig_down()
		MinerPainter.Pose.DIG_UP:
			_dig_up()
		MinerPainter.Pose.HANG:
			_hang()
		MinerPainter.Pose.LOWER:
			_lower()
		MinerPainter.Pose.REEL:
			_reel()
		MinerPainter.Pose.CLIMB:
			_climb()
		MinerPainter.Pose.LAND:
			_land()
		MinerPainter.Pose.GUARD:
			_guard()
		MinerPainter.Pose.GASP:
			_gasp()
		MinerPainter.Pose.JOY:
			_joy()
		MinerPainter.Pose.HURT:
			_hurt()
		MinerPainter.Pose.LIMP:
			_limp()
		_:
			_faint()
	return _rig.finish(rim)


## Feet on the ground, the body at this height and lean. feet: x of the far and the near ankle.
func _stand(feet: Vector2, lean: float, down: float) -> void:
	var hips: float = 5.0 + down * 0.75
	_rig.leg(Vector2(2.5, hips), Vector2(feet.x, 10.0), 0.0, true)
	_rig.leg(Vector2(-2.0, hips), Vector2(feet.y, 10.0), 0.0)
	_rig.torso(Vector2(lean, -1.0 + down), Vector2(0.0, hips))
	_dress(Vector2(lean, -1.0 + down), hips)


## Ring, bag and scarf go with the body.
## The legs of a digger: planted this wide, or hanging when there is no ground.
func _brace(feet: Vector2, hips: Vector2, tilt: Vector2 = Vector2.ZERO) -> void:
	var ground: Vector2 = Vector2(10.0, 10.0)
	if loose:
		feet = Vector2(4.0 + tilt.x, -3.0)
		ground = Vector2(10.0, 12.0)
		tilt = Vector2(-0.7, -0.9)
	_rig.leg(hips + Vector2(2.5, 0.0), Vector2(feet.x, ground.x), tilt.x, true)
	_rig.leg(hips + Vector2(-2.0, 0.0), Vector2(feet.y, ground.y), tilt.y)


func _dress(neck: Vector2, hips: float) -> void:
	bag = Vector2i(roundi(neck.x * 0.5) - 4, roundi(hips) + 2)
	hook = neck + Vector2(-7.0, 0.0)
	if hooked and not MinerPainter.hangs(pose):
		_rig.limb(neck + Vector2(-6.0, 0.5), neck + Vector2(-4.0, 1.0), 1.2, MinerRig.BRASS)


func _scarf(neck: Vector2, first: Vector2, second: Vector2) -> void:
	var from: Vector2 = neck + Vector2(-4.0, 1.0)
	_rig.tail(PackedVector2Array([from, from + first, from + first + second]))
	_rig.collar(neck + Vector2(0.0, 0.0))


func _head(x: int, y: int, nod: int = 0) -> void:
	_rig.head(Vector2i(x, y), face, look, lamp, nod, away)


func _idle() -> void:
	var down: float = float(crouch) + (1.0 if step == 1 else 0.0)
	var lean: float = 2.0 if heavy else 0.0
	var neck: Vector2 = Vector2(lean, -1.0 + down)
	var drill: Vector2 = Vector2(11.0, 1.0)
	# The drill stands on its tip beside him.
	if step == 3:
		_rig.arm(neck + Vector2(3.0, 2.0), Vector2(9.0, -8.0), 2.0, true)
	_rig.drill(drill, Vector2.DOWN, 0)
	if step != 3:
		_rig.arm(neck + Vector2(3.0, 2.0), drill + Vector2(-1.0, -3.0), 1.0, true)
	_stand(Vector2(4.0, -4.0), lean, down)
	_scarf(neck, Vector2(-3.0, 2.0), Vector2(0.0, 4.0 if step != 1 else 3.0))
	_head(roundi(lean), roundi(down), 1 if heavy and step == 1 else 0)
	if heavy:
		_rig.arm(neck + Vector2(-2.5, 2.5), neck + Vector2(2.0, 4.0), 2.0)
	else:
		_rig.arm(neck + Vector2(-3.0, 2.5), Vector2(-5.0, 6.0 + down * 0.5), 1.2)


## Where the ankle is in a stride (0..1), and how the boot is tilted.
static func _stride(share: float) -> Vector3:
	var at: float = fposmod(share, 1.0)
	if at < 0.5:
		var t: float = at * 2.0
		return Vector3(7.0 - 14.0 * t, 10.0, 0.9 if t < 0.2 else (-0.9 if t > 0.7 else 0.0))
	var back: float = (at - 0.5) * 2.0
	return Vector3(-7.0 + 14.0 * back, 10.0 - 5.0 * sin(back * PI), -1.2 + 1.9 * back)


func _walk() -> void:
	var share: float = float(step) / 8.0
	var bob: float = roundf(sin(share * TAU * 2.0) * (1.0 if heavy else 1.3)) + float(crouch)
	var lean: float = 4.0 if heavy else 2.0
	var neck: Vector2 = Vector2(lean, -1.0 + bob)
	var hips: float = 5.0 + maxf(bob, 0.0) * 0.6
	var far: Vector3 = _stride(share)
	var near: Vector3 = _stride(share + 0.5)
	var swing: float = sin(share * TAU)
	if heavy:
		_rig.drill(Vector2(8.0, 5.0 + bob), Vector2(0.6, 0.8), 0)
		_rig.arm(neck + Vector2(3.0, 2.0), Vector2(7.0, 4.0 + bob), 1.0, true)
	else:
		_rig.arm(neck + Vector2(3.0, 2.0), neck + Vector2(4.0 - swing * 5.0, 6.0), -1.5, true)
	_rig.leg(Vector2(1.5, hips), Vector2(far.x, far.y), far.z, true)
	_rig.leg(Vector2(-1.0, hips), Vector2(near.x, near.y), near.z)
	_rig.torso(neck, Vector2(0.0, hips))
	_dress(neck, hips)
	var wave: float = roundf(sin(share * TAU * 2.0 + 1.0) * 1.6)
	_scarf(neck, Vector2(-5.0, -1.0 + wave * 0.5), Vector2(-5.0, -wave))
	_head(roundi(lean), roundi(bob), 1 if heavy else 0)
	if heavy:
		_rig.arm(neck + Vector2(-3.0, 2.5), neck + Vector2(1.0, 4.0), 2.0)
		return
	var grip: Vector2 = Vector2(7.0 + roundf(swing), 5.0 + bob)
	_rig.drill(grip, Vector2(0.98, 0.17), 0)
	_rig.arm(neck + Vector2(-2.5, 2.5), grip + Vector2(-3.0, 0.0), 1.6)


## Drawn back, thrown in with the whole body behind it, shaken by the rock, thrown back.
func _dig_side() -> void:
	var bite: float = BITE[clampi(step, 0, 5)]
	var down: float = 2.0 if step < 2 else (0.0 if step == 4 else 1.0)
	var lean: float = roundf(1.0 + bite * 0.8)
	var neck: Vector2 = Vector2(lean, -1.0 + down)
	var grip: Vector2 = Vector2(3.0 + bite * 1.1, 4.0 + down * 0.5)
	var hips: float = 5.0 + down * 0.75
	_rig.arm(neck + Vector2(3.5, 2.5), grip + Vector2(4.0, 0.5), 1.5, true)
	_brace(
		Vector2(6.0, -7.0),
		Vector2(0.0, hips),
		Vector2(0.4 if step == 4 else 0.0, -0.9 if step < 2 else 0.0)
	)
	_rig.torso(neck, Vector2(bite * 0.3, hips))
	_dress(neck, hips)
	_scarf(neck, Vector2(-5.0, 0.0 - bite * 0.4), Vector2(-3.0 - bite * 0.5, 2.0))
	face = MinerRig.Face.STRAIN if step < 3 else MinerRig.Face.CALM
	_head(roundi(lean * 0.8), roundi(down), 1 if step < 2 else 0)
	_rig.drill(grip + Vector2(3.0, 0.0), Vector2.RIGHT, step, step < 2)
	_rig.arm(neck + Vector2(-2.5, 3.0), grip, 1.8)


## Astride the hole, he lifts the drill to his chin and rams it down with his weight.
func _dig_down() -> void:
	var bite: float = BITE[clampi(step, 0, 5)]
	var down: float = [3.0, 3.0, 2.0, 1.0, 0.0, 1.0][clampi(step, 0, 5)]
	var neck: Vector2 = Vector2(0.0, -1.0 + down)
	var grip: Vector2 = Vector2(4.0, 4.0 + bite * 0.9)
	var hips: float = 5.0 + down * 0.7
	_brace(Vector2(8.0, -7.0), Vector2(0.0, hips))
	_rig.torso(neck, Vector2(0.0, hips))
	_dress(neck, hips)
	_scarf(neck, Vector2(-4.0, -bite * 0.8), Vector2(-3.0, 2.0 - bite * 0.7))
	_rig.arm(neck + Vector2(3.5, 2.5), grip + Vector2(3.0, -2.0), -1.5, true)
	_rig.drill(grip, Vector2.DOWN, step, step < 2)
	_rig.arm(neck + Vector2(-3.0, 2.5), grip + Vector2(-2.0, -2.0), 1.8)
	face = MinerRig.Face.STRAIN if step < 3 else MinerRig.Face.CALM
	look = Vector2i(0, 1)
	_head(1, roundi(down), 1)


## From the knees up over his head.
func _dig_up() -> void:
	var bite: float = BITE[clampi(step, 0, 5)]
	var down: float = [0.0, 0.0, 1.0, 2.0, 3.0, 1.0][clampi(step, 0, 5)]
	var neck: Vector2 = Vector2(-1.0, -1.0 + down)
	var grip: Vector2 = Vector2(10.0, -6.0 - bite)
	_rig.arm(neck + Vector2(4.0, 2.0), grip + Vector2(1.0, 1.0), 1.5, true)
	_brace(Vector2(5.0, -5.0), Vector2(0.0, 5.0 + down * 0.75))
	_rig.torso(neck, Vector2(0.0, 5.0 + down * 0.75))
	_dress(neck, 5.0 + down * 0.75)
	_scarf(neck, Vector2(-3.0, 1.0), Vector2(-1.0, 4.0 + bite * 0.3))
	face = MinerRig.Face.STRAIN if step < 2 else MinerRig.Face.CALM
	look = Vector2i(0, -1)
	_rig.arm(neck + Vector2(0.0, 3.0), grip + Vector2(0.0, 3.0), 2.0)
	_head(-3, roundi(down), -1)
	_rig.drill(grip, Vector2.UP, step, step < 2)
	_rig.glove(grip + Vector2(-0.5, 2.0))


## The hand on the cable and the strap that carries him.
func _hold(hand: Vector2, neck: Vector2) -> void:
	_rig.limb(
		hand,
		neck + Vector2(-4.5, 2.0),
		0.7,
		[MinerRig.HARNESS_DARK, MinerRig.HARNESS, MinerRig.HARNESS, MinerRig.OUTLINE]
	)
	_rig.arm(neck + Vector2(-3.0 if hand.x < 6.0 else 1.0, 2.0), hand, 0.8)


func _hang() -> void:
	var swing: float = float(sway)
	var kick: float = [0.0, 1.0, 0.0, -1.0][step % 4]
	var neck: Vector2 = Vector2(1.0, 0.0)
	var hips: Vector2 = Vector2(roundf(1.0 - swing * 0.7), 6.0)
	var hand: Vector2 = HANDS[reach] + Vector2(roundf(swing * 1.2), 0.0)
	hook = hand
	_hold(hand, neck)
	_rig.leg(hips + Vector2(2.0, 0.0), Vector2(5.0 - swing * 1.7 - kick, 9.5), -0.6, true)
	_rig.leg(hips + Vector2(-2.0, 0.0), Vector2(-2.0 - swing * 2.2 + kick, 11.5), -0.9)
	_rig.torso(neck, hips)
	_dress(neck, hips.y)
	hook = hand
	_scarf(neck, Vector2(-3.0, 2.0), Vector2(-swing, 4.0))
	_head(1, 1)
	# The drill hangs from the free hand and swings with him.
	var grip: Vector2 = Vector2(9.0 - swing * 0.8, 5.0)
	_rig.drill(grip, Vector2(-swing * 0.08, 1.0).normalized(), 0)
	_rig.arm(neck + Vector2(3.0, 2.5), grip + Vector2(0.0, -3.0), 1.0)


## Down on the running cable: boots apart, the scarf over his head, eyes on what comes.
func _lower() -> void:
	var kick: float = [0.0, 1.0, 0.0, -1.0][step % 4]
	var neck: Vector2 = Vector2(0.0, 0.0)
	var hand: Vector2 = HANDS[reach] + Vector2(0.0, 1.0 if step % 2 == 0 else 0.0)
	_hold(hand, neck)
	_rig.leg(Vector2(2.5, 6.0), Vector2(7.0 + kick, 9.0), 0.8, true)
	_rig.leg(Vector2(-2.0, 6.0), Vector2(-5.0 + kick, 10.0), -0.7)
	_rig.torso(neck, Vector2(0.0, 6.0))
	_dress(neck, 6.0)
	hook = hand
	_scarf(neck, Vector2(-5.0, -3.0), Vector2(-1.0 + kick, -5.0))
	if look == Vector2i.ZERO:
		look = Vector2i(0, 1)
	_head(1, 0, 1)
	var grip: Vector2 = Vector2(9.0, 4.0)
	_rig.drill(grip, Vector2(0.35, 0.94), 0)
	_rig.arm(neck + Vector2(3.0, 2.5), grip + Vector2(-1.0, -2.0), 1.0)


## The winch has him: stretched along the cable, a hand on his helmet, his legs fly behind.
func _reel() -> void:
	var kick: float = [0.0, 1.5, 0.0, -1.5][step % 4]
	var way: Vector2 = Vector2.from_angle(float(reach) * PI / 4.0)
	var up: bool = way.y < -0.5
	var hand: Vector2 = HANDS[reach] + Vector2(roundf(float(sway)), 0.0)
	var neck: Vector2 = Vector2(roundf(way.x * 3.0), -1.0 if up else 1.0)
	var hips: Vector2 = Vector2(roundf(-way.x * 2.0), 6.0)
	_hold(hand, neck)
	_rig.drill(Vector2(hips.x + 5.0, 9.0), Vector2(-way.x * 0.6 - kick * 0.06, 1.0).normalized(), 0)
	var trail: Vector2 = Vector2(-way.x * 7.0 - float(sway), 12.5 if up else 9.5)
	_rig.leg(hips + Vector2(1.5, 0.0), trail + Vector2(2.0 + kick, -1.5), -1.2, true)
	_rig.leg(hips + Vector2(-1.5, 0.0), trail + Vector2(-2.0 - kick * 0.6, 0.5), -1.2)
	_rig.torso(neck, hips)
	_dress(neck, hips.y)
	hook = hand
	var flow: Vector2 = Vector2(-way.x * 5.0 - 2.0, 5.0 if up else 0.0)
	_scarf(neck, flow * 0.6, flow + Vector2(kick * 0.6, 0.0))
	if look == Vector2i.ZERO:
		look = Vector2i(roundi(way.x), roundi(way.y))
	var at: Vector2i = Vector2i(roundi(neck.x) + 1, roundi(neck.y) + 1)
	_head(at.x, at.y, -1 if up else 0)
	if reach == 7 or reach == 0:
		_rig.arm(neck + Vector2(-2.0, 2.5), hand.lerp(neck + Vector2(3.0, 2.0), 0.35), 1.0)
		return
	# The free hand keeps the helmet on.
	_rig.glove(Vector2(float(at.x) + 7.0, float(at.y) - 8.0))
	_rig.limb(neck + Vector2(4.0, 2.5), neck + Vector2(8.0, 0.0), 1.6, MinerRig.SUIT_FAR)
	_rig.limb(
		neck + Vector2(8.0, 0.0),
		Vector2(float(at.x) + 7.5, float(at.y) - 6.5),
		1.4,
		MinerRig.SUIT_FAR
	)


## Hand over hand up the rock, seen from behind.
func _climb() -> void:
	var share: float = float(step % 6) / 6.0
	var pull: float = sin(share * TAU)
	var side: float = roundf(cos(share * TAU))
	var neck: Vector2 = Vector2(side, 0.0)
	_rig.leg(Vector2(3.0, 6.0), Vector2(5.0, 9.5 + pull * 2.5), 0.0, true)
	_rig.leg(Vector2(-3.0, 6.0), Vector2(-6.0, 9.5 - pull * 2.5), 0.0, true)
	_rig.arm(neck + Vector2(4.0, 2.0), Vector2(10.0, -9.0 - pull * 4.0), 2.0)
	_rig.arm(neck + Vector2(-4.0, 2.0), Vector2(-10.0, -9.0 + pull * 4.0), -2.0)
	_rig.torso(neck, Vector2(0.0, 6.0), true)
	hook = Vector2(0.0, 2.0)
	_rig.head_from_behind(Vector2i(roundi(side), 0))
	_rig.collar(neck + Vector2(-0.5, 0.0))
	_rig.tail(
		PackedVector2Array(
			[neck + Vector2(1.0, 1.0), neck + Vector2(3.0, 5.0), Vector2(2.0 + side, 9.0)]
		)
	)
	bag = Vector2i(4, 7)


## Knees and arms take the fall, the scarf comes down last.
func _land() -> void:
	var down: float = float(crouch)
	var neck: Vector2 = Vector2(1.0, -1.0 + down)
	_rig.arm(neck + Vector2(3.0, 2.0), Vector2(11.0, 1.0 + down * 0.6), -2.0, true)
	_stand(Vector2(7.0, -7.0), 1.0, down)
	_scarf(neck, Vector2(-4.0, -3.0), Vector2(-3.0, -4.0 + down * 0.5))
	face = MinerRig.Face.SHUT if crouch > 3 and face == MinerRig.Face.CALM else face
	_head(1, roundi(down), 1)
	_rig.drill(Vector2(9.0, 3.0 + down * 0.7), Vector2(0.94, 0.34), 0)
	_rig.arm(neck + Vector2(-3.0, 2.5), Vector2(-10.0, 2.0 + down * 0.3), 1.5)


## Something comes down: he ducks with an arm over his helmet and does not let it out of sight.
func _guard() -> void:
	var down: float = 3.0 + float(step % 2)
	var neck: Vector2 = Vector2(-1.0, -1.0 + down)
	_rig.drill(Vector2(11.0, 1.0), Vector2.DOWN, 0)
	_stand(Vector2(5.0, -6.0), -1.0, down)
	_scarf(neck, Vector2(-3.0, 1.0), Vector2(-1.0, 3.0))
	_rig.arm(neck + Vector2(4.0, 2.0), Vector2(8.0, -11.0 + down), -3.0, true)
	_rig.arm(neck + Vector2(-4.0, 2.0), Vector2(-10.0, -11.0 + down), 3.0)
	_head(-1, roundi(down), 0)
	_rig.glove(Vector2(7.0, -12.0 + down))
	_rig.glove(Vector2(-9.0, -12.0 + down))


## No air: bent over, a hand at his throat, shaking.
func _gasp() -> void:
	var heave: float = [0.0, 1.0, 2.0, 1.0][step % 4]
	var shake: float = 1.0 if step % 2 == 0 else 0.0
	var down: float = 2.0 + heave
	var neck: Vector2 = Vector2(2.0 + shake, -1.0 + down)
	_rig.drill(Vector2(12.0, 1.0), Vector2.DOWN, 0)
	_rig.arm(neck + Vector2(3.0, 2.5), Vector2(6.0, 9.0), 1.5, true)
	_stand(Vector2(4.0, -5.0), neck.x, down)
	_scarf(neck, Vector2(-3.0, 2.0), Vector2(0.0, 3.0))
	_rig.arm(neck + Vector2(-3.0, 3.0), neck + Vector2(3.5, 3.5), 2.0)
	_head(roundi(neck.x) + 1, roundi(down) - 1, 0)


## Both fists to the roof, and a hop as high as a tunnel lets him.
func _joy() -> void:
	var hop: float = float(HOP[step % 8])
	var down: float = maxf(hop, 0.0)
	var up: float = minf(hop, 0.0)
	var neck: Vector2 = Vector2(0.0, -1.0 + hop)
	var hips: float = 5.0 + down * 0.75 + up
	var ground: float = 10.0 + up
	var wave: float = 1.0 if step % 2 == 0 else -1.0
	var hands: float = -10.0 + hop if up < 0.0 or step == 1 else -4.0 + hop
	_rig.arm(neck + Vector2(4.0, 2.0), Vector2(12.0, hands - wave), -2.0, true)
	var spread: float = 7.0 if up < 0.0 else 4.0
	_rig.leg(Vector2(2.5, hips), Vector2(spread, ground), up * -0.3, true)
	_rig.leg(Vector2(-2.0, hips), Vector2(-spread, ground + (up * 0.5)), up * 0.3)
	_rig.torso(neck, Vector2(0.0, hips))
	_dress(neck, hips)
	_scarf(neck, Vector2(-4.0, hop * 0.8), Vector2(-3.0, 2.0 + hop))
	face = MinerRig.Face.JOY
	_rig.arm(neck + Vector2(-4.0, 2.0), Vector2(-12.0, hands + wave), 2.0)
	_head(0, roundi(hop), 0)


func _hurt() -> void:
	var kick: float = [3.0, 2.0, 1.0, 0.0][clampi(step, 0, 3)]
	var neck: Vector2 = Vector2(-1.0 - kick, 1.0)
	_rig.arm(neck + Vector2(3.5, 2.0), Vector2(9.0, -6.0 + kick), 2.0, true)
	_rig.leg(Vector2(2.0, 6.0), Vector2(7.0, 10.0 - kick), 1.2, true)
	_rig.leg(Vector2(-2.0, 6.0), Vector2(-5.0, 10.0), 0.0)
	_rig.torso(neck, Vector2(0.0, 6.0))
	_dress(neck, 6.0)
	_scarf(neck, Vector2(2.0, 4.0), Vector2(4.0, 1.0))
	face = MinerRig.Face.PAIN
	_rig.arm(neck + Vector2(-3.5, 2.0), Vector2(-14.0, -4.0 + kick), 2.0)
	_head(roundi(neck.x) + 1, 1, 0)
	_rig.drill(Vector2(12.0, 3.0), Vector2(0.5, 0.86), 0)


## Out of air on the cable: he hangs in his harness, everything points down.
func _limp() -> void:
	var swing: float = float(sway)
	var neck: Vector2 = Vector2(1.0, 1.0)
	_rig.arm(neck + Vector2(3.0, 2.0), Vector2(7.0 - swing, 11.0), 0.0, true)
	_rig.leg(Vector2(3.0, 7.0), Vector2(4.0 - swing * 2.0, 12.5), -1.0, true)
	_rig.leg(Vector2(-1.0, 7.0), Vector2(-2.0 - swing * 2.0, 13.0), -1.0)
	_rig.torso(neck, Vector2(1.0, 7.0))
	_dress(neck, 7.0)
	hook = Vector2(-5.0, 0.0)
	_scarf(neck, Vector2(-2.0, 3.0), Vector2(-swing * 0.5, 4.0))
	face = MinerRig.Face.OUT
	_head(3, 4, 1)
	_rig.arm(neck + Vector2(-3.0, 2.5), Vector2(-4.0 - swing, 11.0), 0.0)


## He sways, his knees give in, he lies there.
func _faint() -> void:
	hook = Vector2(-3.0, 8.0)
	if step >= 4:
		_lie(1 if step == 4 else 0)
		return
	var down: float = [1.0, 3.0, 6.0, 7.0][step]
	var lean: float = [-1.0, 1.0, 2.0, -3.0][step]
	var neck: Vector2 = Vector2(lean, -1.0 + down)
	var hips: float = minf(5.0 + down * 0.8, 9.0)
	_rig.arm(neck + Vector2(3.0, 2.0), Vector2(7.0, 5.0 + down), 0.5, true)
	if step < 2:
		_stand(Vector2(4.0, -4.0), lean, down)
	else:
		# On his knees, the boots behind him.
		_rig.leg(Vector2(2.0, hips), Vector2(-4.0, 11.0), -1.2, true)
		_rig.leg(Vector2(-2.0, hips), Vector2(-8.0, 11.0), -1.2)
		_rig.torso(neck, Vector2(0.0, hips))
		_dress(neck, hips)
	_scarf(neck, Vector2(-3.0, 1.0), Vector2(-1.0, 3.0))
	face = MinerRig.Face.OUT if step > 0 else MinerRig.Face.FEAR
	if step == 0:
		_rig.arm(neck + Vector2(-3.0, 2.5), Vector2(-9.0, -5.0), 2.5)
	_head(roundi(lean), roundi(down), 1 if step < 3 else -1)
	if step > 0:
		_rig.arm(neck + Vector2(-3.0, 2.5), Vector2(-6.0, 5.0 + down), 0.0)


## On his back beside his drill, one knee up. up: he bounces once.
func _lie(up: int) -> void:
	var y: float = 9.0 - float(up) * 2.0
	bag = NO_BAG
	hook = Vector2(-3.0, y)
	_rig.drill(Vector2(7.0, 12.0), Vector2.RIGHT, 0)
	_rig.limb(Vector2(7.0, y + 1.0), Vector2(11.0, y - 5.0), 1.9, MinerRig.SUIT_FAR)
	_rig.limb(Vector2(11.0, y - 5.0), Vector2(13.0, y + 0.0), 1.7, MinerRig.SUIT_FAR)
	_rig.boot(Vector2(14.0, 10.0), 0.0, true)
	_rig.limb(Vector2(1.0, y), Vector2(7.0, y + 0.5), 3.6, MinerRig.SUIT)
	_rig.limb(
		Vector2(2.0, y - 3.0),
		Vector2(2.0, y + 3.0),
		0.6,
		[MinerRig.HARNESS_DARK, MinerRig.HARNESS, MinerRig.HARNESS, MinerRig.OUTLINE]
	)
	_rig.limb(Vector2(7.0, y + 1.5), Vector2(13.0, y + 2.5), 1.8, MinerRig.SUIT)
	_rig.limb(Vector2(16.0, y - 1.0), Vector2(16.0, y + 3.0), 1.6, MinerRig.BOOT)
	_rig.limb(Vector2(-2.0, y - 2.5), Vector2(-2.0, y + 3.0), 1.6, MinerRig.SCARF)
	_rig.head_on_the_ground(Vector2i(-3, roundi(y)), lamp)
	_rig.arm(Vector2(0.0, y + 1.0), Vector2(1.0, 12.0), 1.5)
