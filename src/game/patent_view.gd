class_name PatentView
extends RefCounted
## The two machines of a hall: each hangs on a chain beside the winch, with its name and what it
## does on a plate in the rock under it while he chooses. Whose hook is empty is on his back. Static
## functions that draw on MineProps.

const CELL: float = 16.0
const ART: float = MinerPainter.ART
## Tiles over the floor at which a machine hangs, and rows from the hook to the roof.
const HANGS: float = 1.7
const CHAIN: float = 2.6
## Side of a machine in units of the mine.
const SIDE: float = 21.0
## The plate, in pixels of the canvas.
const PLATE: Vector2 = Vector2(400.0, 196.0)
const MARGIN: float = 16.0
const NAME_SIZE: int = 34
const TEXT_SIZE: int = 25
const STATE_SIZE: int = 23
## All of that on a phone, where the canvas is small.
const PHONE: float = 1.6
## Lower there, and both plates stand together under the winch: the wheel of the left thumb and the
## tools under the right one have the corners.
const PHONE_PLATE: Vector2 = Vector2(440.0, 174.0)
const PHONE_GAP: float = 14.0
## Tiles from a machine at which its plate is there, once he has one of the two.
const NEAR: int = 2

const IRON: Color = Color("6e7c88")
const DARK: Color = Color("2a323a")
const PAPER: Color = Color(0.06, 0.09, 0.11, 0.94)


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
	if not open or PatentRules.hall_at(sim.cell) != hall:
		return
	for side: int in 2:
		var near: bool = absi(sim.cell.x - PatentRules.place(hall, side).x) <= NEAR
		if near or PatentRules.taken(sim, hall) < 0:
			_plate(on, hall, side)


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


## Under the floor, below its machine.
static func _plate(on: MineProps, hall: int, side: int) -> void:
	var font: Font = on.view.get_window().get_theme_default_font()
	var patent: int = PatentTable.of(hall, side)
	var his: bool = on.sim.relics.has(patent)
	var zoom: float = on.view.zoom
	var top: Vector2 = (Vector2(PatentRules.place(hall, side)) + Vector2(0.5, 1.0)) * CELL
	top += Vector2(0.0, 0.5 * CELL)
	var phone: bool = PhonePage.active()
	var scale: float = PHONE if phone else 1.0
	var plate: Vector2 = PHONE_PLATE if phone else PLATE
	if phone:
		var aside: float = (plate.x * scale * 0.5 + PHONE_GAP) / zoom
		var middle: float = (float(MineWorld.STATIONS[hall].x) + 0.5) * CELL
		top.x = middle + (aside if top.x > middle else -aside)
	on.draw_set_transform(top, 0.0, Vector2.ONE * scale / zoom)
	var corner: Vector2 = Vector2(-plate.x * 0.5, 0.0)
	var tone: Color = Palette.ACCENT_BRIGHT if his else Palette.gold()
	on.draw_rect(Rect2(corner - Vector2(3.0, 3.0), plate + Vector2(6.0, 6.0)), DARK)
	on.draw_rect(Rect2(corner, plate), PAPER)
	on.draw_rect(Rect2(corner, Vector2(plate.x, 5.0)), tone)
	var room: float = plate.x - MARGIN * 2.0
	var line: Vector2 = corner + Vector2(MARGIN, 34.0 if phone else 40.0)
	_line(on, font, line, on.tr(RelicTable.name_key(patent)), room, NAME_SIZE, tone)
	on.draw_multiline_string(
		font,
		line + Vector2(0.0, 28.0 if phone else 31.0),
		on.tr(RelicTable.text_key(patent)),
		HORIZONTAL_ALIGNMENT_LEFT,
		room,
		TEXT_SIZE,
		3,
		Palette.TEXT
	)
	line.y = corner.y + plate.y - (10.0 if phone else 14.0)
	_line(on, font, line, state_of(on.sim, hall, patent), room, STATE_SIZE, Color(tone, 0.85))
	on.draw_set_transform(Vector2.ZERO)


static func _line(
	on: MineProps, font: Font, at: Vector2, text: String, room: float, size: int, tone: Color
) -> void:
	on.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, room, size, tone)


## What stands at the foot of the plate.
static func state_of(sim: MineSim, hall: int, patent: int) -> String:
	if not sim.relics.has(patent):
		return TranslationServer.translate(&"PATENT_WALK")
	var left: Dictionary = {"count": PatentRules.trials_left(sim, hall)}
	return String(TranslationServer.translate(&"PATENT_TRIAL")).format(left)


## He has it: said once, over the hall, with a burst of its lamp.
static func on_taken(to: MineFeedback, center: Vector2, patent: int) -> void:
	Audio.play_sfx(&"relic")
	to.view.fx.burst(center - Vector2(0.0, 12.0), Palette.ACCENT_BRIGHT, 30, 95.0, -0.1, 0.9)
	to.view.actors.cheer(0.8)
	to.say(center, RelicTable.name_key(patent), Palette.ACCENT_BRIGHT)
	to.voice.tip("TIP_PATENT")
