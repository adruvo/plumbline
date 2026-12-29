class_name MineFeedback
extends RefCounted
## Turns sim events into what the player feels: particles, sounds, hit-stop,
## floating numbers, banners and one-time tips. Changes nothing in the sim.

## Beside the headframe, where nothing stands behind the number.
const SOLD_SIDE: float = 35.0
## Tiles from the right wall that warnings keep free.
const SAY_EDGE: float = 4.6
const CELL: float = 16.0
## Milliseconds between two of the blows that stop the time.
const STILL_REST: int = 20000
## A blast this near, in tiles, stops the time for a moment.
const NEAR_BLAST: float = 6.0
const LAYER_COLORS: Array[Color] = [
	Color("d9a066"), Color("7fd0c8"), Color("ff8a3c"), Color("9db4ff"), Color("ff9aa0")
]

var sim: MineSim
var view: MineView
var hud: GameHud
var tree: SceneTree
## All that is said goes through it.
var voice: MineVoice
## 0..1 white flash over the world, read and faded by the game.
var flash: float = 0.0
var flash_color: Color = Color.WHITE
## Ore dug in this descent, for stats.
var ore_dug: int = 0
## Says the rule of a place again when he keeps failing at it.
var place: PlaceRule = PlaceRule.new()

var _last_clang_tick: int = -100
var _still_until: int = 0
## A layer that has not said its name yet.
var _owed: int = 0
var _cable: CableFeedback = CableFeedback.new()
var _deep: DeepFeedback = DeepFeedback.new()
var _rig: RigFeedback = RigFeedback.new()


func handle(event: Vector4i) -> void:
	if _cable.handle(event, self) or _rig.handle(event, self):
		return
	var at: Vector2i = Vector2i(event.y, event.z)
	var center: Vector2 = (Vector2(at) + Vector2(0.5, 0.5)) * CELL
	match event.x:
		MineSim.Ev.DIG_HIT:
			_on_dig_hit(at, center, event.w)
		MineSim.Ev.DIG_BLOCKED:
			_on_blocked(center, event.w)
		MineSim.Ev.BREAK:
			_on_break(center, event.w)
			_break_apart(center, event.w)
			if center.distance_to(miner_center()) < CELL * 1.6:
				view.actors.bite()
		MineSim.Ev.ORE:
			_on_ore(center, event.w)
		MineSim.Ev.BAG_FULL:
			Audio.play_sfx(&"bag_full")
			say(center, "GAME_BAG_FULL", Palette.gold())
			voice.tip("TIP_BAG")
		MineSim.Ev.STEP:
			if _owed > 0:
				_on_layer(_owed)
			view.fx.burst(
				center + Vector2(0.0, 7.0), Color(0.5, 0.42, 0.36, 0.5), 2, 14.0, -0.1, 0.4
			)
		MineSim.Ev.TAUT:
			Audio.play_sfx(&"taut")
			view.actors.taut_flash = 1.0
			view.actors.pluck(1.0)
			_say_taut(center)
			voice.tip("TIP_CABLE")
		MineSim.Ev.REEL:
			if sim.rope.corner_count() >= 3:
				voice.tip("TIP_CORNER")
			elif sim.gear.pitons > 0 and sim.rope.corner_count() >= 2:
				voice.tip("TIP_PITON", &"action_secondary")
		MineSim.Ev.PITON_SET:
			Audio.play_sfx(&"piton")
			view.fx.burst(center, Color("ffe38a"), 10, 60.0, 0.4, 0.35)
			_rig.on_piton(self)
		MineSim.Ev.PITON_TAKEN:
			Audio.play_sfx_pitched(&"piton", 1.4, -6.0)
		MineSim.Ev.BOMB_SET:
			Audio.play_sfx(&"fuse")
		MineSim.Ev.BOOM:
			_on_boom(center)
		MineSim.Ev.WOBBLE:
			Audio.play_sfx(&"wobble")
			view.fx.burst(center + Vector2(0.0, 8.0), Color("b0a899"), 8, 20.0, 1.0, 0.6)
			voice.tip("TIP_BOULDER")
		MineSim.Ev.ROCK_START:
			view.fx.burst(center, Color("918a80"), 5, 25.0, 1.0, 0.5)
		MineSim.Ev.ROCK_LAND:
			Audio.play_sfx(&"rock_land", 0.08)
			view.debris.shatter(
				center + Vector2(0.0, 7.0), Tiles.BOULDER, 9, Vector2.ZERO, 5.0, 70.0
			)
			view.debris.dust(
				center + Vector2(0.0, 7.0), 12, MineActors.DUST, Vector2.UP * 12.0, 9.0
			)
		MineSim.Ev.ROCK_HIT:
			Audio.play_sfx(&"hurt")
			view.actors.hurt_left = MineActors.HURT_SECONDS
			hold_still(0.07)
			light_up(Palette.negative(), 0.5)
			view.fx.burst(center, Palette.negative(), 14, 80.0, 0.5, 0.5)
		MineSim.Ev.CUT:
			_on_cut(center)
		MineSim.Ev.SHEATH:
			Audio.play_sfx(&"sheath")
			view.fx.burst(center, Color("ffe38a"), 18, 90.0, 0.3, 0.4)
			say(center, "GAME_SHEATH", Palette.ACCENT_BRIGHT)
		MineSim.Ev.STRANDED:
			say(center + Vector2(0.0, 12.0), "GAME_STRANDED", Palette.gold())
		MineSim.Ev.GAS:
			Audio.play_sfx(&"gas")
			view.fx.burst(center, Color("b8d94a"), 26, 60.0, -0.15, 1.2)
			voice.tip("TIP_GAS")
		MineSim.Ev.SOLD:
			_on_sold(center, event.w)
		MineSim.Ev.RELIC:
			Audio.play_sfx(&"relic")
			view.fx.burst(center, Palette.ACCENT_BRIGHT, 40, 110.0, -0.2, 1.0)
			light_up(Palette.ACCENT_BRIGHT, 0.35)
		MineSim.Ev.PICKUP:
			Audio.play_sfx_pitched(&"ore", 0.8, -4.0)
			rise(center - Vector2(0.0, 10.0), "+%d" % event.w, Palette.gold())
			hud.punch_bag()
		MineSim.Ev.BLACKOUT:
			Audio.play_sfx(&"blackout")
			voice.go_dark()
		MineSim.Ev.WIN:
			Audio.play_sfx(&"win")
			light_up(Color("ffb866"), 0.7)
			view.fx.burst(center, Color("ff8a3c"), 60, 130.0, -0.3, 1.4)
		MineSim.Ev.LAYER:
			_on_layer(event.w)
		MineSim.Ev.CABLE_BACK:
			Audio.play_sfx(&"sheath")
			say(center, "GAME_NEW_CABLE", MineActors.ROPE_SLACK)
		_:
			_deep.handle(event, self)


## Somebody looks into the chamber for the first time.
func see_the_heart() -> void:
	view.living.beat = 1.0
	Audio.play_sfx(&"heartbeat")
	Audio.play_sfx(&"arrival")
	var heart: int = MineHeart.kind(sim)
	var name_of_it: String = tree.root.tr(HeartTable.name_key(heart))
	voice.banner(
		name_of_it, tree.root.tr("GAME_CHAMBER"), HeartTable.COLORS[heart], MineVoice.Rank.RULE
	)
	# Said every time: with seven hearts nobody has to keep it in mind.
	voice.rule(tree.root.tr(sim.journey.rule_key(sim)))
	view.moments.wave(view.heart_room.heart_spot(), LivingView.HEART, 1.6, 2.0)


func miner_center() -> Vector2:
	return (Vector2(sim.cell) + Vector2(0.5, 0.5)) * CELL


## One of the rare blows that stop the time for a moment, with a long rest after each. The picture
## itself never moves: the owner wants no shake at all.
func hold_still(seconds: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now < _still_until:
		return
	_still_until = now + STILL_REST
	HitStop.trigger(tree, seconds)


func hurt(center: Vector2, color: Color) -> void:
	Audio.play_sfx(&"hurt")
	view.actors.hurt_left = MineActors.HURT_SECONDS
	light_up(color, 0.35)
	view.fx.burst(center, color, 12, 70.0, 0.1, 0.5)


func near_sound(sound: StringName, center: Vector2, pitch: float, volume_db: float) -> void:
	var distance: float = center.distance_to((Vector2(sim.cell) + Vector2(0.5, 0.5)) * CELL) / CELL
	if distance < 11.0:
		Audio.play_sfx_pitched(sound, pitch, volume_db - distance * 1.6)


static func dig_sound(kind: int) -> StringName:
	return RockSounds.DIG.get(kind, &"dig_soft")


func _on_break(center: Vector2, kind: int) -> void:
	var color: Color = MineDebris.color_at(sim, kind, center)
	var sound: StringName = dig_sound(kind)
	var crash: StringName = RockSounds.BREAK.get(sound, &"break")
	Audio.play_sfx(crash, 0.14)
	view.fx.pop(center, color, true)
	match sound:
		&"dig_shale":
			# Flat chips that fly far and drop.
			view.fx.burst(center, color, 6, 95.0, 1.2, 0.5)
			view.fx.burst(center, color.darkened(0.3), 3, 40.0, 1.0, 0.7)
		&"dig_iron":
			view.fx.burst(center, color, 5, 70.0, 1.3, 0.6)
			view.fx.burst(center, Color("ffe9b0"), 7, 130.0, 0.5, 0.25)
		&"dig_glass":
			view.fx.burst(center, color, 8, 110.0, 0.8, 0.45)
			view.fx.burst(center, Color(1.0, 1.0, 1.0, 0.8), 5, 120.0, 0.5, 0.3)
		&"dig_basalt":
			view.fx.burst(center, color, 5, 60.0, 1.3, 0.7)
			view.fx.burst(center, Color("ff8a3c"), 5, 45.0, -0.5, 0.9)
		_:
			view.fx.burst(center, color, 5, 70.0, 1.0, 0.7)


## A number that rises from a place in the mine, but never across the miner.
func rise(at: Vector2, text: String, color: Color) -> void:
	voice.number(_beside_miner(at), text, color)


func _beside_miner(at: Vector2) -> Vector2:
	var miner: Vector2 = miner_center()
	if absf(at.x - miner.x) < CELL * 2.0 and absf(at.y - miner.y) < CELL * 1.55:
		at.y = miner.y - CELL * 1.55
	return at


## A word over a place in the mine. text stands for the words of the key when they need a number.
func say(at: Vector2, key: String, color: Color, text: String = "") -> void:
	voice.word(_place_of_words(at), key, color, text)


## Why what he pressed does not work.
func reply(at: Vector2, key: String, color: Color) -> void:
	voice.answer(_place_of_words(at), key, color)


## At the right wall the words move left, out from under the goal panel.
func _place_of_words(at: Vector2) -> Vector2:
	var x: float = minf(at.x, (float(MineWorld.WIDTH) - SAY_EDGE) * MineView.CELL)
	return _beside_miner(Vector2(x, at.y - 12.0))


## Money that was made without him.
func say_amount(text: String) -> void:
	rise(miner_center() - Vector2(0.0, 20.0), text, Palette.gold())
	hud.punch_money()


func light_up(color: Color, amount: float) -> void:
	if Juice.fewer_flashes:
		amount *= 0.15
	elif Juice.reduced_motion:
		amount *= 0.3
	flash = maxf(flash, amount)
	flash_color = color


## The tile falls to pieces, dust rolls out of the hole and the cable feels the blow.
func _break_apart(center: Vector2, kind: int) -> void:
	var way: Vector2 = (
		Vector2(sim.facing) if center.distance_to(miner_center()) < CELL * 1.6 else Vector2.ZERO
	)
	view.debris.shatter(center, kind, 9, way, 6.0, 78.0)
	view.debris.dust(
		center,
		4,
		Color(MineDebris.color_at(sim, kind, center).lerp(MineActors.DUST, 0.5), 0.6),
		-way * 34.0,
		6.0
	)
	view.actors.pluck(0.35)


func _on_dig_hit(at: Vector2i, center: Vector2, kind: int) -> void:
	var face: Vector2 = center - Vector2(sim.facing) * 7.0
	var color: Color = MineDebris.color_at(sim, kind, center)
	view.fx.burst(face, color, 4, 48.0, 0.9, 0.45)
	view.fx.pop(face, color, false)
	view.debris.shatter(face, kind, 2, Vector2(sim.facing), 3.0, 62.0)
	if dig_sound(kind) != &"dig_soft" and dig_sound(kind) != &"dig_flesh":
		view.debris.sparks(face, 3, Vector2(sim.facing), Color("ffd98a"))
	var health: float = sim.tile_health(at.x, at.y)
	var pitch: float = (0.85 + (1.0 - health) * 0.45) * randf_range(0.94, 1.06)
	Audio.play_sfx_pitched(dig_sound(kind), pitch, -4.0)
	if Tiles.is_hot(kind):
		view.fx.burst(face, Color("ffb35c"), 4, 60.0, -0.4, 0.6)
	view.actors.bite()
	if kind == Tiles.SEAL:
		voice.tip("TIP_SEAL")
	elif kind == Tiles.GATE:
		voice.tip("TIP_GATE")
	elif kind == Tiles.LOCK:
		voice.tip("TIP_LOCK")


func _on_blocked(center: Vector2, kind: int) -> void:
	if sim.ticks - _last_clang_tick < 14:
		return
	_last_clang_tick = sim.ticks
	Audio.play_sfx(&"clang", 0.05)
	view.debris.sparks(center - Vector2(sim.facing) * 7.5, 9, Vector2(sim.facing), Color("ffe38a"))
	view.actors.bite()
	if kind == Tiles.SKIN:
		voice.tip("TIP_SKIN" if sim.gear.fork > 0.0 else "TIP_SKIN_CLOSED", MinerHands.STRIKE)
	elif kind != Tiles.BEDROCK:
		voice.tip("TIP_HARD")


func _on_ore(center: Vector2, ore: int) -> void:
	ore_dug += 1
	var color: Color = TileAtlas.ore_color(ore)
	Audio.play_sfx_pitched(&"ore", MineSounds.streak_pitch(sim.ore_streak))
	view.fx.burst(center, color.lightened(0.3), 12, 85.0, -0.15, 0.8)
	view.fx.seek(center, color.lightened(0.15), 3 + mini(sim.ore_streak, 4))
	var value: int = roundi(float(Tiles.ORE_VALUE[ore]) * sim.gear.value_multiplier)
	rise(center - Vector2(0.0, 8.0), "+%d" % value, color.lightened(0.35))
	hud.punch_bag()
	voice.tip("TIP_ORE", &"action_primary")


func _on_boom(center: Vector2) -> void:
	Audio.play_sfx(&"boom")
	if miner_center().distance_to(center) < CELL * NEAR_BLAST:
		hold_still(0.07)
	light_up(Color("ffd9a8"), 0.6)
	view.fx.burst(center, Color("ff8a3c"), 50, 170.0, 0.2, 0.6)
	view.fx.burst(center, Color("55524e"), 24, 110.0, 1.0, 1.0)
	view.debris.shatter(center, Tiles.BOULDER, 14, Vector2.ZERO, 12.0, 150.0)
	view.debris.dust(center, 12, Color(0.4, 0.34, 0.3, 0.85), Vector2.UP * 22.0, 18.0)
	view.debris.sparks(center, 16, Vector2.ZERO, Color("ffb35c"))
	view.actors.pluck(1.0)
	view.fx.burst(center, Color("f4e9d8"), 14, 60.0, -0.4, 1.3)


func _on_cut(center: Vector2) -> void:
	Audio.play_sfx(&"cut")
	hold_still(0.08)
	light_up(Palette.negative(), 0.45)
	view.fx.burst(center, MineActors.ROPE_SLACK, 24, 100.0, 0.6, 0.7)
	voice.banner(tree.root.tr("GAME_CUT"), "", Palette.negative())
	voice.tip("TIP_CUT" if sim.stump == null else "TIP_CUT_SPLICE")


func _on_sold(center: Vector2, value: int) -> void:
	Audio.play_sfx(&"sold")
	view.actors.cheer(0.9)
	var side: float = SOLD_SIDE if center.y < 0.0 else 0.0
	voice.number(center + Vector2(side, -18.0), "+%d" % value, Palette.gold())
	view.fx.burst(center, Palette.gold(), 22, 80.0, 0.7, 0.8)
	if Juice.reduced_motion or not view.sale.begin(sim, center, view.actors.carried, hud):
		hud.punch_money()


func _on_layer(layer: int) -> void:
	_owed = 0
	if layer < 2:
		return
	if PlaceRule.here(sim) >= 0:
		# In the middle of a place its own words count. The layer says its name behind it.
		_owed = layer
		return
	arrive(layer)
	if layer == 2:
		voice.tip("TIP_SHALE", &"action_primary")


## Says the name of a layer, or of what lies behind its hall.
func arrive(layer: int, title: String = "") -> void:
	Audio.play_sfx(&"layer")
	_banner("GAME_LAYER_%d" % layer if title.is_empty() else title, "GAME_LAYER_REACHED", layer)


func _banner(title: String, sub: String, layer: int) -> void:
	var color: Color = LAYER_COLORS[clampi(layer - 1, 0, LAYER_COLORS.size() - 1)]
	var about: String = tree.root.tr(sub).format({"layer": layer})
	voice.banner(tree.root.tr(title), about, color, MineVoice.Rank.RULE)
	view.moments.arrive(color)
	light_up(color, 0.15)


## Close over the heart he is told how much is missing, and what helps.
func _say_taut(center: Vector2) -> void:
	var missing: int = MineHeart.missing(sim)
	if missing <= 0:
		say(center, "GAME_TAUT", MineActors.ROPE_TAUT)
		return
	var words: String = tree.root.tr("GAME_HEART_SHORT").format({"count": missing})
	say(center, "GAME_HEART_SHORT", MineActors.ROPE_TAUT, words)
