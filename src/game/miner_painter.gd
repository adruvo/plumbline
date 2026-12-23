class_name MinerPainter
extends RefCounted
## The miner: which pose he takes, which frame of it is due, and the picture of it. MinerRig
## paints a frame in code the first time it is needed, then it is kept for good. Whoever draws
## him sets what he is doing here and owns the canvas (MineActors, the shop, the last screens).

enum Pose {
	IDLE,
	WALK,
	DIG_SIDE,
	DIG_DOWN,
	DIG_UP,
	HANG,
	CLIMB,
	REEL,
	HURT,
	BLACKOUT,
	LOWER,
	LAND,
	GUARD,
	GASP,
	JOY,
	LIMP
}

const BAG_DARK: Color = Color("5a3620")
const BAG_LIGHT: Color = Color("ab7444")
const STAR: Color = Color("ffd66b")
## World units per art pixel.
const ART: float = 16.0 / 28.0
## Seconds of a bite until the drill is drawn back again, as the sim times its hits.
const BITE_SECONDS: float = 0.15
## When the next picture of the faint comes, in seconds.
const FAINT_STEPS: Array[float] = [0.28, 0.5, 0.75, 0.95, 1.1]
## A squash of one is this many pixels of bent knees.
const CROUCH: float = 24.0
## A bag this full bends him.
const HEAVY: float = 0.8
const TURNS: float = 4.0

static var _frames: Dictionary[int, Frame] = {}
static var _bags: Dictionary[int, ImageTexture] = {}
## Painted ahead on another thread, not yet textures.
static var _ahead: Dictionary[int, Frame] = {}
static var _lock: Mutex = Mutex.new()

var pose: Pose = Pose.IDLE
## 1 looks right, -1 looks left.
var flip: float = 1.0
var clock: float = 0.0
## Seconds since he took this pose. Far away it shows the end of it.
var age: float = INF
## Grows with the way he walked or climbed, in tiles.
var stride: float = 0.0
## 0 when the drill hits .. 1 when it is drawn back. Below 0 it follows the clock.
var bite: float = -1.0
## 0 empty .. 1 full.
var load_share: float = 0.0
## Color of the best ore in the bag.
var ore: Color = Color("f0a25a")
## Where the cable pulls, from his middle. Only used while he hangs on it.
var pull: Vector2 = Vector2.UP
var hooked: bool = true
var swing: float = 0.0
## Above 0 pressed down on his boots.
var squash: float = 0.0
var lamp_on: bool = true
## Above 0 light from above lies on him.
var rim: float = 0.0
var face: MinerRig.Face = MinerRig.Face.CALM
## Where his eyes go, in the world. Zero for straight ahead.
var look: Vector2 = Vector2.ZERO
## No ground under him.
var loose: bool = false


## A picture and what is tied to it.
class Frame:
	extends RefCounted
	var image: Image
	var texture: ImageTexture
	var hook: Vector2
	var bag: Vector2i


## What he is doing right now. digging: the drill bit something a moment ago.
static func pick(sim: MineSim, digging: bool, hurt: bool) -> Pose:
	if sim.state == MineSim.State.LOST:
		return Pose.BLACKOUT if stands(sim) or sim.cable_cut else Pose.LIMP
	if hurt:
		return Pose.HURT
	var moving: bool = sim.move_left > 0
	if moving and sim.reeling:
		return Pose.REEL
	if digging and not moving:
		return dig_pose(sim.facing)
	if moving and sim.cell.y < sim.prev_cell.y:
		return Pose.CLIMB
	if stands(sim):
		return Pose.WALK if moving else Pose.IDLE
	if sim.cable_cut:
		return Pose.CLIMB
	return Pose.LOWER if moving and sim.cell.y > sim.prev_cell.y else Pose.HANG


static func dig_pose(facing: Vector2i) -> Pose:
	if facing.y == 0:
		return Pose.DIG_SIDE
	return Pose.DIG_DOWN if facing.y > 0 else Pose.DIG_UP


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
	return [Pose.HANG, Pose.REEL, Pose.LOWER, Pose.LIMP].has(wanted)


static func digs(wanted: Pose) -> bool:
	return [Pose.DIG_SIDE, Pose.DIG_DOWN, Pose.DIG_UP].has(wanted)


## Where the cable is tied to him, from his middle, in world units.
func hook() -> Vector2:
	var frame: Frame = _look_up(_now())
	return (frame.hook + Vector2(0.5, 0.5)) * Vector2(flip, 1.0) * ART


func paint(on: CanvasItem, at: Vector2, zoom: float = 1.0) -> void:
	var now: MinerFrames = _now()
	var frame: Frame = _look_up(now)
	on.draw_set_transform(at * zoom, 0.0, Vector2(ART * flip, ART) * zoom)
	var tone: Color = Color.WHITE
	if pose == Pose.HURT:
		var strong: bool = Juice.fewer_flashes or fmod(clock * 12.0, 1.0) < 0.5
		tone = Color(1.0, 0.74, 0.7) if strong else Color.WHITE
	var corner: Vector2 = -Vector2(MinerRig.MIDDLE)
	var sack: bool = frame.bag != MinerFrames.NO_BAG
	if sack and now.pose != Pose.CLIMB:
		on.draw_texture(_bag(), corner + Vector2(frame.bag), tone)
	on.draw_texture(frame.texture, corner, tone)
	if sack and now.pose == Pose.CLIMB:
		on.draw_texture(_bag(), corner + Vector2(frame.bag), tone)
	_accents(on, now)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Paints what every dive needs, on the thread that calls it.
static func paint_ahead() -> void:
	MinerRig.prepare()
	for way: Pose in [
		Pose.IDLE,
		Pose.WALK,
		Pose.DIG_SIDE,
		Pose.DIG_DOWN,
		Pose.LOWER,
		Pose.HANG,
		Pose.REEL,
		Pose.HURT
	]:
		for step: int in 8:
			var next: MinerFrames = MinerFrames.new()
			next.pose = way
			next.step = step
			next.rim = true
			next.settle()
			if (
				step > 5 and digs(way)
				or step > 3 and (hangs(way) or way == Pose.IDLE or way == Pose.HURT)
			):
				break
			var number: int = next.key()
			_lock.lock()
			var known: bool = _ahead.has(number)
			_lock.unlock()
			if known:
				continue
			var made: Frame = _painted(next)
			_lock.lock()
			_ahead[number] = made
			_lock.unlock()


## How many pictures of him were painted so far, for the bench and the tests.
static func count() -> int:
	return _frames.size()


static func _painted(now: MinerFrames) -> Frame:
	var frame: Frame = Frame.new()
	frame.image = now.paint()
	frame.hook = now.hook
	frame.bag = now.bag
	return frame


static func _look_up(now: MinerFrames) -> Frame:
	var number: int = now.key()
	if _frames.has(number):
		return _frames[number]
	MinerRig.prepare()
	_lock.lock()
	var frame: Frame = _ahead.get(number)
	_lock.unlock()
	if frame == null:
		frame = _painted(now)
	frame.texture = ImageTexture.create_from_image(frame.image)
	frame.image = null
	_frames[number] = frame
	return frame


func _bag() -> ImageTexture:
	var fill: int = 0 if load_share <= 0.0 else clampi(ceili(load_share * 4.0), 1, 4)
	var number: int = ore.to_rgba32() * 16 + fill * 2 + int(rim > 0.0)
	if not _bags.has(number):
		MinerRig.prepare()
		var rig: MinerRig = MinerRig.new()
		rig.bag(Vector2i.ZERO, fill, ore)
		_bags[number] = ImageTexture.create_from_image(rig.finish(rim > 0.0))
	return _bags[number]


## The frame that is due.
func _now() -> MinerFrames:
	var now: MinerFrames = MinerFrames.new()
	now.pose = pose
	now.crouch = maxi(roundi(squash * CROUCH), 0)
	now.face = face
	now.look = Vector2i((look * Vector2(flip, 1.0)).round())
	now.heavy = load_share >= HEAVY
	now.hooked = hooked
	now.lamp = lamp_on
	now.rim = rim > 0.0
	now.loose = loose
	match pose:
		Pose.IDLE:
			_fidget(now)
			if now.crouch > 1:
				now.pose = Pose.LAND
		Pose.WALK:
			now.step = posmod(floori(stride * TURNS), 8)
			now.crouch = now.crouch / 2
		Pose.DIG_SIDE, Pose.DIG_DOWN, Pose.DIG_UP:
			var share: float = bite if bite >= 0.0 else fmod(clock / BITE_SECONDS, 1.0)
			now.step = clampi(int(share * 6.0), 0, 5)
		Pose.CLIMB:
			now.step = posmod(floori(stride * 6.0), 6)
		Pose.LOWER:
			now.step = posmod(floori(stride * 4.0), 4)
		Pose.HANG:
			now.step = posmod(floori(clock * 2.2), 4)
		Pose.REEL:
			now.step = posmod(floori(clock * 11.0), 4)
		Pose.HURT:
			now.step = 3 if is_inf(age) else clampi(int(age * 9.0), 0, 3)
		Pose.BLACKOUT:
			now.step = 0
			while now.step < FAINT_STEPS.size() and age > FAINT_STEPS[now.step]:
				now.step += 1
		Pose.GUARD, Pose.GASP:
			now.step = posmod(floori(clock * (7.0 if pose == Pose.GASP else 9.0)), 4)
		Pose.JOY:
			now.step = posmod(floori((clock if is_inf(age) else age) * 13.0), 8)
	if not [Pose.LAND, Pose.IDLE, Pose.WALK].has(now.pose):
		now.crouch = 0
	if hangs(pose):
		now.sway = roundi(swing * flip * 11.0)
		now.reach = posmod(roundi((pull * Vector2(flip, 1.0)).angle() / (PI / 4.0)), 8)
	if now.face == MinerRig.Face.CALM and not digs(pose) and fmod(clock, 3.1) > 2.95:
		now.face = MinerRig.Face.SHUT
	now.heavy = now.heavy and [Pose.IDLE, Pose.WALK].has(now.pose)
	now.settle()
	return now


## He breathes, and every few seconds he has something else to do.
func _fidget(now: MinerFrames) -> void:
	# A full bag makes him breathe twice as fast.
	var breath: float = 0.8 if now.heavy else 1.5
	now.step = 1 if fmod(clock, breath) > breath * 0.53 else 0
	if now.face != MinerRig.Face.CALM or now.crouch > 1:
		if look.x * flip < -0.3 and absf(look.x) > 0.5:
			now.away = true
		return
	var time: float = fmod(clock, 12.0)
	if time > 3.4 and time < 4.7:
		now.away = true
	elif time > 7.0 and time < 8.1:
		now.step = 3
	elif time > 10.0 and time < 11.2:
		now.look = Vector2i(0, -1)


## What goes on around his head: stars after a blow, sweat with a full bag or without air.
func _accents(on: CanvasItem, now: MinerFrames) -> void:
	if pose == Pose.HURT:
		for star: int in 3:
			var angle: float = clock * 7.0 + float(star) * TAU / 3.0
			var spot: Vector2 = Vector2(cos(angle) * 10.0, sin(angle) * 3.0) + Vector2(-2.0, -16.0)
			_bead(on, spot, Vector2(2.0, 2.0), STAR)
		return
	if not now.heavy and now.face != MinerRig.Face.FEAR:
		return
	var speed: float = 2.4 if now.face == MinerRig.Face.FEAR else 1.4
	for drop: int in 2:
		var fall: float = fposmod(clock * speed + float(drop) * 0.5, 1.0)
		var side: float = 10.0 if drop == 0 else -10.0
		if fall < 0.7:
			var spot: Vector2 = Vector2(side + signf(side) * fall * 4.0, -11.0 + fall * fall * 14.0)
			_bead(on, spot, Vector2(1.0, 2.0), MinerRig.SWEAT)


func _bead(on: CanvasItem, at: Vector2, size: Vector2, tone: Color) -> void:
	var box: Rect2 = Rect2(at.round(), size)
	on.draw_rect(box.grow(1.0), MinerRig.OUTLINE)
	on.draw_rect(box, tone)
