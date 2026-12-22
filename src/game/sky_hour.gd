class_name SkyHour
extends RefCounted
## The light of the yard at an hour: dusk, night, dawn, day, the gold of the late afternoon and
## dusk again. Every value glides from one hour to the next. The pictures are painted in the
## light of dusk, so dusk leaves them as they are.

const DUSK_SKY: PackedColorArray = [
	Color("11122c"),
	Color("1d1840"),
	Color("321f52"),
	Color("54295f"),
	Color("82365f"),
	Color("b24a56"),
	Color("dc684a"),
	Color("f2954f"),
	Color("fcc66e")
]
const NIGHT_SKY: PackedColorArray = [
	Color("060817"),
	Color("090d22"),
	Color("0d1430"),
	Color("131d40"),
	Color("1a2850"),
	Color("23345f"),
	Color("2d416d"),
	Color("394f7a"),
	Color("475e86")
]
const DAWN_SKY: PackedColorArray = [
	Color("1c2c58"),
	Color("2b4878"),
	Color("447095"),
	Color("6d98ad"),
	Color("9fbcba"),
	Color("d0d3b6"),
	Color("f0d9a2"),
	Color("fbe3ae"),
	Color("fff1cc")
]
const DAY_SKY: PackedColorArray = [
	Color("1f5a96"),
	Color("2a6ca8"),
	Color("3b80b8"),
	Color("5296c6"),
	Color("6cabd2"),
	Color("88bfdc"),
	Color("a5d0e2"),
	Color("c2dfe6"),
	Color("dcebe6")
]
const GOLD_SKY: PackedColorArray = [
	Color("23406f"),
	Color("35517e"),
	Color("52668b"),
	Color("7a7c92"),
	Color("a89290"),
	Color("cfa684"),
	Color("eaba74"),
	Color("f7cd78"),
	Color("ffe29a")
]
const SKIES: Array[PackedColorArray] = [DUSK_SKY, NIGHT_SKY, DAWN_SKY, DAY_SKY, GOLD_SKY]
## In the order of the hours: what the far hills, the town and the yard are multiplied with.
const HILLS: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(0.34, 0.44, 0.72),
	Color(0.86, 1.28, 1.42),
	Color(0.82, 1.62, 1.62),
	Color(1.16, 1.24, 1.0)
]
const TOWN: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(0.40, 0.48, 0.72),
	Color(1.1, 1.36, 1.4),
	Color(1.7, 1.9, 1.62),
	Color(1.62, 1.46, 1.1)
]
const YARD: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(0.50, 0.57, 0.86),
	Color(0.98, 0.98, 1.02),
	Color(1.16, 1.15, 1.06),
	Color(1.14, 1.03, 0.86)
]
const CLOUD: Array[Color] = [
	Color(0.80, 0.36, 0.38, 0.62),
	Color(0.20, 0.25, 0.42, 0.5),
	Color(1.0, 0.86, 0.78, 0.8),
	Color(1.0, 1.0, 1.0, 0.88),
	Color(1.0, 0.82, 0.6, 0.8)
]
## The light that falls on the topmost rock and down an open shaft.
const GROUND: Array[Color] = [
	Color(0.52, 0.40, 0.56),
	Color(0.27, 0.33, 0.58),
	Color(0.58, 0.54, 0.56),
	Color(0.80, 0.80, 0.74),
	Color(0.76, 0.60, 0.44)
]
## How strong lamps and windows burn, and how many stars there are.
const LAMPS: PackedFloat32Array = [1.0, 1.3, 0.62, 0.22, 0.45]
const STARS: PackedFloat32Array = [0.8, 1.0, 0.12, 0.0, 0.0]
const TWILIGHT: Color = Color(0.52, 0.47, 0.74)
## Height of the sun over the hills in art pixels, and of the moon.
const SUN: PackedFloat32Array = [64.0, 10.0, 86.0, 168.0, 112.0]
const SUN_X: PackedFloat32Array = [-74.0, -110.0, -74.0, 60.0, -30.0]
const MOON: PackedFloat32Array = [-20.0, 158.0, 190.0, -20.0, -20.0]

var sky_from: int = 0
var sky_to: int = 0
var sky_share: float = 0.0
## What the sky itself is multiplied with: white, gray under clouds.
var air: Color = Color.WHITE
var hills: Color = Color.WHITE
var town: Color = Color.WHITE
var yard: Color = Color.WHITE
var cloud: Color = Color.WHITE
var ground: Color = GROUND[0]
var lamps: float = 1.0
var stars: float = 1.0
var sun: Vector2 = Vector2.ZERO
var moon: float = 0.0


## The light at an hour (0 to HOURS, it wraps). dawn: how far the morning after the heart has
## come, it goes over everything else.
static func at(hour: float, dawn: float = 0.0) -> SkyHour:
	var made: SkyHour = SkyHour.new()
	var whole: float = fposmod(hour, float(YardPlan.HOURS))
	made._mix(int(whole), (int(whole) + 1) % YardPlan.HOURS, whole - floorf(whole))
	if dawn > 0.0:
		var morning: SkyHour = SkyHour.new()
		morning._mix(YardPlan.DAWN, YardPlan.DAWN, 0.0)
		made._toward(morning, dawn)
	return made


## Clouds take the color and the sun out of an hour. share: 0 clear to 1 overcast.
func overcast(share: float) -> void:
	air = Color.WHITE.lerp(Color(0.62, 0.68, 0.76), share)
	hills = _gray(hills, share * 0.55, 0.82)
	town = _gray(town, share * 0.5, 0.86)
	yard = _gray(yard, share * 0.4, 0.86)
	cloud = Color(_gray(cloud, share * 0.8, 0.78), lerpf(cloud.a, 0.95, share))
	ground = _gray(ground, share * 0.5, 0.8)
	stars *= 1.0 - share
	lamps = maxf(lamps, 0.75 * share)


static func _gray(color: Color, share: float, dim: float) -> Color:
	var flat: float = color.get_luminance()
	var mixed: Color = color.lerp(Color(flat * 0.95, flat, flat * 1.08, color.a), share)
	var power: float = lerpf(1.0, dim, share)
	return Color(mixed.r * power, mixed.g * power, mixed.b * power, color.a)


func _mix(from: int, to: int, share: float) -> void:
	sky_from = from
	sky_to = to
	sky_share = share
	if from == YardPlan.NIGHT or to == YardPlan.NIGHT:
		# On the way into the night and out of it the sky is darker than both of its ends:
		# orange and blue alone would mix to a dirty gray.
		air = Color.WHITE.lerp(TWILIGHT, sin(share * PI))
	hills = HILLS[from].lerp(HILLS[to], share)
	town = TOWN[from].lerp(TOWN[to], share)
	yard = YARD[from].lerp(YARD[to], share)
	cloud = CLOUD[from].lerp(CLOUD[to], share)
	ground = GROUND[from].lerp(GROUND[to], share)
	lamps = lerpf(LAMPS[from], LAMPS[to], share)
	stars = lerpf(STARS[from], STARS[to], share)
	sun = Vector2(lerpf(SUN_X[from], SUN_X[to], share), lerpf(SUN[from], SUN[to], share))
	moon = lerpf(MOON[from], MOON[to], share)


func _toward(other: SkyHour, share: float) -> void:
	# Two pictures of the sky are all that is drawn: the nearer one fades into the morning.
	sky_from = sky_to if sky_share > 0.5 else sky_from
	sky_to = other.sky_from
	sky_share = share
	air = air.lerp(other.air, share)
	hills = hills.lerp(other.hills, share)
	town = town.lerp(other.town, share)
	yard = yard.lerp(other.yard, share)
	cloud = cloud.lerp(other.cloud, share)
	ground = ground.lerp(other.ground, share)
	lamps = lerpf(lamps, other.lamps, share)
	stars = lerpf(stars, other.stars, share)
	sun = sun.lerp(other.sun, share)
	moon = lerpf(moon, other.moon, share)
