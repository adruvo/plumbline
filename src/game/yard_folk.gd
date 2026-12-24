class_name YardFolk
extends Node2D
## The life of the yard: the old keeper on his bench, a dog that waits at the shaft, and with
## what the player earns a smith, a porter, a scholar and children, hens, a cat and a crow.
## They wave when ore is sold. Everybody follows the clock, only the dog follows the miner.

const ART: float = MinerPainter.ART
const NIGHT_LAMPS: float = 1.15
const DOG_SPEED: float = 52.0
## The dog keeps this far from the middle of the shaft: the hatch may open.
const EDGE: float = 21.0
const CHEER: float = 2.6
const FIREFLIES: int = 14
const BUTTERFLIES: int = 5

var plan: YardPlan = YardPlan.new()
var clock: float = 0.0
var light: SkyHour = SkyHour.at(0.0)
var weather: YardPlan.Weather = YardPlan.Weather.CLEAR
## The miner in art pixels from the mouth of the shaft.
var miner: Vector2 = Vector2(0.0, -14.0)

var _dog_x: float = -26.0
var _dog_side: float = 1.0
var _dog_runs: bool = false
var _cheer: float = 0.0
var _crow_away: float = 0.0
var _last_clock: float = 0.0


func _ready() -> void:
	# Painted together with the things.
	YardArt.shared()


## Ore was sold or the heart is up: everybody waves.
func cheer() -> void:
	_cheer = CHEER


func is_cheering() -> bool:
	return _cheer > 0.0


func dog_x() -> float:
	return _dog_x


func is_night() -> bool:
	return light.lamps > NIGHT_LAMPS


func advance() -> void:
	var delta: float = clampf(clock - _last_clock, 0.0, 0.1)
	_last_clock = clock
	_cheer = maxf(_cheer - delta, 0.0)
	_lead_dog(delta)
	var scared: bool = miner.y < 2.0 and absf(miner.x + 50.0) < 26.0
	_crow_away = move_toward(_crow_away, 1.0 if scared else 0.0, delta * (1.4 if scared else 0.3))


## He walks beside the miner and waits at the shaft while the miner is down there.
func _lead_dog(delta: float) -> void:
	var side: float = -1.0 if _dog_x < 0.0 else 1.0
	var goal: float = side * (EDGE + 5.0)
	var is_up: bool = miner.y < 2.0
	if is_up and absf(miner.x) > EDGE:
		goal = miner.x - signf(miner.x - _dog_x) * 17.0
		# Never over the hatch: he sits down at its edge.
		var crosses: bool = signf(goal) != side and absf(miner.x) < EDGE + 20.0
		if crosses or absf(goal) < EDGE:
			goal = side * EDGE
	_dog_runs = absf(goal - _dog_x) > 1.5 and not Juice.reduced_motion
	if Juice.reduced_motion:
		_dog_x = side * (EDGE + 5.0)
		_dog_side = -side
		return
	if _dog_runs:
		_dog_side = signf(goal - _dog_x)
		_dog_x = move_toward(_dog_x, goal, DOG_SPEED * delta)
	else:
		_dog_side = signf(miner.x - _dog_x) if is_up else -side


## Where somebody is who walks between two places and rests at both: x, the way they look, and
## 1 while they walk.
static func stroll(at: float, from: float, to: float, walk: float, rest: float) -> Vector3:
	var span: float = walk + rest
	var time: float = fposmod(at, span * 2.0)
	var back: bool = time >= span
	time = fposmod(time, span)
	var share: float = clampf(time / walk, 0.0, 1.0)
	var way: float = signf(to - from) * (-1.0 if back else 1.0)
	var x: float = lerpf(to, from, share) if back else lerpf(from, to, share)
	return Vector3(roundf(x), way, 1.0 if time < walk else 0.0)


func _draw() -> void:
	_draw_people()
	_draw_animals()
	draw_set_transform(SurfaceView.MOUTH, 0.0, Vector2(ART, ART))
	_draw_small_wings()
	draw_set_transform(Vector2.ZERO)


func _draw_people() -> void:
	var dark: bool = is_night()
	var wet: bool = weather == YardPlan.Weather.RAIN
	var keeper: FolkArt.Pose = FolkArt.Pose.NAP if dark else FolkArt.Pose.SIT
	if is_cheering():
		keeper = FolkArt.Pose.WAVE
	_person(FolkArt.Who.KEEPER, keeper, 98.0, -1.0, 0.8)
	if dark and not is_cheering():
		_snores(Vector2(84.0, -38.0))
	if plan.has_smith() and not dark:
		_smith()
	_guests(dark, wet)
	if plan.has_porter() and dark and _has_fire():
		_seat(FolkArt.Who.PORTER, HomePainter.HEARTH_X + 45.0, -1.0)
	elif plan.has_porter():
		# The clockmaker has the place before the smithy, then he looks after the drums.
		var crowded: bool = plan.has_guest(TaleTable.Tale.CLOCK) and not dark
		var way: Vector3 = stroll(clock, -140.0, -52.0, 6.4, 3.6)
		if crowded:
			way = stroll(clock, 72.0, 34.0, 3.2, 5.0)
		_walker(FolkArt.Who.PORTER, way, FolkArt.Pose.STAND)
	if plan.has_scholar() and not dark:
		var way: Vector3 = stroll(clock + 5.0, -232.0, -186.0, 5.6, 9.0)
		_walker(FolkArt.Who.SCHOLAR, way, FolkArt.Pose.READ)
	if plan.has_children() and not dark and not wet:
		# They chase each other in front of the winch house.
		var girl: Vector3 = stroll(clock * 1.25 + 0.5, 118.0, 208.0, 3.6, 1.2)
		var boy: Vector3 = stroll(clock * 1.25, 118.0, 208.0, 3.6, 1.2)
		_walker(FolkArt.Who.GIRL, girl, FolkArt.Pose.STAND, 9.0)
		_walker(FolkArt.Who.BOY, boy, FolkArt.Pose.STAND, 9.0)


## Something burns in the yard to sit at.
func _has_fire() -> bool:
	return plan.has_home(HomeTable.FIRE) and weather != YardPlan.Weather.RAIN


func _seat(who: FolkArt.Who, x: float, side: float) -> void:
	_person(who, FolkArt.Pose.WAVE if is_cheering() else FolkArt.Pose.SIT, x, side, 0.8)


## Those who came up from below. Each of them goes where there is something of his trade.
func _guests(dark: bool, wet: bool) -> void:
	if plan.has_guest(TaleTable.Tale.HERMIT) and not (wet and dark):
		var seat: float = HomePainter.HEARTH_X - 20.0
		_seat(FolkArt.Who.HERMIT, seat if plan.has_home(HomeTable.FIRE) else 316.0, 1.0)
	if dark:
		return
	if plan.has_guest(TaleTable.Tale.STOKER):
		var x: float = 212.0 if plan.level(UpgradeTable.WINCH) >= 2 else 262.0
		_worker(FolkArt.Who.STOKER, x, -1.0)
	if plan.has_guest(TaleTable.Tale.CLOCK):
		var x: float = -66.0 if plan.has_home(HomeTable.CLOCK) else -258.0
		_stander(FolkArt.Who.CLOCKMAKER, x, -1.0)
	if plan.has_guest(TaleTable.Tale.GARDENER):
		if plan.has_home(HomeTable.GARDEN) and not wet:
			var way: Vector3 = stroll(clock + 2.0, -368.0, -272.0, 9.0, 5.0)
			_walker(FolkArt.Who.GARDENER, way, FolkArt.Pose.STAND)
		else:
			_stander(FolkArt.Who.GARDENER, -280.0, 1.0)


func _stander(who: FolkArt.Who, x: float, side: float) -> void:
	_person(who, FolkArt.Pose.WAVE if is_cheering() else FolkArt.Pose.STAND, x, side, 1.1)


## Works for a while, then looks at it.
func _worker(who: FolkArt.Who, x: float, side: float) -> void:
	if is_cheering() or fposmod(clock, 7.0) > 4.5:
		_stander(who, x, side)
	else:
		_person(who, FolkArt.Pose.WORK, x, side, 2.4)


func _walker(who: FolkArt.Who, way: Vector3, rest: FolkArt.Pose, pace: float = 6.0) -> void:
	if is_cheering() and way.z < 0.5:
		_person(who, FolkArt.Pose.WAVE, way.x, signf(miner.x - way.x), 7.0)
	elif way.z > 0.5:
		_person(who, FolkArt.Pose.WALK, way.x, way.y, pace)
	else:
		_person(who, rest, way.x, way.y, 1.1)


## Two blows and a look at the work, with sparks when the hammer lands.
func _smith() -> void:
	var time: float = fposmod(clock, 4.6)
	var x: float = YardView.SMITHY_X + 3.0
	if is_cheering():
		_person(FolkArt.Who.SMITH, FolkArt.Pose.WAVE, x, 1.0, 7.0)
		return
	if time > 3.2 or Juice.reduced_motion:
		_person(FolkArt.Who.SMITH, FolkArt.Pose.STAND, x, 1.0, 1.2)
		return
	var blow: float = fposmod(time, 0.8)
	var step: int = 0 if blow < 0.42 else (1 if blow < 0.5 else 2)
	_figure(FolkArt.person(FolkArt.Who.SMITH, FolkArt.Pose.WORK, step), x, 1.0)
	if step < 2:
		return
	draw_set_transform(SurfaceView.MOUTH, 0.0, Vector2(ART, ART))
	var age: float = (blow - 0.5) / 0.3
	for spark: int in 6:
		var way: Vector2 = Vector2.from_angle(-0.4 - float(spark) * 0.45) * (4.0 + 12.0 * age)
		var at: Vector2 = Vector2(x + 20.0, -13.0) + way + Vector2(0.0, 7.0 * age * age)
		draw_rect(Rect2(at.round(), Vector2.ONE), Color(1.0, 0.86, 0.5, 1.0 - age))


## People and animals of a full yard stand a little behind the light of the winch.
func _tone() -> Color:
	var shade: float = lerpf(1.0, 0.94, plan.fullness() if plan != null else 0.0)
	return Color(light.yard * shade, 1.0)


func _person(who: FolkArt.Who, pose: FolkArt.Pose, x: float, side: float, pace: float) -> void:
	var step: int = 0 if Juice.reduced_motion else int(clock * pace + float(who) * 0.7)
	_figure(FolkArt.person(who, pose, step), x, side)


func _figure(picture: Texture2D, x: float, side: float) -> void:
	var way: float = -1.0 if side < 0.0 else 1.0
	draw_set_transform(
		SurfaceView.MOUTH + Vector2(roundf(x), 0.0) * ART, 0.0, Vector2(ART * way, ART)
	)
	draw_texture(picture, Vector2(-float(FolkArt.MIDDLE), 1.0 - float(FolkArt.FEET) - 1.0), _tone())


## An animal with its feet on a height over the ground, x is its middle.
func _pet(which: FolkArt.Pet, step: int, at: Vector2, side: float) -> void:
	var picture: Texture2D = FolkArt.pet(which, 0 if Juice.reduced_motion else step)
	var size: Vector2 = picture.get_size()
	draw_set_transform(
		SurfaceView.MOUTH + at.round() * ART, 0.0, Vector2(ART * (-1.0 if side < 0.0 else 1.0), ART)
	)
	draw_texture(picture, Vector2(-roundf(size.x * 0.5), 1.0 - size.y), _tone())


func _draw_animals() -> void:
	var dark: bool = is_night()
	if _dog_runs:
		_pet(FolkArt.Pet.DOG_WALK, int(clock * 9.0), Vector2(_dog_x, 0.0), _dog_side)
	elif dark and miner.y > 2.0:
		_pet(FolkArt.Pet.DOG_NAP, int(clock * 0.9), Vector2(_dog_x, 0.0), _dog_side)
	else:
		var hop: float = absf(sin(clock * 9.0)) * -4.0 if is_cheering() else 0.0
		if Juice.reduced_motion:
			hop = 0.0
		_pet(FolkArt.Pet.DOG_SIT, int(clock * 4.0), Vector2(_dog_x, hop), _dog_side)
	var cat: FolkArt.Pet = FolkArt.Pet.CAT if dark else FolkArt.Pet.CAT_NAP
	if plan.town >= 1 and weather != YardPlan.Weather.RAIN:
		_pet(cat, int(clock * 0.8), Vector2(131.0, -82.0), -1.0)
	if not dark and weather != YardPlan.Weather.RAIN:
		for hen: int in plan.hens():
			_hen(hen)
	_draw_crow()


func _hen(number: int) -> void:
	var from: float = -166.0 + float(number) * 11.0
	var way: Vector3 = stroll(
		clock + float(number) * 3.7, from, from + 22.0 + float(number) * 5.0, 4.0, 3.0
	)
	var pecks: bool = way.z < 0.5 or fposmod(clock + float(number) * 1.3, 2.6) < 0.9
	var which: FolkArt.Pet = FolkArt.Pet.HEN_PECK if pecks else FolkArt.Pet.HEN
	_pet(which, int(clock * 5.0 + float(number)), Vector2(way.x, 0.0), way.y)


## It sits on the arm of the lamp and flies off when the miner comes by.
func _draw_crow() -> void:
	if is_night() or plan.descents < 1:
		return
	if _crow_away <= 0.0:
		_pet(FolkArt.Pet.CROW, int(clock * 0.9), Vector2(-46.0, -50.0), 1.0)
	elif _crow_away < 1.0:
		var at: Vector2 = Vector2(-46.0 - _crow_away * 150.0, -50.0 - _crow_away * 130.0)
		_pet(FolkArt.Pet.CROW_FLY, int(clock * 10.0), at, -1.0)


func _snores(at: Vector2) -> void:
	draw_set_transform(SurfaceView.MOUTH, 0.0, Vector2(ART, ART))
	for number: int in 2:
		var age: float = fposmod(clock * 0.32 + float(number) * 0.5, 1.0)
		var spot: Vector2 = (at + Vector2(-age * 7.0, -age * 15.0)).round()
		var tone: Color = Color(0.86, 0.9, 1.0, sin(age * PI) * 0.8)
		var side: float = 3.0 if age < 0.5 else 4.0
		draw_rect(Rect2(spot, Vector2(side, 1.0)), tone)
		draw_rect(Rect2(spot + Vector2(0.0, side - 1.0), Vector2(side, 1.0)), tone)
		for step: int in int(side) - 2:
			draw_rect(
				Rect2(spot + Vector2(side - 2.0 - float(step), 1.0 + float(step)), Vector2.ONE),
				tone
			)


## Fireflies over the grass at night, butterflies in the sun, moths around the lamp.
func _draw_small_wings() -> void:
	if Juice.reduced_motion or Juice.simple_effects or weather == YardPlan.Weather.RAIN:
		return
	if weather == YardPlan.Weather.SNOW:
		return
	if light.lamps > 0.9:
		var many: int = FIREFLIES if is_night() else FIREFLIES / 2
		for number: int in many:
			var seed_at: float = float(number) * 1.618
			var at: Vector2 = Vector2(
				fposmod(seed_at * 173.0, 480.0) - 240.0 + sin(clock * 0.5 + seed_at) * 14.0,
				-7.0 - fposmod(seed_at * 31.0, 26.0) + sin(clock * 0.8 + seed_at * 3.0) * 5.0
			)
			var glow: float = maxf(sin(clock * 1.3 + seed_at * 5.0), 0.0)
			var tone: Color = Color(0.82, 1.0, 0.45, glow)
			draw_rect(Rect2(at.round(), Vector2.ONE), tone)
			LampGlow.draw(self, at.round() + Vector2(0.5, 0.5), 6.0, Color(tone, glow * 0.35))
		for moth: int in 3:
			var turn: float = clock * (2.3 + float(moth) * 0.7) + float(moth) * 2.0
			var spot: Vector2 = Vector2(cos(turn) * 8.0, sin(turn * 1.7) * 5.0)
			draw_rect(Rect2((YardView.LAMP + spot).round(), Vector2.ONE), Color("ffe9c0"))
	elif light.lamps < 0.7:
		for number: int in BUTTERFLIES:
			var phase: float = float(number) * 2.4
			var at: Vector2 = Vector2(
				-190.0 + float(number) * 92.0 + sin(clock * 0.35 + phase) * 30.0,
				-13.0 + sin(clock * 1.1 + phase) * 7.0
			)
			var tone: Color = SurfaceFront.HEADS[number % SurfaceFront.HEADS.size()]
			var spread: float = 1.0 if fposmod(clock * 5.0 + phase, 1.0) < 0.5 else 2.0
			at = at.round()
			draw_rect(Rect2(at, Vector2(1.0, 2.0)), Color("2a1a24"))
			draw_rect(Rect2(at - Vector2(spread, 1.0), Vector2(spread, 2.0)), tone)
			draw_rect(Rect2(at + Vector2(1.0, -1.0), Vector2(spread, 2.0)), tone)
