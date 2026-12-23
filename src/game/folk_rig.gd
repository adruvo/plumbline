class_name FolkRig
extends RefCounted
## Paints the people of the yard and of the mine with the tools of the miner (MinerRig): big
## heads with real faces, round limbs, light from above. Who somebody is has to be clear from
## the outline alone: the smith is wide, the scholar tall and thin, the porter all hat, the
## hermit all beard. Places are pixels from the middle of a tile, the ground is under row 13.

const FACE: Vector2i = Vector2i(-6, -11)
const FACE_SIZE: Vector2i = Vector2i(12, 11)
const WOOD: Color = Color("9a6638")
const BOOK: Color = Color("f3e3c0")

var _rig: MinerRig = MinerRig.new()
var _look: Dictionary = {}
var _who: FolkArt.Who
var _pose: FolkArt.Pose
var _step: int = 0
var _hip: int = 6
var _top: int = -3
var _shift: Vector2i = Vector2i.ZERO


static func paint(who: FolkArt.Who, pose: FolkArt.Pose, step: int) -> ImageTexture:
	return ImageTexture.create_from_image(FolkRig.new().draw(who, pose, step))


static func ramp_of(tone: Color) -> Array[Color]:
	return [tone.darkened(0.34), tone, tone.lightened(0.32), tone.darkened(0.72)]


func draw(who: FolkArt.Who, pose: FolkArt.Pose, step: int) -> Image:
	_who = who
	_pose = pose
	_step = step
	_look = FolkArt.LOOKS[who]
	var small: bool = _look.has("small")
	var sits: bool = pose == FolkArt.Pose.SIT or pose == FolkArt.Pose.NAP
	_hip = 8 if small else (7 if sits else 6)
	_top = _hip - (5 if small else 8)
	# Breath, the bob of a walk, and the weight of a blow.
	var dip: int = step % 2 if pose != FolkArt.Pose.WORK else (1 if step == 2 else 0)
	_top += dip if pose != FolkArt.Pose.WALK else -dip
	_shift = Vector2i(1 if pose == FolkArt.Pose.WORK and step == 2 else 0, _top + 1)
	if pose == FolkArt.Pose.NAP:
		_shift += Vector2i(2, 2)
	_behind()
	_arm(false)
	_legs()
	_trunk()
	_head()
	_beard()
	_hat()
	_arm(true)
	return _rig.finish(true)


func _color(part: String) -> Color:
	var tone: Color = _look[part]
	return tone


## What hangs on the back: hair, a sack, the tails of a coat.
func _behind() -> void:
	match _who:
		FolkArt.Who.HERMIT:
			var hair: Array[Color] = ramp_of(_color("hair"))
			_rig.limb(_head_at(-5, -8), _head_at(-7, 3), 3.4, hair, 2.0)
		FolkArt.Who.PORTER:
			var sack: Array[Color] = ramp_of(Color("b98a52"))
			_rig.limb(Vector2(-7, _top + 3), Vector2(-7, _top + 6), 4.0, sack, 4.6)
			_rig.box(-9, _top - 2, 4, 2, Color("e8c480"))
		FolkArt.Who.GIRL:
			var hair: Array[Color] = ramp_of(_color("hair"))
			var swing: int = _step % 2
			_rig.limb(_head_at(-6, -5), _head_at(-10 - swing, 0), 1.9, hair, 1.4)
			_rig.box(roundi(_head_at(-8, 0).x), _shift.y - 5, 3, 2, Color("ff5a4e"))


func _legs() -> void:
	var tone: Array[Color] = ramp_of(_color("legs"))
	var far: Array[Color] = ramp_of(_color("legs").darkened(0.25))
	if _pose == FolkArt.Pose.SIT or _pose == FolkArt.Pose.NAP:
		_rig.limb(Vector2(1, _hip), Vector2(8, _hip), 2.0, far)
		_rig.limb(Vector2(8, _hip), Vector2(8, 10), 1.7, far)
		_rig.boot(Vector2(8, 10), 0.0, true)
		_rig.limb(Vector2(-1, _hip + 1), Vector2(6, _hip + 1), 2.3, tone)
		_rig.limb(Vector2(6, _hip + 1), Vector2(6, 10), 1.9, tone)
		_rig.boot(Vector2(6, 10), 0.0, false)
		return
	var feet: PackedVector2Array = [Vector2(3, 10), Vector2(-3, 10)]
	if _pose == FolkArt.Pose.WALK:
		feet = ([
			PackedVector2Array([Vector2(-5, 9), Vector2(5, 10)]),
			PackedVector2Array([Vector2(1, 8), Vector2(0, 10)]),
			PackedVector2Array([Vector2(5, 10), Vector2(-5, 9)]),
			PackedVector2Array([Vector2(0, 10), Vector2(1, 8)])
		][_step])
	elif _pose == FolkArt.Pose.WORK:
		feet = [Vector2(5, 10), Vector2(-5, 10)]
	if _look.has("skirt"):
		tone = MinerRig.SKIN
		far = MinerRig.SKIN
	for leg: int in 2:
		var hip: Vector2 = Vector2(2 if leg == 0 else -2, _hip)
		_rig.limb(hip, feet[leg], 2.1, far if leg == 0 else tone, 1.8)
		_rig.boot(feet[leg], 0.0, leg == 0)


## The body, row by row: the coat with its light, what he wears in front, belt and buttons.
func _trunk() -> void:
	var coat: Array[Color] = ramp_of(_color("coat"))
	var front: Array[Color] = ramp_of(_color("front"))
	var half: int = _look.get("wide", 5)
	var skirt: bool = _look.has("skirt")
	var last: int = _hip + (3 if skirt or _look.has("long") else 1)
	for y: int in range(_top, last + 1):
		var share: float = float(y - _top) / float(last - _top)
		var wide: int = half - (1 if y == _top else 0)
		if skirt:
			wide = roundi(lerpf(float(half) - 0.5, float(half) + 2.5, share * share))
		for x: int in range(-wide, wide + 1):
			var tone: Color = coat[1]
			if x <= -wide + 1:
				tone = coat[0]
			elif x >= wide - 2 and share < 0.7:
				tone = coat[2]
			if x >= -1 and x <= wide - 2 and (not skirt or share < 0.45):
				tone = front[2] if x == wide - 2 else front[1]
				if x == -1:
					tone = front[0]
			_rig.dot(x, y, tone)
	if not skirt:
		_rig.box(-half, _hip, half * 2 + 1, 1, MinerRig.BELT)
		_rig.box(1, _hip, 2, 1, MinerRig.BRASS[2])
	if _who == FolkArt.Who.KEEPER:
		for button: int in 3:
			_rig.dot(-2, _top + 2 + button * 2, MinerRig.BRASS[2])
	elif _who == FolkArt.Who.PORTER:
		_rig.box(-2, _top, 1, 5, front[2])
		_rig.box(3, _top, 1, 5, front[2])
		_rig.dot(-2, _top + 4, MinerRig.BRASS[2])
		_rig.dot(3, _top + 4, MinerRig.BRASS[2])
	elif _who == FolkArt.Who.HERMIT:
		_rig.box(-4, _hip - 1, 3, 3, Color("4fa08a"))
		_rig.box(2, _hip + 1, 3, 2, Color("d08a4a"))
	if _who == FolkArt.Who.SCHOLAR or _who == FolkArt.Who.STOKER:
		var scarf: Array[Color] = MinerRig.SCARF
		if _who == FolkArt.Who.SCHOLAR:
			scarf = ramp_of(Color("ffd98a"))
		_rig.limb(Vector2(-3, _top), Vector2(4, _top), 1.3, scarf)


func _head_at(x: int, y: int) -> Vector2:
	return Vector2(x + _shift.x, y + _shift.y)


func _dot(x: int, y: int, tone: Color) -> void:
	_rig.dot(x + _shift.x, y + _shift.y, tone)


func _box(x: int, y: int, wide: int, tall: int, tone: Color) -> void:
	_rig.box(x + _shift.x, y + _shift.y, wide, tall, tone)


func _head() -> void:
	var skin: Array[Color] = MinerRig.SKIN
	var hair: Array[Color] = ramp_of(_color("hair"))
	for y: int in FACE_SIZE.y:
		for x: int in FACE_SIZE.x:
			var corner: bool = (y == 0 or y == FACE_SIZE.y - 1) and (x == 0 or x == 11)
			if corner:
				continue
			var tone: Color = skin[1]
			if y >= FACE_SIZE.y - 2 or x == 0:
				tone = skin[0]
			elif y < 5 and x > 5:
				tone = skin[2]
			_dot(FACE.x + x, FACE.y + y, tone)
	# An ear, a nose, and red cheeks.
	_box(-4, -5, 2, 3, skin[0])
	_dot(-4, -5, skin[1])
	_box(5, -4, 2, 2, skin[1])
	_dot(6, -4, skin[2])
	_dot(-1, -3, Color("ee8a72"))
	_dot(4, -2, Color("ee8a72"))
	if _who != FolkArt.Who.SMITH:
		_box(-7, -11, 3, 6, hair[1])
		_box(-7, -11, 1, 6, hair[0])
		_box(-6, -13, 11, 3, hair[1])
		_box(-4, -13, 8, 1, hair[2])
		_box(-3, -10, 8, 1, hair[0])
	var face: MinerRig.Face = MinerRig.Face.CALM
	if _pose == FolkArt.Pose.NAP:
		face = MinerRig.Face.SHUT
	elif _pose == FolkArt.Pose.WAVE:
		face = MinerRig.Face.JOY
	elif _pose == FolkArt.Pose.WORK and _step == 2:
		face = MinerRig.Face.STRAIN
	var look: Vector2i = Vector2i(0, 1) if _pose == FolkArt.Pose.READ else Vector2i.ZERO
	for number: int in 2:
		_rig.eye(_shift.x + number * 4 - 2, _shift.y - 7, 1, number, face, look)
	_rig.mouth(_shift.x, _shift.y - 2, 1, face)
	if _look.has("glasses"):
		for lens: int in 2:
			var x: int = -3 + lens * 4
			_box(x, -8, 5, 1, Color("ffd980"))
			_box(x, -4, 5, 1, Color("c08a34"))
			_box(x + 4, -7, 1, 3, Color("ffd980"))
		_box(-6, -7, 3, 1, Color("c08a34"))
	elif _who != FolkArt.Who.GIRL:
		# Brows make a face from far away.
		_box(-2, -9, 3, 1, hair[0])
		_box(2, -9, 3, 1, hair[0])


func _beard() -> void:
	if not _look.has("beard"):
		return
	var hair: Array[Color] = ramp_of(_color("hair"))
	var long: int = _look["beard"]
	for y: int in range(-3, long):
		var share: float = clampf(float(y + 1) / float(long + 1), 0.0, 1.0)
		var half: int = roundi(lerpf(5.4, 1.4, share * share))
		for x: int in range(1 - half, 1 + half + 1):
			if y < -1 and x > -3 and x < 5:
				continue
			var lit: bool = (x * 3 + y * 2) % 7 == 0 or y == -1 and x > 1
			_dot(x, y, hair[2] if lit else (hair[0] if x == 1 - half else hair[1]))
	# The moustache over the mouth.
	_box(-1, -2, 7, 1, hair[2])
	_dot(-2, -1, hair[2])
	_dot(6, -1, hair[2])
	if _pose == FolkArt.Pose.WAVE:
		_box(1, 0, 3, 1, Color("8a2a34"))


func _hat() -> void:
	match _who:
		FolkArt.Who.KEEPER:
			# A top hat that was sat on, with a brass band.
			var felt: Array[Color] = ramp_of(_color("hat"))
			for y: int in 8:
				var lean: int = 1 if y < 4 else 0
				_box(-5 - lean, -21 + y, 10, 1, felt[1])
				_box(-5 - lean, -21 + y, 2, 1, felt[0])
				_box(2 - lean, -21 + y, 2, 1, felt[2])
			_box(-5, -14, 10, 2, MinerRig.BRASS[1])
			_box(1, -14, 3, 1, MinerRig.BRASS[2])
			_box(-9, -12, 18, 2, felt[1])
			_box(-9, -11, 18, 1, felt[0])
			_box(7, 0, 4, 1, Color("5a3420"))
			_box(10, -3, 3, 3, Color("8a4a2a"))
			_box(10, -3, 3, 1, Color("ff9a3c"))
		FolkArt.Who.PORTER:
			var straw: Array[Color] = ramp_of(_color("hat"))
			_box(-4, -16, 9, 4, straw[1])
			_box(-3, -17, 7, 1, straw[2])
			_box(-4, -13, 9, 1, Color("c8402e"))
			_box(-11, -12, 22, 2, straw[1])
			_box(-10, -12, 19, 1, straw[2])
			_box(-11, -10, 22, 1, straw[0])
		FolkArt.Who.SMITH:
			# Not one hair on the head, all of them are in the beard.
			_box(-4, -12, 8, 1, MinerRig.SKIN[2])
			_box(-6, -10, 12, 2, Color("3f6f8a"))
			_box(0, -10, 5, 1, Color("7ab4cc"))
			_box(-9, -10, 3, 1, Color("3f6f8a"))
			_box(-10, -9, 3, 1, Color("2c5068"))
		FolkArt.Who.SCHOLAR:
			var hair: Array[Color] = ramp_of(_color("hair"))
			_rig.limb(_head_at(-5, -15), _head_at(-4, -15), 3.6, hair)
			_box(-9, -18, 10, 1, Color("f3e3c0"))
			_box(0, -19, 2, 2, Color("ff8a5c"))
		FolkArt.Who.CLOCKMAKER:
			# Two buns, a loupe on the brow, and a key in her back that winds her up.
			var hair: Array[Color] = ramp_of(_color("hair"))
			_rig.limb(_head_at(-6, -14), _head_at(-6, -14), 3.2, hair)
			_rig.limb(_head_at(4, -15), _head_at(4, -15), 3.2, hair)
			_box(1, -11, 5, 4, MinerRig.BRASS[1])
			_box(2, -10, 3, 2, Color("bff4ff"))
			_box(-11, 4, 5, 2, MinerRig.BRASS[1])
			_rig.limb(_head_at(-12, 2), _head_at(-12, 2), 2.0, MinerRig.BRASS)
			_rig.limb(_head_at(-12, 7), _head_at(-12, 7), 2.0, MinerRig.BRASS)
		FolkArt.Who.GARDENER:
			# The hat grew there by itself.
			for y: int in 7:
				var half: int = [4, 7, 9, 10, 11, 11, 10][y]
				_box(-half, -18 + y, half * 2 + 1, 1, Color("e0506a") if y < 5 else Color("8e2a48"))
			for spot: Vector2i in [
				Vector2i(-7, -15), Vector2i(-2, -17), Vector2i(3, -14), Vector2i(7, -15)
			]:
				_box(spot.x, spot.y, 3, 2, Color("fff0e0"))
			_box(-10, -11, 21, 1, Color("f6e0c0"))
		FolkArt.Who.GIRL:
			_box(1, -14, 4, 2, Color("ff5a4e"))
			_dot(3, -15, Color("ff9a88"))
		FolkArt.Who.BOY:
			# The helmet is one for grown up men.
			_box(-6, -15, 12, 4, MinerRig.BRASS[1])
			_box(-4, -16, 8, 1, MinerRig.BRASS[2])
			_box(-3, -15, 4, 2, Color("fff0b0"))
			_box(-8, -11, 16, 2, Color("b5761e"))
			_box(5, -14, 3, 3, Color("fffbe0"))
		FolkArt.Who.STOKER:
			_box(-7, -14, 13, 4, Color("d0432e"))
			_box(-5, -14, 9, 1, Color("ff8064"))
			_box(-10, -12, 4, 2, Color("a02a22"))
			for lens: int in 2:
				_box(-2 + lens * 5, -13, 4, 3, MinerRig.BRASS[1])
				_box(-1 + lens * 5, -12, 2, 1, Color("ffe08a"))
			# Coal on the cheeks.
			_box(-3, -3, 2, 1, Color("6a4438"))
			_box(4, -1, 2, 1, Color("6a4438"))


func _arm(near: bool) -> void:
	var half: int = _look.get("wide", 5)
	var bare: bool = _who == FolkArt.Who.SMITH or _who == FolkArt.Who.STOKER
	var tone: Color = _color("coat")
	var sleeve: Array[Color] = MinerRig.SKIN if bare else ramp_of(tone)
	if not near and not bare:
		sleeve = ramp_of(tone.darkened(0.22))
	var thick: float = 2.5 if _who == FolkArt.Who.SMITH else 1.8
	var from: Vector2 = Vector2(1 - half if near else half - 1, _top + 2)
	var hand: Vector2 = from + Vector2(-1.0 if near else 1.0, 7.0)
	var bend: float = 1.0
	match _pose:
		FolkArt.Pose.WALK:
			var swing: float = [4.0, 0.0, -4.0, 0.0][_step]
			hand = from + Vector2(swing if near else -swing, 6.0)
		FolkArt.Pose.WAVE:
			if not near:
				hand = from + Vector2(5.0 + float(_step) * 3.0, -11.0)
		FolkArt.Pose.WORK:
			hand = [Vector2(-3, -15), Vector2(9, -7), Vector2(11, 5)][_step]
			if not near:
				hand += Vector2(2, 1)
			bend = [-2.0, -1.0, 1.0][_step]
		FolkArt.Pose.SIT, FolkArt.Pose.NAP:
			hand = Vector2(5.0 if near else 8.0, float(_hip) - 1.0)
		FolkArt.Pose.READ:
			hand = Vector2(7.0 if near else 9.0, float(_top) + 5.0)
	if near and _pose == FolkArt.Pose.WORK:
		_tool(hand)
	var elbow: Vector2 = from + (hand - from) * 0.5
	elbow += (hand - from).orthogonal().normalized() * bend
	_rig.limb(from, elbow, thick, sleeve)
	_rig.limb(elbow, hand, thick, sleeve, thick - 0.4)
	_rig.limb(hand, hand, 1.9, MinerRig.SKIN)
	if near and _pose == FolkArt.Pose.READ:
		_book(Vector2i(hand))
	elif near and _who == FolkArt.Who.HERMIT and _pose == FolkArt.Pose.SIT:
		# A mug that keeps his hands warm.
		_rig.box(6, _hip - 5, 4, 5, Color("c8d2da"))
		_rig.box(6, _hip - 5, 4, 1, Color("6a3a20"))
		_rig.box(10, _hip - 4, 1, 3, Color("8a96a2"))


func _book(at: Vector2i) -> void:
	_rig.box(at.x - 3, at.y - 6, 11, 8, Color("a03c3c"))
	_rig.box(at.x - 2, at.y - 7, 4, 8, BOOK)
	_rig.box(at.x + 3, at.y - 7, 4, 8, Color("fff6de"))
	_rig.box(at.x + 2, at.y - 7, 1, 8, Color("b89a6a"))
	for line: int in 3:
		_rig.box(at.x - 1, at.y - 5 + line * 2, 2, 1, Color("a89272"))
		_rig.box(at.x + 4, at.y - 5 + line * 2, 2, 1, Color("a89272"))


## The hammer of the smith, the shovel of the stoker.
func _tool(hand: Vector2) -> void:
	var way: Vector2 = [Vector2(-0.8, -0.6), Vector2(0.6, -0.8), Vector2(0.95, 0.3)][_step]
	var handle: Array[Color] = ramp_of(WOOD)
	if _who == FolkArt.Who.STOKER:
		way = [Vector2(-0.6, 0.8), Vector2(0.9, -0.4), Vector2(0.95, 0.3)][_step]
		_rig.limb(hand - way * 7.0, hand + way * 7.0, 0.8, handle)
		_rig.limb(hand + way * 8.0, hand + way * 11.0, 2.8, MinerRig.STEEL, 2.0)
		return
	_rig.limb(hand - way * 2.0, hand + way * 8.0, 0.9, handle)
	var side: Vector2 = way.orthogonal() * 3.0
	_rig.limb(hand + way * 9.0 - side, hand + way * 9.0 + side, 2.4, MinerRig.STEEL)
