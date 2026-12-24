class_name HomePainter
extends RefCounted
## Draws what the player has had built in the yard (Homestead) and what the yard does by itself:
## the winch house as far as it is mended, the row of things behind the fence, the wings on both
## sides, and small things that come with the weather. Belongs to SurfaceView, which gives it
## the light and the clock. Placed in art pixels from the mouth of the shaft.

const HUT: Vector2 = SurfaceView.HUT
const MILL_X: float = -171.0
## The middle of the sails, and how fast they turn by the weather: clear, rain, wind, mist, snow.
const HUB: Vector2 = Vector2(-152.0, -66.0)
const WIND: PackedFloat32Array = [1.2, 1.8, 4.5, 0.4, 0.9]
const TOWER_X: float = -80.0
const DOME_X: float = 208.0
const BALLOON: Vector2 = Vector2(38.0, -115.0)
const TREES: PackedFloat32Array = [-131.0, -21.0, 34.0]
## The rows of things behind the fence stand a little higher than the yard.
const BACK_ROW: float = -5.0
const BEDS_X: float = -300.0
const HEARTH_X: float = 318.0
const PLAQUES: Vector2 = Vector2(-97.0, -44.0)
const FLAMES: int = 7
## Where the rain gathers: from where, and how wide.
const PUDDLES: PackedVector2Array = [
	Vector2(-214.0, 26.0), Vector2(-68.0, 20.0), Vector2(44.0, 24.0), Vector2(158.0, 32.0)
]
const GOLD: Color = Color("ffb03c")

var plan: YardPlan = YardPlan.new()
var clock: float = 0.0
var light: SkyHour = SkyHour.at(0.0)
var weather: YardPlan.Weather = YardPlan.Weather.CLEAR
var yard: YardView
## The hour of the yard, for the clock on the tower.
var hour: float = 0.0

var _art: HomeArt
var _house: HouseArt


func _init(owner_yard: YardView) -> void:
	yard = owner_yard


## Before the pines and the fence are drawn: the big things, half in the haze of the evening.
func paint_back(on: Node2D) -> void:
	_art = YardArt.shared().homes
	_house = YardArt.shared().house
	if plan.has_home(HomeTable.ORCHARD):
		var picture: Texture2D = _art.trees[_tree_state()]
		for x: float in TREES:
			_rise(on, HomeTable.ORCHARD, picture, x)
	if plan.has_home(HomeTable.MILL):
		_paint_mill(on)
	if plan.has_home(HomeTable.CLOCK):
		_paint_tower(on)
	if plan.has_home(HomeTable.DOME):
		_paint_dome(on)
	if plan.has_home(HomeTable.BALLOON):
		_paint_balloon(on)


## The winch house, as far as it is mended.
func paint_house(on: Node2D) -> void:
	var tone: Color = light.yard
	var care: int = plan.care()
	on.draw_texture(_house.poor_walls if care == 0 else _house.walls, HUT, tone)
	if care >= 2:
		on.draw_texture(_house.trims[plan.roof], HUT, tone)
	var roof: Texture2D = _house.roofs[plan.roof]
	if care < 2:
		roof = _house.worn_roof if care == 0 else _house.patched_roof
	on.draw_texture(roof, HUT, tone)
	# The window burns at night when the house is dark.
	var panes: Color = Color(1.0, 0.76, 0.36, clampf(light.lamps - 0.9, 0.0, 0.4))
	on.draw_rect(Rect2(HUT + Vector2(HouseArt.WINDOW.position), HouseArt.WINDOW.size), panes)
	if care >= 3:
		on.draw_texture(_house.attics[plan.roof], HUT, tone)
		var attic: Vector2 = HUT + Vector2(HouseArt.ATTIC.position) + Vector2(7.0, 7.0)
		on.draw_rect(Rect2(attic, Vector2(6.0, 6.0)), panes)
		LampGlow.draw(on, attic + Vector2(3.0, 3.0), 20.0, _warm(0.26))


## The wings on both sides, over the fence, and what the weather brings.
func paint_front(on: Node2D) -> void:
	if plan.has_home(HomeTable.GARDEN):
		var stage: int = HomeTable.stage(plan.home[HomeTable.GARDEN])
		for bed: int in HomeArt.Crop.size():
			var picture: Texture2D = _art.beds[bed][stage]
			_stand(on, HomeTable.GARDEN, picture, BEDS_X - float(bed) * 37.0)
	if plan.has_home(HomeTable.FIRE):
		_paint_fire(on)
	if plan.has_smith():
		for number: int in plan.hunters.size():
			var at: Vector2 = PLAQUES + Vector2(float(plan.hunters[number]) * 11.0, 0.0)
			var tone: Color = _tone().lerp(light.yard, 0.75)
			on.draw_texture(_art.plaques[plan.hunters[number]], at, Color(tone, 1.0))
	if weather == YardPlan.Weather.SNOW and plan.has_children():
		_stand(on, &"", _art.snowman, 151.0)
	elif weather == YardPlan.Weather.RAIN:
		_paint_puddles(on)


## The sky lies in them, and a ring runs over one after the other.
func _paint_puddles(on: Node2D) -> void:
	var sky: Color = Color(light.hills.lerp(Color(0.72, 0.8, 0.94), 0.5) * light.yard, 1.0)
	for number: int in PUDDLES.size():
		var spot: Vector2 = PUDDLES[number]
		on.draw_rect(Rect2(spot.x, -2.0, spot.y, 2.0), sky.darkened(0.35))
		on.draw_rect(Rect2(spot.x + 2.0, -3.0, spot.y - 5.0, 1.0), sky.darkened(0.35))
		on.draw_rect(Rect2(spot.x + 3.0, -2.0, spot.y - 9.0, 1.0), sky)
		if Juice.reduced_motion:
			continue
		var age: float = fposmod(clock * 0.8 + float(number) * 0.37, 1.0)
		var wide: float = roundf(2.0 + age * 5.0)
		var middle: float = spot.x + spot.y * 0.5
		var ring: Color = Color(1.0, 1.0, 1.0, 0.5 * (1.0 - age))
		on.draw_rect(Rect2(middle - wide, -2.0, 2.0, 1.0), ring)
		on.draw_rect(Rect2(middle + wide - 2.0, -2.0, 2.0, 1.0), ring)


## They flower, bear apples and stand bare, by the trips since they came.
func _tree_state() -> int:
	var trips: int = plan.home[HomeTable.ORCHARD]
	if trips < 2:
		return 1
	return [2, 1, 3, 3, 1, 0][(trips - 2) / 2 % 6]


func _paint_mill(on: Node2D) -> void:
	_rise(on, HomeTable.MILL, _art.mill, MILL_X)
	if yard.how_far(HomeTable.MILL) < 1.0:
		return
	var turned: float = 0.0 if Juice.reduced_motion else clock * WIND[weather]
	var picture: Texture2D = _art.sails[int(turned) % HomeArt.SAIL_FRAMES]
	var side: float = float(HomeArt.SAILS)
	on.draw_texture(picture, HUB - Vector2(side, side) * 0.5 + Vector2(0.5, 0.5), _far_tone())


func _paint_tower(on: Node2D) -> void:
	_rise(on, HomeTable.CLOCK, _art.tower, TOWER_X)
	if yard.how_far(HomeTable.CLOCK) < 1.0:
		return
	var face: Vector2 = Vector2(TOWER_X + 13.0, BACK_ROW - float(HomeArt.TOWER.y) + 33.0)
	LampGlow.draw(on, face, 22.0, _warm(0.3))
	# A day of the yard has five hours, the clock shows twelve for each round of them.
	var time: float = fposmod(hour + 0.5, float(YardPlan.HOURS)) / float(YardPlan.HOURS) * 24.0
	_hand(on, face, time / 12.0 * TAU, 4)
	_hand(on, face, time * TAU, 6)


func _hand(on: Node2D, from: Vector2, turn: float, long: int) -> void:
	var way: Vector2 = Vector2.UP.rotated(turn)
	for step: int in long:
		on.draw_rect(Rect2((from + way * float(step)).round(), Vector2.ONE), PixelCanvas.OUTLINE)


## By night the dome is open and a thin light falls out of it.
func _paint_dome(on: Node2D) -> void:
	var is_clear: bool = weather == YardPlan.Weather.CLEAR or weather == YardPlan.Weather.WIND
	var dark: bool = light.stars > 0.5 and is_clear
	_rise(on, HomeTable.DOME, _art.open_dome if dark else _art.dome, DOME_X)
	if dark and yard.how_far(HomeTable.DOME) >= 1.0:
		LampGlow.draw(on, Vector2(DOME_X + 23.0, BACK_ROW - 40.0), 26.0, _warm(0.3))


## It hangs on its rope behind the house and sinks and rises a little with the air.
func _paint_balloon(on: Node2D) -> void:
	var share: float = yard.how_far(HomeTable.BALLOON)
	if share <= 0.0:
		return
	var sway: float = 0.0 if Juice.reduced_motion else sin(clock * 0.35) * 2.0
	var at: Vector2 = BALLOON + Vector2(sway, sin(clock * 0.23) * 2.0 if sway != 0.0 else 0.0)
	at.y = lerpf(-50.0, at.y, share)
	var foot: Vector2 = Vector2(at.x + 18.0, at.y + float(HomeArt.BALLOON.y) - 2.0).round()
	on.draw_rect(Rect2(foot, Vector2(1.0, -foot.y - 14.0)), Color(PixelCanvas.OUTLINE, 0.8))
	on.draw_texture(_art.balloon, at.round(), Color(light.yard * 0.94, 1.0))


## Flames of three tones over the logs. It smokes when it rains.
func _paint_fire(on: Node2D) -> void:
	_stand(on, HomeTable.FIRE, _art.hearth, HEARTH_X)
	_stand(on, HomeTable.FIRE, _art.log_seat, HEARTH_X - 32.0)
	_stand(on, HomeTable.FIRE, _art.log_seat, HEARTH_X + 34.0)
	if yard.how_far(HomeTable.FIRE) < 1.0 or weather == YardPlan.Weather.RAIN:
		return
	var middle: Vector2 = Vector2(HEARTH_X + 14.0, -8.0)
	for flame: int in FLAMES:
		var way: float = float(flame) - float(FLAMES - 1) * 0.5
		var tall: float = 9.0 - absf(way) * 2.0
		if not Juice.reduced_motion:
			tall += roundf(sin(clock * 5.0 + float(flame) * 2.1) * 1.6)
		tall = maxf(tall, 2.0)
		var foot: Vector2 = middle + Vector2(way * 2.0, 0.0)
		on.draw_rect(Rect2(foot - Vector2(0.0, tall), Vector2(2.0, tall)), Color("e8582a"))
		on.draw_rect(Rect2(foot - Vector2(0.0, tall * 0.7), Vector2(2.0, tall * 0.7)), GOLD)
		if absf(way) < 1.5:
			on.draw_rect(Rect2(foot - Vector2(0.0, 3.0), Vector2(2.0, 3.0)), Color("fff0b0"))
	LampGlow.draw(on, middle - Vector2(0.0, 5.0), 58.0, _warm(0.42))


func _warm(power: float) -> Color:
	return Color(1.0, 0.72, 0.34, power * light.lamps)


func _tone() -> Color:
	return yard.tint


## Things behind the fence lie half in the haze.
func _far_tone() -> Color:
	return Color(light.yard * Color(0.84, 0.82, 0.93), 1.0)


## A thing of the yard, on the ground and in the light of the others.
func _stand(on: Node2D, id: StringName, picture: Texture2D, x: float) -> void:
	_draw_thing(on, id, picture, Vector2(x, 1.0), _tone())


## A thing behind the fence.
func _rise(on: Node2D, id: StringName, picture: Texture2D, x: float) -> void:
	_draw_thing(on, id, picture, Vector2(x, BACK_ROW), _far_tone())


func _draw_thing(
	on: Node2D, id: StringName, picture: Texture2D, foot: Vector2, tone: Color
) -> void:
	var size: Vector2 = picture.get_size()
	var share: float = yard.how_far(id)
	if share <= 0.0:
		return
	size.y = roundf(size.y * (1.0 - pow(1.0 - share, 3.0)))
	on.draw_texture_rect(picture, Rect2(foot - Vector2(0.0, size.y), size), false, tone)
