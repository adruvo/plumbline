class_name SurfaceView
extends Node2D
## The world above ground, behind the tiles: the sky over the mountains at every hour, the town,
## the headframe with its turning wheel and the winch house. The yard of the player (YardView)
## and its people (YardFolk) stand on it. The hour goes on with every trip, while the miner is
## below. Everything is placed in art pixels from the mouth of the shaft.

const ART: float = MinerPainter.ART
const MOUTH: Vector2 = Vector2((float(MineWorld.SHAFT_X) + 0.5) * 16.0, 0.0)
const HALF_WIDTH: float = 760.0
## Where the cable leaves the wheel, above the middle of the shaft.
const HUB: Vector2 = Vector2(15.0, -96.0)
const HUT: Vector2 = Vector2(64.0, -104.0)
const CHIMNEY: Vector2 = Vector2(150.0, -98.0)
## How far each chain of mountains stays behind the camera.
const DEPTHS: PackedFloat32Array = [0.55, 0.4, 0.22]
const SMOKE: int = 7
const STARS: int = 46
const BIRDS: int = 5
## How far the town stays behind the camera.
const TOWN_DEPTH: float = 0.12
## The town stands on rising ground behind the fence, its foot this far above the yard.
const TOWN_FOOT: float = -14.0
## Hours per second while the miner is below and the sky goes on.
const HOUR_SPEED: float = 0.22

var sim: MineSim
var clock: float = 0.0
## What the camera looks at, in world units.
var look: Vector2 = Vector2(MOUTH.x, -40.0)
## 0 evening .. 1 the morning after the heart came up.
var dawn: float = 0.0
## The beat of the heart while it hangs over the shaft, the lamps answer to it.
var beat: float = 0.0
## The hour that is shown. It grows without end, SkyHour wraps it.
var hour: float = 0.0
## Hours per second that pass by themselves, in the menu.
var drift: float = 0.0
var light: SkyHour = SkyHour.at(0.0)
var yard: YardView = YardView.new()
var folk: YardFolk = YardFolk.new()
var weather: YardWeather = YardWeather.new()

var _sound: YardSound = YardSound.new()
var _goal: float = 0.0
## True while somebody else says what hour it is.
var _held: bool = false
var _art: SurfaceArt
var _stars: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for star: int in STARS:
		_stars.append(Vector2(rng.randi_range(-330, 330), rng.randi_range(-270, -84)))


func _ready() -> void:
	_art = SurfaceArt.shared()
	add_child(yard)
	add_child(folk)
	add_child(_sound)


## Shows the yard of a player before a trip. grows: what is new pushes up before their eyes.
func show_plan(plan: YardPlan, trips: int, grows: bool) -> void:
	yard.show_plan(plan, grows)
	folk.plan = plan
	if not grows:
		_held = false
		_goal = plan.hour(trips)
		hour = _goal
		weather.turn_to(plan.weather(trips), true)


## The miner is on this trip now: the day goes on.
func pass_time(trips: int) -> void:
	if not _held:
		_goal = maxf(yard.plan.hour(trips), _goal)
		weather.turn_to(yard.plan.weather(trips), look.y > 260.0)


## Stops the clock of the day at an hour.
func set_hour(at: float) -> void:
	_held = true
	hour = at


func set_weather(kind: YardPlan.Weather) -> void:
	_held = true
	weather.turn_to(kind, true)


## Every frame, before anything is drawn. miner: where he is, in world units.
func advance(delta: float, miner: Vector2) -> void:
	if not _held:
		_goal += drift * delta
		hour = _goal if drift > 0.0 else move_toward(hour, _goal, HOUR_SPEED * delta)
	light = SkyHour.at(hour, dawn)
	weather.advance(delta)
	if weather.overcast() > 0.0:
		light.overcast(weather.overcast() * (1.0 - dawn))
	weather.clock = clock
	weather.light = light
	weather.look = (look.x - MOUTH.x) / ART
	yard.clock = clock
	yard.light = light
	yard.beat = beat
	yard.snow = weather.snow()
	folk.clock = clock
	folk.light = light
	folk.weather = weather.kind
	folk.miner = (miner - MOUTH) / ART
	folk.advance()
	_sound.listen(delta, light, _wetness(), look.y)
	var is_seen: bool = look.y <= 260.0
	for part: Node2D in [yard, folk, weather]:
		part.visible = is_seen
		if is_seen:
			part.queue_redraw()
	queue_redraw()


## How much it rains, 0 to 1.
func _wetness() -> float:
	return weather.share if weather.kind == YardPlan.Weather.RAIN else 0.0


func _draw() -> void:
	# Nothing of it can be seen from down there.
	if look.y > 260.0 or _art == null:
		return
	draw_set_transform(MOUTH, 0.0, Vector2(ART, ART))
	_draw_sky()
	_draw_ranges()
	_draw_town()
	_draw_yard()
	_draw_house()
	_draw_headframe()


func _draw_sky() -> void:
	var size: Vector2 = Vector2(HALF_WIDTH * 2.0, float(SurfaceArt.SKY_SIZE.y))
	var area: Rect2 = Rect2(Vector2(-HALF_WIDTH, -size.y), size)
	draw_texture_rect(_art.skies[light.sky_from], area, true, light.air)
	if light.sky_share > 0.0:
		draw_texture_rect(_art.skies[light.sky_to], area, true, Color(light.air, light.sky_share))
	for index: int in _stars.size():
		var at: Vector2 = _stars[index]
		var blink: float = 0.55 + 0.45 * sin(clock * (0.5 + float(index % 5) * 0.3) + float(index))
		var fade: float = clampf((-80.0 - at.y) / 60.0, 0.15, 1.0) * light.stars
		var side: float = 2.0 if index % 11 == 0 else 1.0
		draw_rect(Rect2(at, Vector2(side, side)), Color(1.0, 0.94, 0.84, blink * fade))
	var clear: float = 1.0 - weather.overcast()
	if light.moon > 0.0:
		var moon: Vector2 = Vector2(118.0, -light.moon) + _behind(0.66)
		var pale: Color = Color(1.0, 1.0, 1.0, clampf(light.stars * 1.4, 0.0, 1.0))
		draw_texture(_art.moon, (moon - _art.moon.get_size() * 0.5).round(), pale)
	# It went down on the left and comes up on the left again: nobody in the yard minds.
	var sun: Vector2 = Vector2(light.sun.x, -light.sun.y) + _behind(0.62)
	draw_texture(_art.sun, (sun - _art.sun.get_size() * 0.5).round(), Color(1.0, 1.0, 1.0, clear))
	for index: int in 5:
		var cloud: Texture2D = _art.clouds[index % _art.clouds.size()]
		var span: float = 620.0
		var drift: float = clock * (1.1 + float(index) * 0.35)
		var x: float = fposmod(float(index) * 137.0 + drift, span) - span * 0.5 - 60.0
		var at: Vector2 = Vector2(x, -84.0 - float((index * 53) % 70)) + _behind(0.7)
		draw_texture(cloud, at.round(), light.cloud)
	_draw_birds()


## A few birds going home over the hills, wings up and down.
func _draw_birds() -> void:
	if light.stars > 0.9:
		return
	var tone: Color = Color(Color(0.16, 0.1, 0.16) * light.yard, 0.85)
	for bird: int in BIRDS:
		var span: float = 900.0
		var x: float = fposmod(clock * (9.0 + float(bird) * 1.7) + float(bird) * 41.0, span)
		var at: Vector2 = Vector2(
			x - span * 0.5, -150.0 + float(bird % 3) * 9.0 - float(bird) * 4.0
		)
		at += _behind(0.5) + Vector2(0.0, roundf(sin(clock * 0.7 + float(bird)) * 2.0))
		at = at.round()
		var up: bool = fposmod(clock * 3.0 + float(bird) * 0.4, 1.0) < 0.5
		var wing: float = -1.0 if up else 0.0
		draw_rect(Rect2(at, Vector2.ONE), tone)
		draw_rect(Rect2(at + Vector2(-1.0, wing), Vector2.ONE), tone)
		draw_rect(Rect2(at + Vector2(1.0, wing), Vector2.ONE), tone)
		draw_rect(Rect2(at + Vector2(-2.0, wing * 2.0), Vector2.ONE), tone)
		draw_rect(Rect2(at + Vector2(2.0, wing * 2.0), Vector2.ONE), tone)


## Far things stay behind when the camera moves.
func _behind(depth: float) -> Vector2:
	return ((look - Vector2(MOUTH.x, -8.0)) / ART * depth).round()


func _draw_ranges() -> void:
	for index: int in _art.ranges.size():
		var chain: Texture2D = _art.ranges[index]
		var size: Vector2 = chain.get_size()
		var shift: Vector2 = _behind(DEPTHS[index])
		shift.y = maxf(shift.y, 0.0)
		var tint: Color = light.hills.lerp(light.yard, 0.2 * float(index))
		var left: float = fposmod(shift.x, size.x) - size.x * 2.0
		for tile: int in 4:
			draw_texture(chain, Vector2(left + float(tile) * size.x, shift.y - size.y), tint)


## The town lies between the hills and the yard and moves a little slower than the yard.
func _draw_town() -> void:
	var town: TownArt = YardArt.shared().towns[yard.plan.town]
	var size: Vector2 = town.houses.get_size()
	var shift: Vector2 = _behind(TOWN_DEPTH)
	shift.y = maxf(shift.y, 0.0)
	var left: float = fposmod(shift.x - 300.0, size.x) - size.x * 2.0
	var burning: Color = Color(1.0, 1.0, 1.0, clampf(light.lamps * 1.1 - 0.12, 0.0, 1.0))
	for tile: int in 4:
		var at: Vector2 = Vector2(left + float(tile) * size.x, shift.y + TOWN_FOOT - size.y)
		draw_texture(town.houses, at, light.town)
		draw_texture(town.lights, at, burning)
	# Some of its windows still burn: the light breathes a little.
	_glow(Vector2(-150.0, -30.0) + shift, 40.0, 0.12, 2.3)
	_glow(Vector2(120.0, -28.0) + shift, 40.0, 0.12, 5.1)


func _draw_yard() -> void:
	_stand(_art.pines[0], -232.0)
	_stand(_art.pines[1], -196.0)
	_stand(_art.pines[1], 206.0)
	_stand(_art.pines[0], 226.0)
	_stand(_art.fence, -182.0)
	_stand(_art.fence, -302.0)
	_stand(_art.fence, 178.0)
	_stand(_art.lamp_post, -56.0)


func _stand(picture: Texture2D, x: float) -> void:
	draw_texture(picture, Vector2(x, 1.0 - picture.get_size().y), light.yard)


func _glow(at: Vector2, radius: float, strength: float, phase: float) -> void:
	var flicker: float = 0.86 + 0.14 * sin(clock * 5.0 + phase + sin(clock * 13.0 + phase))
	var power: float = strength * flicker * light.lamps + 0.3 * beat
	LampGlow.draw(self, at, radius, Color(1.0, 0.72, 0.34, power))


func _draw_house() -> void:
	for puff: int in SMOKE:
		var age: float = fposmod(clock * 0.16 + float(puff) / float(SMOKE), 1.0)
		var at: Vector2 = CHIMNEY + Vector2(age * 30.0 + sin(age * 7.0) * 3.0, -age * 44.0)
		var size: float = 3.0 + floorf(age * 8.0)
		var tone: Color = Color(Color(0.72, 0.62, 0.72) * light.yard, 0.42 * (1.0 - age))
		at = at.round()
		# A round puff out of three bars.
		draw_rect(Rect2(at - Vector2(size, size - 2.0), Vector2(size, size - 2.0) * 2.0), tone)
		draw_rect(Rect2(at - Vector2(size - 2.0, size), Vector2(size - 2.0, 1.0) * 2.0), tone)
		draw_rect(Rect2(at + Vector2(2.0 - size, size - 2.0), Vector2(size - 2.0, 1.0) * 2.0), tone)
	draw_texture(_art.hut, HUT, light.yard)
	# The window burns at night when the house is dark.
	var panes: float = clampf(light.lamps - 0.9, 0.0, 0.4)
	draw_rect(Rect2(HUT + Vector2(27.0, 67.0), Vector2(22.0, 17.0)), Color(1.0, 0.76, 0.36, panes))
	_glow(HUT + Vector2(38.0, 76.0), 60.0, 0.36, 0.0)
	_glow(HUT + Vector2(76.0, 61.0), 34.0, 0.34, 4.0)


## The wheel turns with the cable that runs over it, from the drum in the house down the
## shaft.
func _draw_headframe() -> void:
	var out: float = sim.cable_used() if sim != null else 0.0
	var color: Color = MineActors.cable_color(sim.cable) if sim != null else Color.WHITE
	var rim: float = 14.0
	var from: Vector2 = HUB + Vector2(rim * 0.75, -rim * 0.65)
	var to: Vector2 = HUT + Vector2(24.0, 62.0)
	_line(from, to, Color(color.darkened(0.35) * light.yard, 1.0))
	draw_texture(
		_art.frame, Vector2(-float(SurfaceArt.FRAME_X), 1.0 - _art.frame.get_size().y), light.yard
	)
	var side: float = float(SurfaceArt.WHEEL)
	var step: int = posmod(floori(out * 5.0), SurfaceArt.WHEEL_FRAMES)
	draw_texture(_art.wheels[step], HUB - Vector2(side, side) * 0.5 + Vector2(0.5, 0.5), light.yard)


## A line one art pixel thick, in steps like everything else here.
func _line(from: Vector2, to: Vector2, color: Color) -> void:
	var long: int = int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	for step: int in long + 1:
		var share: float = float(step) / float(maxi(long, 1))
		var at: Vector2 = from.lerp(to, share).round()
		at.y += roundf(sin(share * PI) * 3.0)
		draw_rect(Rect2(at + Vector2(0.0, 1.0), Vector2(2.0, 1.0)), PixelCanvas.OUTLINE)
		draw_rect(Rect2(at, Vector2.ONE), color)
