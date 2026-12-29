class_name PatentView
extends RefCounted
## The two machines of a hall: each hangs on a chain beside the winch, in the light of a lamp while
## he can still take it. Whose hook is empty is on his back. What they do stands on a page, see
## RelicPopup. Static functions that draw on MineProps.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
## Tiles over the floor at which a machine hangs, and rows from the hook to the roof.
const HANGS: float = 1.7
const CHAIN: float = 2.6
## Side of a machine in units of the mine.
const SIDE: float = 21.0

const IRON: Color = Color("6e7c88")
const DARK: Color = Color("2a323a")


static func paint(on: MineProps, hall: int) -> void:
	var sim: MineSim = on.sim
	if not PatentRules.has_any(sim) or sim.stations <= hall:
		return
	var winch: Vector2i = MineWorld.STATIONS[hall]
	if absf(on.view.camera.y / CELL - float(winch.y)) > 16.0:
		return
	var open: bool = PatentRules.can_take(sim, hall)
	for side: int in 2:
		var patent: int = PatentTable.of(hall, side)
		var at: Vector2 = (Vector2(PatentRules.place(hall, side)) + Vector2(0.5, 1.0)) * CELL
		_machine(on, at, patent, open, sim.relics.has(patent))


static func _machine(on: MineProps, at: Vector2, patent: int, open: bool, his: bool) -> void:
	var hook: Vector2 = ((at - Vector2(0.0, (HANGS + 0.7) * CELL)) / ART).round() * ART
	for link: int in roundi(CHAIN * CELL / (3.0 * ART)):
		var spot: Vector2 = hook - Vector2(0.0, float(link) * 3.0 * ART)
		var wide: float = 2.0 if link % 2 == 0 else 1.0
		on.draw_rect(Rect2(spot - Vector2(ART, 0.0), Vector2(3.0, 3.0) * ART), DARK)
		on.draw_rect(Rect2(spot, Vector2(wide, 2.0) * ART), IRON)
	if his:
		# Only the empty hook is left.
		on.draw_rect(Rect2(hook + Vector2(-ART, 2.0 * ART), Vector2(3.0, 4.0) * ART), DARK)
		on.draw_rect(Rect2(hook + Vector2(-ART, 5.0 * ART), Vector2(5.0, 1.0) * ART), IRON)
		on.draw_rect(Rect2(hook + Vector2(3.0 * ART, 3.0 * ART), Vector2(1.0, 3.0) * ART), IRON)
		return
	var tone: Color = Color.WHITE if open else Color(0.42, 0.44, 0.48)
	var box: Rect2 = Rect2(hook + Vector2(-SIDE * 0.5, ART), Vector2(SIDE, SIDE))
	if open:
		LampGlow.draw(on, box.get_center(), 30.0, Color(1.0, 0.8, 0.48, 0.34))
	on.draw_texture_rect(Emblem.relic(patent), box, false, tone)


## He has it: said once, over the hall, with a burst of its lamp.
static func on_taken(to: MineFeedback, center: Vector2, patent: int) -> void:
	Audio.play_sfx(&"relic")
	to.view.fx.burst(center - Vector2(0.0, 12.0), Palette.ACCENT_BRIGHT, 30, 95.0, -0.1, 0.9)
	to.view.actors.cheer(0.8)
	to.say(center, RelicTable.name_key(patent), Palette.ACCENT_BRIGHT)
