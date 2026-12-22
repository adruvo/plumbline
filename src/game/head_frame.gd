class_name HeadFrame
extends Node2D
## The headframe with its wheel, in front of everything the player has collected: however full
## the yard gets, the winch and the miner under it stand in light of their own.

const ART: float = MinerPainter.ART
## The pool of light on the ground around the shaft, in art pixels, and how strong it is over
## an empty and over a full yard.
const POOL: Rect2 = Rect2(-74.0, -112.0, 148.0, 128.0)
const POOL_TONE: Color = Color(1.0, 0.86, 0.62)
const POWER: Vector2 = Vector2(0.06, 0.30)

var sim: MineSim
var light: SkyHour = SkyHour.at(0.0)
## How full the yard is, see YardPlan.fullness.
var crowd: float = 0.0

var _art: SurfaceArt


func _ready() -> void:
	_art = SurfaceArt.shared()


## The wheel turns with the cable that runs over it, from the drum in the house down the shaft.
func _draw() -> void:
	draw_set_transform(SurfaceView.MOUTH, 0.0, Vector2(ART, ART))
	var pool: float = lerpf(POWER.x, POWER.y, crowd) * clampf(1.25 - light.lamps * 0.3, 0.7, 1.0)
	LampGlow.draw_wide(self, POOL, Color(POOL_TONE * light.yard.lerp(Color.WHITE, 0.6), pool))
	var out: float = sim.cable_used() if sim != null else 0.0
	var color: Color = MineActors.cable_color(sim.cable) if sim != null else Color.WHITE
	var rim: float = 14.0
	var from: Vector2 = SurfaceView.HUB + Vector2(rim * 0.75, -rim * 0.65)
	var to: Vector2 = SurfaceView.HUT + Vector2(24.0, 62.0)
	_line(from, to, Color(color.darkened(0.35) * light.yard, 1.0))
	var tone: Color = light.yard.lerp(Color.WHITE, 0.22 * crowd)
	var corner: Vector2 = Vector2(-float(SurfaceArt.FRAME_X), 1.0 - _art.frame.get_size().y)
	draw_texture(_art.frame, corner, tone)
	var side: float = float(SurfaceArt.WHEEL)
	var step: int = posmod(floori(out * 5.0), SurfaceArt.WHEEL_FRAMES)
	var wheel: Vector2 = SurfaceView.HUB - Vector2(side, side) * 0.5 + Vector2(0.5, 0.5)
	draw_texture(_art.wheels[step], wheel, tone)


## A line one art pixel thick, in steps like everything else here.
func _line(from: Vector2, to: Vector2, color: Color) -> void:
	var long: int = int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
	for step: int in long + 1:
		var share: float = float(step) / float(maxi(long, 1))
		var at: Vector2 = from.lerp(to, share).round()
		at.y += roundf(sin(share * PI) * 3.0)
		draw_rect(Rect2(at + Vector2(0.0, 1.0), Vector2(2.0, 1.0)), PixelCanvas.OUTLINE)
		draw_rect(Rect2(at, Vector2.ONE), color)
