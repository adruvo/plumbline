class_name MenuWorld
extends Control
## The menu background: a real mine, dug live by the bot, with the cable trailing behind
## it. Purely for show. Stands still when reduced motion is on.

const SEED: int = 20261
const WARM_UP_TICKS: int = 5200
const ZOOM: float = 5.25

var sim: MineSim

var _view: MineView
var _bot: MineBot = MineBot.new()
var _ticker: FixedTick = FixedTick.new(Loadout.TICKS_PER_SECOND)
var _next_seed: int = SEED


func _ready() -> void:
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
	_new_mine(WARM_UP_TICKS)


func _process(delta: float) -> void:
	if not Juice.reduced_motion:
		for tick: int in _ticker.advance(delta):
			_step()
		if sim.state != MineSim.State.PLAYING or sim.empty_dives >= Career.GIVE_UP_DIVES:
			_new_mine(0)
	_view.alpha = _ticker.alpha()
	# Keeps the miner in the free right part of the screen at every aspect ratio.
	_view.focus_offset.x = -size.x / (MineView.CELL * ZOOM) * 0.2
	_view.update_view(delta, size)


func _new_mine(warm_up: int) -> void:
	sim = MineSim.new(_next_seed, UpgradeTable.DAILY_LEVELS)
	_next_seed += 1
	_bot = MineBot.new()
	for tick: int in warm_up:
		if sim.state != MineSim.State.PLAYING:
			break
		_bot.decide(sim)
		sim.step(_bot.move, _bot.reel, _bot.piton, _bot.dynamite)
	_view.bind(sim)


func _step() -> void:
	_bot.decide(sim)
	sim.step(_bot.move, _bot.reel, _bot.piton, _bot.dynamite)
	for event: Vector4i in sim.events:
		var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * MineView.CELL
		match event.x:
			MineSim.Ev.DIG_HIT:
				_view.fx.burst(center, TileAtlas.dust_color(event.w), 3, 45.0, 0.9, 0.4)
				_view.actors.dig_shake = 1.0
			MineSim.Ev.BREAK:
				_view.fx.burst(center, TileAtlas.dust_color(event.w), 12, 65.0, 1.0, 0.6)
				_view.actors.dig_shake = 0.0
			MineSim.Ev.ORE:
				_view.fx.burst(
					center, TileAtlas.ore_color(event.w).lightened(0.3), 10, 80.0, -0.1, 0.8
				)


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
