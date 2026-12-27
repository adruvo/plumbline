class_name YardView
extends Node2D
## Everything in the yard that the player has earned, over the pictures of SurfaceView: the
## tools of every upgrade, the drums of the cables, the hall of the relics, the post of the
## depths and the heart in its cage. A thing that is new or larger than before pushes up out of
## the ground in a puff of dust. Placed in art pixels from the mouth of the shaft.

const ART: float = MinerPainter.ART
## The middle of the Great Winch, between the wall and the garden.
const WINCH_X: float = -404.0
const HALL_X: float = -243.0
const CART_X: float = -172.0
const POST_X: float = -118.0
const SMITHY_X: float = -98.0
const LAMP: Vector2 = Vector2(-41.0, -35.0)
const ENGINE_X: float = 166.0
const HUT: Vector2 = SurfaceView.HUT
## Seconds a new thing takes to push up, and between two of them.
const GROW: float = 0.5
const HEMP: Color = Color("c9a57a")
const GAP: float = 0.14
const DUST: int = 9
const SMOKE: int = 6
const BULBS: Array[Color] = [Color("ffd27a"), Color("ff9a5c"), Color("ffe9b0")]
## The color of a full yard against the winch in front of it.
const BACKED: Color = Color(0.54, 0.54, 0.70)
const HEART_COLOR: Color = Color(1.0, 0.36, 0.30)

## Where the lines of bulbs hang, one more line per level of the lamp.
static var _lines: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-42, -48), Vector2(-17, -58), Vector2(20, -58), Vector2(76, -50)]),
	PackedVector2Array([Vector2(-42, -48), Vector2(-110, -72)]),
	PackedVector2Array([Vector2(-110, -72), Vector2(-186, -50)])
]

var plan: YardPlan = YardPlan.new()
var clock: float = 0.0
var light: SkyHour = SkyHour.at(0.0)
var beat: float = 0.0
## Snow on everything flat, 0 to 1.
var snow: float = 0.0
## The colors of the things under the light of the hour.
var tint: Color = Color.WHITE

## Draws the things he has had built between the others, see SurfaceView.
var homes: HomePainter

var _art: YardArt
## When each new thing began to push up. Not in it: it has always stood here.
var _born: Dictionary[StringName, float] = {}


func _ready() -> void:
	_art = YardArt.shared()


## Shows what the player has now. What is new since the last time grows before their eyes.
func show_plan(next: YardPlan, grows: bool) -> void:
	_born.clear()
	if grows and not Juice.reduced_motion:
		var delay: float = 0.0
		for id: StringName in next.grown_since(plan):
			_born[id] = clock + delay
			delay += GAP
	plan = next


## True while something pushes up out of the ground.
func is_growing() -> bool:
	for began: float in _born.values():
		if clock < began + GROW:
			return true
	return false


func _draw() -> void:
	draw_set_transform(SurfaceView.MOUTH, 0.0, Vector2(ART, ART))
	# Things step back into the dusk behind the winch the more of them there are.
	tint = light.yard * Color.WHITE.lerp(BACKED, plan.fullness())
	tint.a = 1.0
	_draw_great_winch()
	_draw_left()
	_draw_house_things()
	_draw_right()
	_draw_bulbs()
	if homes != null:
		homes.paint_front(self)
	_draw_lights()


## Seven hooks on one wheel. It stands there from the first heart on, with six of them empty.
func _draw_great_winch() -> void:
	if plan.hooks.is_empty():
		return
	var low: float = (1.0 - how_far(YardPlan.GREAT_WINCH)) * (GreatWinchArt.HIGH * 2.0)
	GreatWinchArt.draw_stand(self, Vector2(WINCH_X, low), 1.0, tint)
	var middle: Vector2 = Vector2(WINCH_X, low - GreatWinchArt.HIGH)
	GreatWinchArt.draw(self, middle.round(), 1.0, plan.hooks, tint)


func _draw_left() -> void:
	if not plan.relics.is_empty():
		_stand(YardPlan.RELICS, _art.hall, HALL_X)
		if how_far(YardPlan.RELICS) >= 1.0:
			_draw_relics()
		_snow(HALL_X + 13.0, 67.0, 42.0)
	_stand(UpgradeTable.BAG, _art.carts[_loads()], CART_X)
	if plan.depth > 0:
		_draw_post()
	if plan.has_smith():
		_stand(UpgradeTable.DRILL, _art.smithy, SMITHY_X)
		_snow(SMITHY_X, 43.0, 56.0)
	else:
		_stand(UpgradeTable.DRILL, _art.crates, -92.0)
	for turn: int in plan.level(UpgradeTable.CABLE):
		# Better cable has steel in it.
		var tone: Color = Color("9fb4c8") if turn < plan.level(UpgradeTable.CABLE) - 3 else HEMP
		var at: Vector2 = Vector2(-50.0 + float(turn % 2), float(turn) * 4.0)
		_stand(UpgradeTable.CABLE, _art.coil, at.x, at.y, tone)
	if plan.level(UpgradeTable.LAMP) > 1:
		_stand(UpgradeTable.LAMP, _art.tripod, -181.0)


## 0 to the last: how high the ore lies in the cart. A richer bag fills it.
func _loads() -> int:
	return clampi(plan.level(UpgradeTable.BAG), 0, YardArt.LOADS - 1)


## Every relic has its own place, so the empty ones show what is still down there.
func _draw_relics() -> void:
	var corner: Vector2 = Vector2(HALL_X, 1.0 - float(YardArt.HALL.y)) + Vector2(YardArt.CASE_AT)
	for relic: int in plan.relics:
		var place: Vector2 = Vector2(float(relic % YardArt.SHELF.x), float(relic / YardArt.SHELF.x))
		var area: Rect2 = Rect2(corner + place * Vector2(YardArt.PLACE), Vector2(YardArt.TOY))
		var part: Rect2 = Rect2(Vector2(float(relic * YardArt.TOY.x), 0.0), area.size)
		draw_texture_rect_region(_art.toys, area, part, tint.lerp(Color.WHITE, 0.5))
	# A streak runs over the glass now and then.
	var run: float = fposmod(clock, 9.0) * 90.0
	if run < 60.0 and not Juice.reduced_motion:
		for row: int in 34:
			var x: float = roundf(run - float(row) * 0.5)
			if x >= 0.0 and x < 47.0:
				var spot: Vector2 = corner + Vector2(x, float(row))
				draw_rect(Rect2(spot, Vector2(3.0, 1.0)), Color(1.0, 1.0, 1.0, 0.28))


## One plate per layer with the metres of its floor, on the last one the record.
func _draw_post() -> void:
	_stand(YardPlan.DEPTH, _art.post, POST_X)
	var floors: PackedInt32Array = [
		MineWorld.LAYER2_ROW, MineWorld.LAYER3_ROW, MineWorld.LAYER4_ROW, MineWorld.LAYER5_ROW
	]
	var share: float = how_far(YardPlan.DEPTH)
	if share < 1.0:
		return
	for layer: int in plan.layer:
		var last: bool = layer == plan.layer - 1
		var at: Vector2 = Vector2(POST_X - 5.0, -64.0 + float(layer) * 9.0)
		draw_texture(_art.plates[layer], at, tint)
		_number(at + Vector2(5.0, 2.0), plan.depth if last else floors[layer])
	if plan.hearts > 0:
		draw_texture(_art.cage, Vector2(POST_X - 2.0, -93.0), tint)
		var pulse: float = fposmod(clock * 0.95, 1.0)
		var step: int = 0
		if pulse < 0.12 or (pulse > 0.24 and pulse < 0.34):
			step = 2
		elif pulse < 0.45:
			step = 1
		draw_texture(_art.hearts[step], Vector2(POST_X + 2.0, -86.0))


func _number(at: Vector2, number: int) -> void:
	var text: String = str(number)
	for place: int in text.length() + 1:
		var glyph: int = 10 if place == text.length() else int(text[place])
		var part: Rect2 = Rect2(float(glyph) * 4.0, 0.0, 5.0 if glyph == 10 else 3.0, 5.0)
		var area: Rect2 = Rect2(at + Vector2(float(place) * 4.0, 0.0), part.size)
		var ink: Color = Color("fff3d8") * tint
		draw_texture_rect_region(_art.digits, area, part, Color(ink, 1.0))


## What hangs on the winch house and stands along its wall.
func _draw_house_things() -> void:
	_snow(HUT.x + 18.0, 82.0, 80.0)
	if plan.has_children():
		_hang(YardPlan.TOWN_ID, _art.flowers, Vector2(HUT.x + 23.0, -26.0))
	_hang(&"", _art.bench, Vector2(88.0, -10.0))
	if plan.level(UpgradeTable.PITONS) > 0:
		_stand(UpgradeTable.PITONS, _art.spikes, 74.0)
	if plan.level(UpgradeTable.CABLE) > 2:
		_hang(UpgradeTable.CABLE, _art.jacket, Vector2(115.0, -42.0))
	if plan.level(UpgradeTable.TANK) > 1:
		_stand(UpgradeTable.TANK, _art.boots, 117.0)
	for dish: int in mini(plan.level(UpgradeTable.FORK), 2):
		var at: Vector2 = Vector2(HUT.x + 24.0 + float(dish) * 17.0, HUT.y + 4.0)
		_hang(UpgradeTable.FORK, _art.dish, at)
	if plan.level(UpgradeTable.TANK) >= 3:
		# On a hook at the leg of the headframe.
		draw_rect(Rect2(-31.0, -63.0, 12.0, 2.0), Color(SurfaceArt.IRON[0] * tint, 1.0))
		_hang(UpgradeTable.TANK, _art.bird_cage, Vector2(-35.0, -62.0))
		_draw_canary(Vector2(-29.0, -53.0))


func _draw_canary(at: Vector2) -> void:
	var hop: float = 0.0
	if not Juice.reduced_motion and fposmod(clock * 0.7, 3.0) < 0.4:
		hop = -1.0
	var body: Color = Color("ffd84a") * tint
	draw_rect(Rect2(at + Vector2(-1.0, hop - 1.0), Vector2(3.0, 2.0)), Color(body, 1.0))
	draw_rect(Rect2(at + Vector2(1.0, hop - 2.0), Vector2(2.0, 2.0)), Color(body, 1.0))
	draw_rect(Rect2(at + Vector2(3.0, hop - 1.0), Vector2.ONE), Color("e07a2a"))


func _draw_right() -> void:
	if plan.level(UpgradeTable.WINCH) >= 2:
		_draw_engine()
	for tank: int in plan.level(UpgradeTable.TANK):
		_stand(UpgradeTable.TANK, _art.tank, 148.0 + float(tank) * 6.0)
	for barrel: int in clampi(plan.level(UpgradeTable.WINCH) - 1, 0, 2):
		_stand(UpgradeTable.WINCH, _art.barrel, 206.0 + float(barrel) * 5.0, float(barrel) * 0.0)
	if plan.level(UpgradeTable.DYNAMITE) > 0:
		_stand(UpgradeTable.DYNAMITE, _art.powder, 222.0)
	if plan.level(UpgradeTable.RUNNER) > 0:
		_stand(UpgradeTable.RUNNER, _art.bag_rack, 246.0)
	if plan.level(UpgradeTable.FORK) > 0:
		_stand(UpgradeTable.FORK, _art.chimes, 276.0)
	# The drums of all cables in a pile, the hemp of the first day at the bottom.
	var places: PackedVector2Array = [
		Vector2(30, 0),
		Vector2(46, 0),
		Vector2(62, 0),
		Vector2(38, 14),
		Vector2(54, 14),
		Vector2(46, 28)
	]
	if plan.spools.size() > 1:
		for number: int in plan.spools.size():
			var at: Vector2 = places[number]
			var tone: Color = MineActors.cable_color(plan.spools[number]).darkened(0.18)
			_stand(YardPlan.SPOOLS, _art.spool, at.x, at.y, tone)
	if plan.level(UpgradeTable.LAMP) > 2:
		_hang(UpgradeTable.LAMP, _art.beacon, Vector2(-15.0, -95.0))


## The steam winch: its wheel turns faster the stronger it is.
func _draw_engine() -> void:
	_stand(UpgradeTable.WINCH, _art.engine, ENGINE_X)
	_snow(ENGINE_X + 4.0, 45.0, 32.0)
	if how_far(UpgradeTable.WINCH) < 1.0:
		return
	var speed: float = 3.0 + 2.0 * float(plan.level(UpgradeTable.WINCH))
	var step: int = 0 if Juice.reduced_motion else int(clock * speed) % YardArt.FLYWHEEL_FRAMES
	var side: float = float(YardArt.FLYWHEEL)
	var corner: Vector2 = Vector2(ENGINE_X + 19.0, -17.0) - Vector2(side, side) * 0.5
	draw_texture(_art.flywheels[step], corner.round(), tint)
	for puff: int in SMOKE:
		var age: float = fposmod(clock * 0.2 + float(puff) / float(SMOKE), 1.0)
		var at: Vector2 = Vector2(ENGINE_X + 30.0 + age * 26.0, -78.0 - age * 40.0).round()
		var size: float = 2.0 + floorf(age * 7.0)
		var tone: Color = Color(0.86, 0.84, 0.90, 0.4 * (1.0 - age)) * tint
		draw_rect(Rect2(at - Vector2(size, size - 1.0), Vector2(size, size - 1.0) * 2.0), tone)
		draw_rect(Rect2(at - Vector2(size - 1.0, size), Vector2(size - 1.0, size) * 2.0), tone)


func _draw_bulbs() -> void:
	var strength: float = clampf(light.lamps, 0.25, 1.2)
	for index: int in mini(plan.level(UpgradeTable.LAMP), _lines.size()):
		var line: PackedVector2Array = _lines[index]
		for part: int in line.size() - 1:
			_garland(line[part], line[part + 1], strength, index * 7 + part * 3)


## A wire that sags between two points with a bulb every few pixels.
func _garland(from: Vector2, to: Vector2, strength: float, phase: int) -> void:
	var long: int = int(absf(to.x - from.x))
	var sag: float = float(long) * 0.11
	var wire: Color = Color("241a22")
	var last: Vector2 = from
	for step: int in range(0, long + 1, 2):
		var share: float = float(step) / float(long)
		var at: Vector2 = from.lerp(to, share)
		at.y = roundf(at.y + sin(share * PI) * sag)
		at.x = roundf(at.x)
		draw_rect(Rect2(at, Vector2(2.0, 1.0 + absf(at.y - last.y) * 0.5)), wire)
		last = at
		if step % 8 != 4:
			continue
		var number: int = step / 8 + phase
		var blink: float = 1.0
		if not Juice.fewer_flashes and not Juice.reduced_motion:
			blink = 0.86 + 0.14 * sin(clock * 2.0 + float(number) * 1.7)
		var tone: Color = BULBS[number % BULBS.size()]
		draw_rect(Rect2(at + Vector2(0.0, 1.0), Vector2(2.0, 3.0)), wire)
		draw_rect(
			Rect2(at + Vector2(0.0, 2.0), Vector2(2.0, 2.0)),
			tone.darkened(0.35 * (1.0 - minf(strength, 1.0)))
		)
		var glow: Color = Color(tone, 0.22 * strength * blink)
		LampGlow.draw(self, at + Vector2(1.0, 3.0), 9.0, glow)


func _draw_lights() -> void:
	_glow(LAMP, 62.0, 0.34, 1.7)
	if plan.has_smith() and how_far(UpgradeTable.DRILL) >= 1.0:
		var coals: Rect2 = Rect2(SMITHY_X + 36.0, -14.0, 8.0, 2.0)
		draw_rect(coals, Color("ff9a3c"))
		draw_rect(Rect2(coals.position + Vector2(2.0, -1.0), Vector2(4.0, 1.0)), Color("ffd98a"))
		_glow(coals.get_center(), 26.0, 0.5, 3.3)
	if plan.hearts > 0 and plan.depth > 0:
		var pulse: float = pow(maxf(sin(clock * 0.95 * TAU), 0.0), 3.0)
		if Juice.fewer_flashes:
			pulse = 0.4
		var tone: Color = Color(HEART_COLOR, (0.26 + 0.22 * pulse) * maxf(light.lamps, 0.45))
		LampGlow.draw(self, Vector2(POST_X + 8.0, -81.0), 34.0, tone)
	if plan.level(UpgradeTable.LAMP) > 2:
		var turn: float = pow(maxf(sin(clock * 2.1), 0.0), 2.0)
		if Juice.fewer_flashes or Juice.reduced_motion:
			turn = 0.5
		var red: Color = Color(1.0, 0.26, 0.2, 0.55 * turn * maxf(light.lamps, 0.5))
		LampGlow.draw(self, Vector2(-9.0, -90.0), 20.0, red)
	if not plan.relics.is_empty():
		_glow(Vector2(HALL_X + 34.0, -26.0), 44.0, 0.22, 6.1)


func _glow(at: Vector2, radius: float, strength: float, phase: float) -> void:
	var flicker: float = 0.86 + 0.14 * sin(clock * 5.0 + phase + sin(clock * 13.0 + phase))
	if Juice.fewer_flashes:
		flicker = 0.93
	var power: float = strength * flicker * light.lamps + 0.3 * beat
	LampGlow.draw(self, at, radius, Color(1.0, 0.72, 0.34, power))


## How far a thing has pushed up: 0 it waits, 1 it stands. A little over 1 on the way.
func how_far(id: StringName) -> float:
	if not _born.has(id):
		return 1.0
	var age: float = (clock - _born[id]) / GROW
	if age >= 1.0:
		return 1.0
	return maxf(age, 0.0)


func _stand(
	id: StringName, picture: Texture2D, x: float, up: float = 0.0, tone: Color = Color.WHITE
) -> void:
	var size: Vector2 = picture.get_size()
	var share: float = how_far(id)
	if share < 1.0:
		_puff(Vector2(x + size.x * 0.5, 0.0), size.x, share)
		# It springs up a little too high and settles.
		var grown: float = 1.0 - pow(1.0 - share, 3.0) + 0.16 * sin(share * PI)
		size.y = roundf(size.y * grown)
	var area: Rect2 = Rect2(Vector2(x, 1.0 - up - size.y), size)
	draw_texture_rect(picture, area, false, Color(tone * tint, 1.0))


## A thing on a wall or a roof: at its place at once, with a puff around it.
func _hang(id: StringName, picture: Texture2D, at: Vector2) -> void:
	var share: float = how_far(id)
	if share <= 0.0:
		return
	if share < 1.0:
		_puff(at + picture.get_size() * 0.5, picture.get_size().x, share)
	draw_texture(picture, at - Vector2(0.0, roundf(6.0 * (1.0 - share))), tint)


func _puff(at: Vector2, wide: float, share: float) -> void:
	for lump: int in DUST:
		var side: float = float(lump) / float(DUST - 1) * 2.0 - 1.0
		var far: float = side * (wide * 0.5 + 12.0 * share)
		var spot: Vector2 = (
			at + Vector2(far, -absf(sin(share * PI)) * (4.0 + float(lump % 3) * 3.0))
		)
		var size: float = roundf(5.0 * (1.0 - share)) + 1.0
		var tone: Color = Color(0.80, 0.70, 0.60, 0.9 * (1.0 - share))
		draw_rect(Rect2(spot.round(), Vector2(size, size)), tone)


## A line of snow on something flat.
func _snow(x: float, height: float, wide: float) -> void:
	if snow <= 0.0:
		return
	var tone: Color = Color(Color("e9f0fb") * light.yard, 1.0)
	var deep: float = ceilf(snow * 3.0)
	draw_rect(Rect2(x, 1.0 - height - deep + 1.0, wide, deep), tone)
	for lump: int in int(wide / 9.0):
		var at: float = x + 3.0 + float(lump) * 9.0 + float(lump * 5 % 4)
		draw_rect(Rect2(at, 2.0 - height, 4.0, floorf(snow * 2.0)), tone)
