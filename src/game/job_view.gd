class_name JobView
extends Node2D
## The job he has with him, as it is seen in the mine: the marked stone, the line of the plumb,
## the trap, the wheel, the old machine, the star and the lamps, and what is heard and said about
## them. Also the board beside the winch, and the winch of Slate Landing when it comes to life.

## So many steps are all said aloud, of more every fourth.
const FEW: int = 6
const CELL: float = 16.0
const ART: float = MinerPainter.ART
const REACH: float = 20.0
const CHALK: Color = Color("fff2cc")
const WARM: Color = Color(1.0, 0.76, 0.42)
const COLD: Color = Color(0.62, 0.84, 1.0)
const HOT: Color = Color(1.0, 0.42, 0.12)
const WATER: Color = Color("5fb8e0")
## The foot of the board, in tiles from the winch: at the surface and in a hall.
const BOARD_UP: Vector2 = Vector2(-3.4, 1.0)
const BOARD_DOWN: Vector2 = Vector2(-4.0, 1.0)

var sim: MineSim
var view: MineView
var clock: float = 0.0

var _machine_row: int = -1
var _wheel_turn: float = 0.0
var _rattle: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func handle(event: Vector4i, feedback: MineFeedback) -> void:
	var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * CELL
	match event.x:
		MineSim.Ev.JOB:
			_on_job(event.w, center, feedback)
		MineSim.Ev.LANDING:
			Audio.play_sfx(&"station")
			view.actors.cheer(1.6)
			view.moments.wave(center, Palette.lamp(), 0.9)
			view.fx.burst(center, Palette.lamp(), 50, 120.0, -0.2, 1.2)
			feedback.hud.show_banner(tr("GAME_LANDING"), tr("GAME_LANDING_SUB"), Palette.lamp())
			feedback.tip.call("TIP_LANDING", &"")
		MineSim.Ev.SURFACE:
			if not sim.board.slips.is_empty():
				feedback.tip.call("TIP_BOARD", MinerHands.SEND)


func _on_job(sign: int, center: Vector2, feedback: MineFeedback) -> void:
	var slip: JobSlip = sim.board.job()
	match sign:
		JobRules.Sign.TAKEN:
			Audio.play_sfx(&"order")
			view.actors.cheer(0.6)
			if slip != null:
				feedback.tip.call(JobTable.tip_key(slip.kind), &"")
		JobRules.Sign.BACK:
			Audio.play_sfx_pitched(&"order", 0.8, -6.0)
			feedback.hud.take_back()
		JobRules.Sign.STEP:
			var many: int = 1 if slip == null else slip.have
			Audio.play_sfx_pitched(&"ore", 0.9 + 0.05 * float(many), -4.0)
			# A long row of steps would leave a trail of numbers: the panel counts all of them.
			if slip != null and slip.need > 1 and (slip.need <= FEW or many % 4 == 0):
				var words: String = "%d / %d" % [slip.have, slip.need]
				view.fx.float_text(center - Vector2(0.0, 26.0), words, CHALK, true)
		JobRules.Sign.READY:
			Audio.play_sfx(&"order")
			view.moments.wave(center, CHALK, 1.0, 1.4)
			feedback.say(center, "JOB_IS_DONE", Palette.gold())
		JobRules.Sign.CAUGHT:
			Audio.play_sfx(&"clang")
			view.debris.dust(center, 14, MineActors.DUST, Vector2.UP * 14.0, 14.0)
			view.moments.wave(center, CHALK, 1.0, 1.4)
			feedback.say(center, "JOB_CAUGHT", Palette.gold())
		JobRules.Sign.LOST:
			Audio.play_sfx(&"order_lost")
			feedback.say(center, "JOB_IS_LOST", Palette.negative())
		JobRules.Sign.PAID:
			Audio.play_sfx(&"order")
			var paid: String = tr("JOB_PAID").format({"pay": sim.board.last_pay})
			feedback.hud.show_banner(paid, tr(JobTable.name_key(sim.board.last)), Palette.gold())
		JobRules.Sign.SINKS:
			Audio.play_sfx_pitched(&"taut", 0.7, -6.0)
			view.actors.pluck(0.6)
			feedback.say(center, "JOB_PULLS", Palette.negative())
		JobRules.Sign.RINGS:
			_rattle = 1.0
			view.moments.wave(center, CHALK, 0.8, 1.4)


func advance(now: float) -> void:
	var delta: float = clampf(now - clock, 0.0, 0.1)
	clock = now
	var engine: Vector3i = sim.board.engine
	if engine.z > 0 and engine.y != _machine_row:
		_machine_row = engine.y
		_grind()
	var slip: JobSlip = sim.board.job()
	if slip != null and slip.kind == JobTable.Kind.WHEEL and slip.is_done():
		_wheel_turn += delta * 7.0
	if slip != null and slip.runs:
		_rattle -= delta
		if _rattle <= 0.0:
			_rattle = 0.45
			var away: float = _middle(slip.spot).distance_to(view.miner_position() * CELL) / CELL
			Audio.play_sfx_pitched(&"knock", 1.7, -2.0 - away * 0.8)
	queue_redraw()


func _middle(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


func _is_near(cell: Vector2i) -> bool:
	return _middle(cell).distance_to(view.camera) < REACH * CELL


## The machine bites into the next row.
func _grind() -> void:
	var spot: Vector2 = _middle(Vector2i(sim.board.engine.x, sim.board.engine.y))
	var away: float = spot.distance_to(view.miner_position() * CELL) / CELL
	Audio.play_sfx_pitched(&"machine", randf_range(0.9, 1.1), -2.0 - away * 0.7)
	view.debris.dust(spot, 5, MineActors.DUST, Vector2.UP * 14.0, 9.0)
	view.debris.sparks(spot, 5, Vector2.UP, Color("ffd98a"))


func _draw() -> void:
	if sim == null or view == null:
		return
	_draw_board()
	if sim.board.engine.x >= 0 and _is_near(Vector2i(sim.board.engine.x, sim.board.engine.y)):
		_draw_machine(sim.board.engine)
	for key: int in sim.items:
		var item: int = sim.items[key]
		if item >= RoomTable.Item.BELL or item == RoomTable.Item.STAR:
			var cell: Vector2i = MineWorld.cell_of(key)
			if _is_near(cell):
				_draw_thing(item, cell)
	for room: Vector4i in sim.rooms:
		if room.x == RoomTable.WHEEL and _is_near(Vector2i(room.y, room.z)):
			_draw_wheel(Vector2i(room.y, room.z) + JobPlaces.mark_in(room.x))
	var slip: JobSlip = sim.board.job()
	if slip == null or not sim.board.built or slip.lost:
		return
	match slip.kind:
		JobTable.Kind.PLUMB:
			_draw_plumb(slip)
		JobTable.Kind.STONE:
			_draw_stone(slip)
		JobTable.Kind.LUMP, JobTable.Kind.ROPE:
			if RigJobs.mark(sim, slip) != RigJobs.NOWHERE:
				_draw_stone(slip)
		JobTable.Kind.BIT:
			_draw_hard(slip)


func _seen(cell: Vector2i) -> float:
	var lit: float = float(sim.light.light_at(cell.x, cell.y)) / 255.0
	return clampf(lit + (0.45 if sim.light.is_explored(cell.x, cell.y) else 0.0), 0.0, 1.0)


## The board stands where he can reach it from the winch.
func _draw_board() -> void:
	if not sim.tales.open or sim.tales.opening < TaleTable.OPENINGS:
		return
	if absf(view.camera.y / CELL - float(sim.anchor.y)) > 16.0:
		return
	var from: Vector2 = BOARD_UP if sim.anchor == MineSim.ANCHOR else BOARD_DOWN
	var foot: Vector2 = (Vector2(sim.anchor) + Vector2(0.5, 0.0) + from) * CELL
	var hangs: int = sim.board.slips.size()
	if sim.board.taken >= 0:
		hangs -= 1
	if sim.anchor != MineSim.ANCHOR:
		LampGlow.draw(self, foot - Vector2(0.0, 14.0), 30.0, Color(WARM, 0.3))
	_stand(JobArt.board(hangs), foot, Color.WHITE)


func _draw_thing(item: int, cell: Vector2i) -> void:
	var seen: float = _seen(cell)
	var tint: Color = Color.WHITE.darkened(0.55 * (1.0 - seen))
	var foot: Vector2 = _middle(cell) + Vector2(0.0, 8.0)
	match item:
		RoomTable.Item.STAR:
			_draw_star(foot)
			return
		RoomTable.Item.LANTERN:
			# It is to be seen from far away: he has to know where he is going.
			LampGlow.draw(self, foot - Vector2(0.0, 7.0), 54.0, Color(WARM, 0.3))
			LampGlow.draw(self, foot - Vector2(0.0, 7.0), 20.0, Color(WARM, 0.5))
			_stand(JobArt.lantern(), foot, tint.lerp(Color.WHITE, 0.5))
		RoomTable.Item.BELL:
			LampGlow.draw(self, foot - Vector2(0.0, 7.0), 46.0, Color(WARM, 0.3))
			if seen > 0.05:
				_stand(JobArt.bell(), foot, tint)
		RoomTable.Item.RATTLE:
			LampGlow.draw(self, foot - Vector2(0.0, 7.0), 46.0, Color(WARM, 0.3))
			if seen > 0.05:
				_stand(JobArt.rattle(), foot, tint)


## White at first, then gold, then red, and in the end a stone.
func _draw_star(foot: Vector2) -> void:
	var slip: JobSlip = sim.board.job()
	var share: float = 0.3
	if slip != null and slip.kind == JobTable.Kind.STAR:
		share = float(slip.left) / float(maxi(slip.total, 1))
	var middle: Vector2 = foot - Vector2(0.0, 6.0)
	var tone: Color = HOT.lerp(COLD, smoothstep(0.4, 1.0, share))
	LampGlow.draw(self, middle, 22.0 + 40.0 * share, Color(tone, 0.2 + 0.5 * share))
	_stand(TaleArt.star(ceili(share * 3.0)), foot + Vector2(0.0, 0.6), Color.WHITE)
	for spark: int in ceili(share * 5.0):
		var age: float = fposmod(clock * 0.4 + float(spark) * 0.23, 1.0)
		var way: float = sin(float(spark) * 2.7) * 9.0
		_block(middle + Vector2(way, 2.0 - age * 22.0), Vector2.ONE, Color(tone, 1.0 - age))


func _draw_machine(engine: Vector3i) -> void:
	var foot: Vector2 = (Vector2(engine.x, engine.y) + Vector2(0.5, 1.0)) * CELL
	var runs: bool = engine.z > 0
	var gap: Vector2i = (sim.cell - Vector2i(engine.x, engine.y)).abs()
	var works: bool = runs and maxi(gap.x, gap.y) <= JobRules.ENGINE_NEAR
	if runs:
		LampGlow.draw(self, foot - Vector2(0.0, 16.0), 34.0, Color(WARM, 0.5))
	if works:
		var beat: float = float(sim.ticks % JobRules.ENGINE_TICKS) / float(JobRules.ENGINE_TICKS)
		foot.y += roundf(beat * CELL / ART) * ART
	var tint: Color = Color.WHITE if runs else Color.WHITE.darkened(0.35)
	_stand(TaleArt.machine(), foot + Vector2(0.0, 5.0), tint)


func _draw_wheel(cell: Vector2i) -> void:
	var slip: JobSlip = sim.board.job()
	var seen: float = _seen(cell + Vector2i.UP)
	var middle: Vector2 = _middle(cell) - Vector2(0.0, 5.0)
	if slip != null and slip.kind == JobTable.Kind.WHEEL and not slip.is_done():
		LampGlow.draw(self, middle, 60.0, Color(WATER, 0.3))
		# Where the water has to come from.
		var lake: Vector2 = (
			(Vector2(slip.other) + Vector2(RoomTable.size(RoomTable.LAKE)) * 0.5) * CELL
		)
		LampGlow.draw(self, lake, 60.0, Color(WATER, 0.34))
		_drip(lake, middle)
	if seen < 0.05:
		return
	var wide: Vector2 = Vector2(38.0, 38.0) * ART
	var turn: ImageTexture = JobArt.wheel(int(_wheel_turn))
	var corner: Vector2 = ((middle - wide * 0.5) / ART).round() * ART
	draw_texture_rect(turn, Rect2(corner, wide), false, Color.WHITE.darkened(0.55 * (1.0 - seen)))


## Drops that run through the rock from the lake to the wheel: the way to dig.
func _drip(from: Vector2, to: Vector2) -> void:
	for drop: int in 7:
		var age: float = fposmod(clock * 0.35 + float(drop) / 7.0, 1.0)
		_block(from.lerp(to, age), Vector2(2.0, 2.0), Color(WATER, 0.75 * sin(age * PI)))


## A line of chalk across the shaft at the depth he has to hang at, and marks on the way to it.
func _draw_plumb(slip: JobSlip) -> void:
	var tone: Color = Color(Palette.gold() if slip.is_done() else CHALK, 0.8)
	var x: float = (float(slip.spot.x) + 0.5) * CELL
	var foot: float = (float(slip.spot.y) + 1.0) * CELL
	for dash: int in 9:
		_block(Vector2(x + float(dash - 4) * 6.0 - 1.5, foot - 1.0), Vector2(5.0, 2.0), tone)
	LampGlow.draw(self, Vector2(x, foot - 6.0), 40.0, Color(CHALK, 0.2))
	if slip.is_done():
		return
	for row: int in range(maxi(sim.cell.y + 1, 0), slip.spot.y + 1):
		if row % 2 == 0 and absf(float(row) * CELL - view.camera.y) < REACH * CELL:
			_block(Vector2(x, (float(row) + 0.5) * CELL), Vector2(1.0, 4.0), Color(CHALK, 0.34))


## The stone the cable has to run over: a ring and a cross of chalk that shine through the rock.
func _draw_stone(slip: JobSlip) -> void:
	var middle: Vector2 = _middle(slip.spot)
	var tone: Color = Palette.gold() if slip.is_done() else CHALK
	LampGlow.draw(self, middle, 44.0, Color(tone, 0.32))
	var corner: Vector2 = middle - Vector2(8.0, 8.0)
	for edge: int in 28:
		if edge % 4 == 3:
			continue
		var t: float = float(edge) * ART
		for spot: Vector2 in [Vector2(t, 0.0), Vector2(t, 15.4), Vector2(0.0, t), Vector2(15.4, t)]:
			_block(corner + spot, Vector2.ONE, tone)
	for step: int in 9:
		var t: float = float(step - 4) * 1.1
		_block(middle + Vector2(t, t), Vector2(2.0, 2.0), tone)
		_block(middle + Vector2(t, -t), Vector2(2.0, 2.0), tone)


## The stones the smith wants broken, once he has the bit.
func _draw_hard(slip: JobSlip) -> void:
	if sim.board.edge == 0 or slip.is_done():
		return
	var wanted: int = JobTable.HARD[slip.layer - 1]
	for y: int in range(sim.cell.y - 6, sim.cell.y + 8):
		for x: int in range(sim.cell.x - 9, sim.cell.x + 10):
			if sim.world.tile(x, y) == wanted:
				var middle: Vector2 = _middle(Vector2i(x, y))
				for step: int in 5:
					var t: float = float(step - 2) * 1.2
					_block(middle + Vector2(t, t), Vector2.ONE, Color(CHALK, 0.8))
					_block(middle + Vector2(t, -t), Vector2.ONE, Color(CHALK, 0.8))


## A picture on the floor, at is the middle of its lower edge.
func _stand(picture: Texture2D, at: Vector2, tint: Color) -> void:
	var wide: Vector2 = picture.get_size() * ART
	var corner: Vector2 = ((at - Vector2(wide.x * 0.5, wide.y)) / ART).round() * ART
	draw_texture_rect(picture, Rect2(corner, wide), false, tint)


## A block of art pixels, on their grid.
func _block(at: Vector2, block: Vector2, color: Color) -> void:
	draw_rect(Rect2((at / ART).round() * ART, block * ART), color)
