class_name MenuWorld
extends Control
## The menu background: a real mine, dug live by the bot, with the cable trailing behind
## it. Purely for show. Stands still when reduced motion is on.

const SEED: int = 20261
const WARM_UP_TICKS: int = 4800
## After that at most this many more, until he is back at the winch with his ore.
const HOME_TICKS: int = 3000
const ZOOM: float = 5.25
## Columns at the sides of the mine that the menu keeps out of the picture.
const WALL_TILES: int = 4

## Seconds in the yard before the camera has arrived at the miner, and of them on the way.
const RIDE: float = 9.0
const RIDE_DOWN: float = 4.0
## Where he hangs until then, and the ticks he has to get there.
const HANG_ROW: int = 2
const HANG_TICKS: int = 400
## Hours of the yard per second: a day of it takes five minutes.
const DAY_SPEED: float = 1.0 / 60.0

## The mine goes on where it was when the player comes back to the menu: digging a new one
## ahead takes a second.
static var _kept: MineSim
static var _next_seed: int = SEED

var sim: MineSim

var _view: MineView
var _bot: MineBot = MineBot.new()
var _ticker: FixedTick = FixedTick.new(Loadout.TICKS_PER_SECOND)
## The mine after this one is dug in the background.
var _spare: MineSim
var _spare_task: int = -1
## Planning a trip takes the bot up to 140 ms, so it thinks in the background whenever it may
## have to plan. The mine stands still until it knows.
var _thought: int = -1
var _riding: float = RIDE


func _ready() -> void:
	var warm_up: int = -1
	if _kept == null:
		warm_up = WorkerThreadPool.add_task(_dig_ahead)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_view = MineView.new()
	add_child(_view)
	_view.zoom = ZOOM
	_view.focus_offset = Vector2(-4.0, 1.0)
	_view.sky_tiles = 2.2
	_view.actors.show_gauges = false
	_add_shade(Vector2(0.0, 0.5), Vector2(0.62, 0.5), 0.9)
	_add_shade(Vector2(0.5, 1.0), Vector2(0.5, 0.72), 0.75)
	if warm_up >= 0:
		WorkerThreadPool.wait_for_task_completion(warm_up)
	sim = _kept
	if Juice.reduced_motion:
		_riding = 0.0
	_view.bind(sim, Profile.from_dict(Loose.dict(Save.data.get("mine"))))
	_view.surface.drift = DAY_SPEED
	_spare_task = WorkerThreadPool.add_task(_dig_spare)


func _exit_tree() -> void:
	var began: int = Time.get_ticks_usec()
	_finish_thought()
	if _spare_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_spare_task)
		_spare_task = -1
	FrameWatch.span("menu waits", began)


func _process(delta: float) -> void:
	# While the screen fades nothing new is begun that the change of scene would wait for.
	if not Juice.reduced_motion and not _is_thinking() and not SceneRouter.is_transitioning:
		for tick: int in 0 if _waits() else _ticker.advance(delta):
			if _is_thinking():
				break
			_step()
		if sim.state != MineSim.State.PLAYING or sim.empty_dives >= Career.GIVE_UP_DIVES:
			_new_mine()
	_view.alpha = _ticker.alpha()
	# An ultrawide screen comes a little closer, so the side walls of the mine stay out of the
	# picture instead of standing at its edges like bars.
	_view.zoom = maxf(ZOOM, size.x / (float(MineWorld.WIDTH - WALL_TILES) * MineView.CELL))
	# Keeps the miner in the free right part of the screen at every aspect ratio.
	_view.focus_offset.x = -size.x / (MineView.CELL * _view.zoom) * 0.2
	_ride(delta)
	_view.update_view(delta, size)


## He hangs in the mouth of the shaft for the first look, and goes down when the camera does.
func _waits() -> bool:
	return _riding > RIDE_DOWN and sim.cell.y <= HANG_ROW and sim.move_left == 0


## The first look goes to the headframe in the evening, then down the shaft with the miner.
func _ride(delta: float) -> void:
	if _riding <= 0.0:
		return
	_riding = maxf(_riding - minf(delta, 0.05), 0.0)
	var share: float = ease(clampf(_riding / RIDE_DOWN, 0.0, 1.0), -2.2)
	_view.sky_tiles = lerpf(2.2, 8.0, share)
	_view.focus_offset.y = lerpf(1.0, -float(sim.cell.y) - 3.0, share)


static func _dig_ahead() -> void:
	var mine: MineSim = MineSim.new(_next_seed, UpgradeTable.DAILY_LEVELS)
	_next_seed += 1
	var bot: MineBot = MineBot.new()
	for tick: int in WARM_UP_TICKS + HOME_TICKS:
		var home: bool = mine.cell.y < 0
		if mine.state != MineSim.State.PLAYING or (tick > WARM_UP_TICKS and home):
			break
		bot.decide(mine)
		mine.step(bot.move, bot.reel, bot.piton, bot.dynamite)
	# For the first look he hangs in the mouth of the shaft, on the cable from the wheel.
	for tick: int in HANG_TICKS:
		if mine.cell.y >= HANG_ROW and mine.move_left == 0:
			break
		var way: Vector2i = Vector2i.DOWN if mine.cell.y < HANG_ROW else Vector2i.ZERO
		if mine.cell.y < 0 and mine.cell.x != MineWorld.SHAFT_X:
			way = Vector2i(signi(MineWorld.SHAFT_X - mine.cell.x), 0)
		mine.step(way, false, false, false)
	_kept = mine


func _dig_spare() -> void:
	_spare = MineSim.new(_next_seed, UpgradeTable.DAILY_LEVELS)
	_next_seed += 1


func _new_mine() -> void:
	_finish_thought()
	WorkerThreadPool.wait_for_task_completion(_spare_task)
	sim = _spare
	_kept = sim
	_bot = MineBot.new()
	_view.bind(sim)
	_spare_task = WorkerThreadPool.add_task(_dig_spare)


func _is_thinking() -> bool:
	return _thought >= 0 and not WorkerThreadPool.is_task_completed(_thought)


func _finish_thought() -> bool:
	if _thought < 0:
		return false
	WorkerThreadPool.wait_for_task_completion(_thought)
	_thought = -1
	return true


func _step() -> void:
	if not _finish_thought():
		_bot.decide(sim)
	sim.step(_bot.move, _bot.reel, _bot.piton, _bot.dynamite)
	for event: Vector4i in sim.events:
		var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * MineView.CELL
		match event.x:
			MineSim.Ev.DIG_HIT:
				_view.fx.burst(center, TileAtlas.dust_color(event.w), 3, 45.0, 0.9, 0.4)
				_view.actors.bite()
			MineSim.Ev.BREAK:
				_view.fx.burst(center, TileAtlas.dust_color(event.w), 12, 65.0, 1.0, 0.6)
				_view.actors.bite()
			MineSim.Ev.ORE:
				_view.fx.burst(
					center, TileAtlas.ore_color(event.w).lightened(0.3), 10, 80.0, -0.1, 0.8
				)
	if sim.move_left <= 1:
		_thought = WorkerThreadPool.add_task(_bot.decide.bind(sim))


## A soft dark band so the menu text stays readable over the mine.
func _add_shade(from: Vector2, to: Vector2, strength: float) -> void:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(Palette.BACKGROUND_DEEP, strength))
	gradient.set_color(1, Color(Palette.BACKGROUND_DEEP, 0.0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = from
	texture.fill_to = to
	texture.width = 64
	texture.height = 64
	var shade: TextureRect = TextureRect.new()
	shade.texture = texture
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
