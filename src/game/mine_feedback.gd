class_name MineFeedback
extends RefCounted
## Turns sim events into what the player feels: particles, sounds, shake, hit-stop,
## floating numbers, banners and one-time tips. Changes nothing in the sim.

const CELL: float = 16.0
const HARD_KINDS: PackedInt32Array = [
	Tiles.STONE, Tiles.HARDROCK, Tiles.BEDROCK, Tiles.BOULDER, Tiles.SEAL, Tiles.EMBER
]
const LAYER_COLORS: Array[Color] = [Color("d9a066"), Color("7fd0c8"), Color("ff8a3c")]

var sim: MineSim
var view: MineView
var hud: GameHud
var shake: ScreenShake
var tree: SceneTree
## Called with a tip id and the action whose key the tip names ("" for none).
var tip: Callable
## 0..1 white flash over the world, read and faded by the game.
var flash: float = 0.0
var flash_color: Color = Color.WHITE
## Ore dug in this descent, for stats.
var ore_dug: int = 0

var _last_clang_tick: int = -100


func handle(event: Vector4i) -> void:
	var at: Vector2i = Vector2i(event.y, event.z)
	var center: Vector2 = (Vector2(at) + Vector2(0.5, 0.5)) * CELL
	match event.x:
		MineSim.Ev.DIG_HIT:
			_on_dig_hit(at, center, event.w)
		MineSim.Ev.DIG_BLOCKED:
			_on_blocked(center, event.w)
		MineSim.Ev.BREAK:
			view.fx.burst(center, TileAtlas.dust_color(event.w), 16, 70.0, 1.0, 0.7)
			Audio.play_sfx(&"break", 0.12)
			shake.add_trauma(0.1)
		MineSim.Ev.ORE:
			_on_ore(center, event.w)
		MineSim.Ev.BAG_FULL:
			Audio.play_sfx(&"bag_full")
			_say(center, "GAME_BAG_FULL", Palette.gold())
			tip.call("TIP_BAG", &"")
		MineSim.Ev.STEP:
			view.fx.burst(
				center + Vector2(0.0, 7.0), Color(0.5, 0.42, 0.36, 0.5), 2, 14.0, -0.1, 0.4
			)
		MineSim.Ev.TAUT:
			Audio.play_sfx(&"taut")
			view.actors.taut_flash = 1.0
			shake.add_trauma(0.12)
			_say(center, "GAME_TAUT", MineActors.ROPE_TAUT)
			tip.call("TIP_CABLE", &"")
		MineSim.Ev.REEL:
			if sim.rope.corner_count() >= 3:
				tip.call("TIP_CORNER", &"")
			elif sim.gear.pitons > 0 and sim.rope.corner_count() >= 2:
				tip.call("TIP_PITON", &"action_secondary")
		MineSim.Ev.PITON_SET:
			Audio.play_sfx(&"piton")
			view.fx.burst(center, Color("ffe38a"), 10, 60.0, 0.4, 0.35)
			shake.add_trauma(0.08)
		MineSim.Ev.PITON_TAKEN:
			Audio.play_sfx_pitched(&"piton", 1.4, -6.0)
		MineSim.Ev.BOMB_SET:
			Audio.play_sfx(&"fuse")
		MineSim.Ev.BOOM:
			_on_boom(center)
		MineSim.Ev.WOBBLE:
			Audio.play_sfx(&"wobble")
			view.fx.burst(center + Vector2(0.0, 8.0), Color("b0a899"), 8, 20.0, 1.0, 0.6)
			shake.add_trauma(0.14)
			tip.call("TIP_BOULDER", &"")
		MineSim.Ev.ROCK_START:
			view.fx.burst(center, Color("918a80"), 5, 25.0, 1.0, 0.5)
		MineSim.Ev.ROCK_LAND:
			Audio.play_sfx(&"rock_land", 0.08)
			view.fx.burst(center + Vector2(0.0, 8.0), Color("b0a899"), 18, 75.0, 0.6, 0.6)
			shake.add_trauma(0.32)
		MineSim.Ev.ROCK_HIT:
			Audio.play_sfx(&"hurt")
			shake.add_trauma(0.6)
			HitStop.trigger(tree, 0.07)
			_flash(Palette.negative(), 0.5)
			view.fx.burst(center, Palette.negative(), 14, 80.0, 0.5, 0.5)
		MineSim.Ev.CUT:
			_on_cut(center)
		MineSim.Ev.SHEATH:
			Audio.play_sfx(&"sheath")
			view.fx.burst(center, Color("ffe38a"), 18, 90.0, 0.3, 0.4)
			shake.add_trauma(0.3)
			_say(center, "GAME_SHEATH", Palette.ACCENT_BRIGHT)
		MineSim.Ev.STRANDED:
			_say(center + Vector2(0.0, 12.0), "GAME_STRANDED", Palette.gold())
		MineSim.Ev.GAS:
			Audio.play_sfx(&"gas")
			view.fx.burst(center, Color("b8d94a"), 26, 60.0, -0.15, 1.2)
			tip.call("TIP_GAS", &"")
		MineSim.Ev.SOLD:
			_on_sold(center, event.w)
		MineSim.Ev.RELIC:
			Audio.play_sfx(&"relic")
			view.fx.burst(center, Palette.ACCENT_BRIGHT, 40, 110.0, -0.2, 1.0)
			_flash(Palette.ACCENT_BRIGHT, 0.35)
		MineSim.Ev.PICKUP:
			Audio.play_sfx_pitched(&"ore", 0.8, -4.0)
			view.fx.float_text(center - Vector2(0.0, 10.0), "+%d" % event.w, Palette.gold())
			hud.punch_bag()
		MineSim.Ev.BLACKOUT:
			Audio.play_sfx(&"blackout")
		MineSim.Ev.WIN:
			Audio.play_sfx(&"win")
			_flash(Color("ffb866"), 0.7)
			shake.add_trauma(0.5)
			view.fx.burst(center, Color("ff8a3c"), 60, 130.0, -0.3, 1.4)
		MineSim.Ev.LAYER:
			_on_layer(event.w)
		MineSim.Ev.CABLE_BACK:
			Audio.play_sfx(&"sheath")
			_say(center, "GAME_NEW_CABLE", MineActors.ROPE_SLACK)


func _say(at: Vector2, key: String, color: Color) -> void:
	view.fx.float_text(at - Vector2(0.0, 12.0), tree.root.tr(key), color)


func _flash(color: Color, amount: float) -> void:
	if Juice.reduced_motion:
		amount *= 0.3
	flash = maxf(flash, amount)
	flash_color = color


func _on_dig_hit(at: Vector2i, center: Vector2, kind: int) -> void:
	var face: Vector2 = center - Vector2(sim.facing) * 7.0
	view.fx.burst(face, TileAtlas.dust_color(kind), 4, 48.0, 0.9, 0.45)
	var health: float = sim.tile_health(at.x, at.y)
	var sound: StringName = (
		&"dig_hard" if HARD_KINDS.has(kind) or Tiles.ore_index(kind) >= 0 else &"dig_soft"
	)
	Audio.play_sfx_pitched(sound, 0.85 + (1.0 - health) * 0.45, -4.0)
	view.actors.dig_shake = 1.0
	shake.add_trauma(0.035)
	if kind == Tiles.SEAL:
		tip.call("TIP_SEAL", &"")


func _on_blocked(center: Vector2, kind: int) -> void:
	if sim.ticks - _last_clang_tick < 14:
		return
	_last_clang_tick = sim.ticks
	Audio.play_sfx(&"clang", 0.05)
	view.fx.burst(center - Vector2(sim.facing) * 7.0, Color("ffe38a"), 6, 70.0, 0.5, 0.25)
	view.actors.dig_shake = 1.0
	shake.add_trauma(0.06)
	if kind != Tiles.BEDROCK:
		tip.call("TIP_HARD", &"")


func _on_ore(center: Vector2, ore: int) -> void:
	ore_dug += 1
	var color: Color = TileAtlas.ore_color(ore)
	Audio.play_sfx_pitched(&"ore", MineSounds.streak_pitch(sim.ore_streak))
	view.fx.burst(center, color.lightened(0.3), 12, 85.0, -0.15, 0.8)
	var value: int = roundi(float(Tiles.ORE_VALUE[ore]) * sim.gear.value_multiplier)
	view.fx.float_text(center - Vector2(0.0, 8.0), "+%d" % value, color.lightened(0.35))
	hud.punch_bag()
	shake.add_trauma(0.05 + 0.02 * float(mini(sim.ore_streak, 6)))
	if sim.ore_streak >= 3:
		HitStop.trigger(tree, 0.025, 0.2)
	tip.call("TIP_ORE", &"")


func _on_boom(center: Vector2) -> void:
	Audio.play_sfx(&"boom")
	shake.add_trauma(0.8)
	HitStop.trigger(tree, 0.07)
	_flash(Color("ffd9a8"), 0.6)
	view.fx.burst(center, Color("ff8a3c"), 50, 170.0, 0.2, 0.6)
	view.fx.burst(center, Color("55524e"), 40, 110.0, 1.0, 1.0)
	view.fx.burst(center, Color("f4e9d8"), 14, 60.0, -0.4, 1.3)


func _on_cut(center: Vector2) -> void:
	Audio.play_sfx(&"cut")
	shake.add_trauma(0.65)
	HitStop.trigger(tree, 0.08)
	_flash(Palette.negative(), 0.45)
	view.fx.burst(center, MineActors.ROPE_SLACK, 24, 100.0, 0.6, 0.7)
	hud.show_banner(tree.root.tr("GAME_CUT"), "", Palette.negative())
	tip.call("TIP_CUT", &"")


func _on_sold(center: Vector2, value: int) -> void:
	Audio.play_sfx(&"sold")
	view.fx.float_text(center - Vector2(0.0, 14.0), "+%d" % value, Palette.gold())
	view.fx.burst(center, Palette.gold(), 22, 80.0, 0.7, 0.8)
	hud.punch_money()


func _on_layer(layer: int) -> void:
	if layer < 2:
		return
	Audio.play_sfx(&"layer")
	var color: Color = LAYER_COLORS[clampi(layer - 1, 0, 2)]
	hud.show_banner(
		tree.root.tr("GAME_LAYER_%d" % layer),
		tree.root.tr("GAME_LAYER_REACHED").format({"layer": layer}),
		color
	)
	_flash(color, 0.25)
	shake.add_trauma(0.25)
