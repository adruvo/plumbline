class_name MineFeedback
extends RefCounted
## Turns sim events into what the player feels: particles, sounds, shake, hit-stop,
## floating numbers, banners and one-time tips. Changes nothing in the sim.

## Tiles from the right wall that warnings keep free.
## Beside the headframe, where nothing stands behind the number.
const SOLD_SIDE: float = 35.0
const SAY_EDGE: float = 4.6
const CELL: float = 16.0
## How every rock sounds under the drill. What is missing sounds like soil.
const DIG_SOUNDS: Dictionary[int, StringName] = {
	Tiles.STONE: &"dig_hard",
	Tiles.BOULDER: &"dig_hard",
	Tiles.BEDROCK: &"dig_hard",
	Tiles.SEAL: &"dig_hard",
	Tiles.GATE: &"dig_hard",
	Tiles.COPPER: &"dig_hard",
	Tiles.SILVER: &"dig_hard",
	Tiles.SHALE: &"dig_shale",
	Tiles.GAS: &"dig_shale",
	Tiles.GOLD: &"dig_shale",
	Tiles.AZURITE: &"dig_shale",
	Tiles.HARDROCK: &"dig_glass",
	Tiles.OBSIDIAN: &"dig_glass",
	Tiles.CRYSTAL: &"dig_glass",
	Tiles.STARGLASS: &"dig_glass",
	Tiles.BASALT: &"dig_basalt",
	Tiles.HOTROCK: &"dig_basalt",
	Tiles.MAGMA: &"dig_basalt",
	Tiles.EMBER: &"dig_basalt",
	Tiles.OPAL: &"dig_basalt",
	Tiles.SUNSTONE: &"dig_glass",
	Tiles.FERRITE: &"dig_iron",
	Tiles.STEELROCK: &"dig_iron",
	Tiles.MAGNET: &"dig_iron",
	Tiles.LOCK: &"dig_iron",
	Tiles.STARIRON: &"dig_iron",
	Tiles.SPARK: &"dig_glass",
	Tiles.AURORITE: &"dig_glass",
	Tiles.BONE: &"dig_bone",
	Tiles.PEARL: &"dig_bone",
	Tiles.SINEW: &"dig_flesh",
	Tiles.MARROW: &"dig_flesh",
	Tiles.BUD: &"dig_flesh",
	Tiles.GLAND: &"dig_flesh",
	Tiles.CAUL: &"dig_flesh",
	Tiles.ICHOR: &"dig_flesh",
	Tiles.NEST: &"dig_nest",
	Tiles.TIMBER: &"dig_wood",
	Tiles.RELIC: &"dig_wood",
}
const BREAK_SOUNDS: Dictionary[StringName, StringName] = {
	&"dig_shale": &"break_shale",
	&"dig_glass": &"break_shale",
	&"dig_basalt": &"break_basalt",
	&"dig_wood": &"break_wood",
	&"dig_iron": &"break_iron",
	&"dig_bone": &"break_bone",
	&"dig_flesh": &"break_flesh",
	&"dig_nest": &"break_nest",
}
const LAYER_COLORS: Array[Color] = [
	Color("d9a066"), Color("7fd0c8"), Color("ff8a3c"), Color("9db4ff"), Color("ff9aa0")
]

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
var _kiln_shown: bool = false
var _living_shown: bool = false
var _vault_shown: bool = false


func handle(event: Vector4i) -> void:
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
			if not _kiln_shown and at.y > MineWorld.KILN_ROW and at.y < MineWorld.GATE_ROW:
				_kiln_shown = true
				_banner("GAME_KILN", "GAME_LAYER_REACHED", 3)
				tip.call("TIP_HEAT", &"")
			elif not _vault_shown and at.y > MineWorld.VAULT_ROW and at.y < MineWorld.LOCK_ROW:
				_vault_shown = true
				_banner("GAME_VAULT", "GAME_LAYER_REACHED", 4)
				tip.call("TIP_MAGNET", &"")
			elif not _living_shown and at.y > MineWorld.LIVING_ROW:
				_living_shown = true
				_banner("GAME_LIVING", "GAME_LAYER_REACHED", 5)
				tip.call("TIP_LIVING", &"")
		MineSim.Ev.TAUT:
			Audio.play_sfx(&"taut")
			view.actors.taut_flash = 1.0
			view.actors.pluck(1.0)
			view.push(Vector2(sim.facing) * -5.0)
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
			view.debris.shatter(
				center + Vector2(0.0, 7.0), Tiles.BOULDER, 6, Vector2.ZERO, 5.0, 70.0
			)
			view.debris.dust(center + Vector2(0.0, 7.0), 7, MineActors.DUST, Vector2.UP * 12.0, 9.0)
			view.push(Vector2(0.0, 6.0))
			shake.add_trauma(0.32)
		MineSim.Ev.ROCK_HIT:
			Audio.play_sfx(&"hurt")
			view.actors.hurt_left = MineActors.HURT_SECONDS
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
			_float(center - Vector2(0.0, 10.0), "+%d" % event.w, Palette.gold())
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
		_:
			_handle_deep(event.x, center, event.w)


## The events of the cable types, the set pieces and the Kiln.
func _handle_deep(kind: int, center: Vector2, value: int) -> void:
	match kind:
		MineSim.Ev.SAW:
			Audio.play_sfx_pitched(&"saw", randf_range(0.85, 1.2), -9.0)
			view.fx.burst(center, TileAtlas.dust_color(value), 3, 40.0, 0.8, 0.4)
			view.fx.burst(center, Color("ffe38a"), 2, 55.0, 0.6, 0.2)
		MineSim.Ev.SAWN:
			Audio.play_sfx(&"sawn", 0.06)
			_say(center, "GAME_SAWN", MineActors.cable_color(sim.cable))
			shake.add_trauma(0.16)
			tip.call("TIP_SAW", &"")
		MineSim.Ev.SPLICE:
			Audio.play_sfx(&"splice")
			_say(center, "GAME_SPLICED", MineActors.cable_color(sim.cable))
			view.fx.burst(center, MineActors.cable_color(sim.cable), 20, 70.0, 0.1, 0.6)
		MineSim.Ev.HEAT_WARN:
			Audio.play_sfx(&"heat")
			_say(center, "GAME_HOT_CABLE", MineActors.ROPE_HOT)
			tip.call("TIP_HEAT_HIGH", &"action_primary")
		MineSim.Ev.BURN:
			Audio.play_sfx(&"hiss")
			view.fx.burst(center, MineActors.ROPE_HOT, 26, 90.0, -0.2, 0.8)
		MineSim.Ev.LAVA:
			Audio.play_sfx(&"lava")
			view.fx.burst(center, Color("ff7a1e"), 34, 95.0, 0.9, 0.9)
			_flash(Color("ff8a3c"), 0.3)
			shake.add_trauma(0.4)
			tip.call("TIP_LAVA", &"")
		MineSim.Ev.HARDEN:
			view.fx.burst(center, Color("a89a8c"), 6, 22.0, -0.4, 0.8)
			Audio.play_sfx_pitched(&"hiss", 1.2, -16.0)
		MineSim.Ev.VENT_WARN:
			_near_sound(&"hiss", center, 0.7, -10.0)
		MineSim.Ev.VENT:
			_near_sound(&"vent", center, 1.0, -4.0)
			if center.distance_to(_miner_center()) < CELL * 7.0:
				tip.call("TIP_VENT", &"")
		MineSim.Ev.SCALD:
			Audio.play_sfx(&"hurt")
			view.actors.hurt_left = MineActors.HURT_SECONDS
			_flash(Color("ff8a3c"), 0.35)
			view.fx.burst(center, Color("e6eef2"), 10, 50.0, -0.4, 0.6)
			shake.add_trauma(0.22)
		MineSim.Ev.ITEM:
			Audio.play_sfx(&"item")
			_say(center, RoomTable.item_key(value), Palette.lamp())
			view.fx.burst(center, Palette.lamp(), 22, 75.0, -0.1, 0.8)
		MineSim.Ev.ROOM:
			Audio.play_sfx(&"room")
			hud.show_banner(
				tree.root.tr(RoomTable.name_key(value)),
				tree.root.tr(RoomTable.text_key(value)),
				Palette.lamp()
			)
		MineSim.Ev.STATION:
			Audio.play_sfx(&"station")
			view.fx.burst(center, Palette.lamp(), 50, 120.0, -0.2, 1.2)
			_float(center - Vector2(0.0, 24.0), "+%d" % value, Palette.gold())
			hud.punch_money()
			tip.call("TIP_STATION", &"open_shop")
		MineSim.Ev.RESCUE:
			Audio.play_sfx(&"relic")
			_flash(Palette.ACCENT_BRIGHT, 0.7)
			_say(center, "GAME_RESCUED", Palette.ACCENT_BRIGHT)
		MineSim.Ev.SHATTER:
			Audio.play_sfx(&"shatter", 0.08)
			view.fx.burst(center, Color("e3a5ff"), 18, 100.0, 0.5, 0.8)
		MineSim.Ev.RECOIL:
			Audio.play_sfx(&"recoil", 0.08)
		_:
			_handle_vault(kind, center, value)


## The Magnet Vault, the ways the cables fail and the rules of the harder shifts.
func _handle_vault(kind: int, center: Vector2, value: int) -> void:
	match kind:
		MineSim.Ev.PULSE_WARN:
			_near_sound(&"hum", center, 1.0, -8.0)
		MineSim.Ev.PULSE:
			_near_sound(&"pulse", center, 1.0, -4.0)
			if center.distance_to(_miner_center()) < CELL * 8.0:
				tip.call("TIP_PULSE", &"")
		MineSim.Ev.PULSE_HIT:
			_hurt(center, Color("ffb35c"))
		MineSim.Ev.SPARK:
			Audio.play_sfx(&"spark", 0.08)
			_hurt(_miner_center(), Color("7df9ff"))
			view.fx.burst(center, Color("7df9ff"), 14, 100.0, 0.1, 0.35)
			view.vault.shock = 1.0
			tip.call("TIP_SPARK", &"")
		MineSim.Ev.GRIPPED:
			Audio.play_sfx(&"grip")
			_say(center, "GAME_GRIPPED", Color("a99aff"))
			tip.call("TIP_GRIP", &"")
		MineSim.Ev.FRAY_WARN:
			Audio.play_sfx(&"fray")
			_say(center, "GAME_FRAYING", MineActors.cable_color(CableTable.HEMP))
			tip.call("TIP_FRAY", &"")
		MineSim.Ev.FRAYED:
			Audio.play_sfx(&"fray")
			view.fx.burst(center, MineActors.cable_color(CableTable.HEMP), 24, 70.0, 0.5, 0.8)
		MineSim.Ev.SPILL:
			Audio.play_sfx(&"spill")
			_say(center, "GAME_SPILLED", Palette.gold())
			view.fx.burst(center, Palette.gold(), 8 + value * 2, 110.0, 1.0, 0.7)
			shake.add_trauma(0.3)
			tip.call("TIP_SPILL", &"")
		MineSim.Ev.QUAKE_WARN:
			Audio.play_sfx(&"rumble")
			hud.show_banner(tree.root.tr("GAME_QUAKE"), "", Palette.lamp())
			shake.add_trauma(0.3)
		MineSim.Ev.QUAKE:
			Audio.play_sfx(&"boom")
			shake.add_trauma(0.95)
			for pebble: int in 8:
				var spot: Vector2 = _miner_center() + Vector2(randf_range(-110.0, 110.0), -60.0)
				view.fx.burst(spot, Color("918a80"), 4, 30.0, 1.4, 0.9)
		_:
			_handle_living(kind, center, value)


## The Living Rock and the heart on the cable.
func _handle_living(kind: int, center: Vector2, value: int) -> void:
	match kind:
		MineSim.Ev.BEAT:
			view.living.beat = 1.0
			Audio.play_sfx_pitched(&"heartbeat", 1.0, -4.0 if sim.carries_heart else -13.0)
			if sim.carries_heart:
				shake.add_trauma(0.2)
		MineSim.Ev.HEAL:
			_near_sound(&"heal", center, randf_range(0.85, 1.2), -12.0)
			if center.distance_to(_miner_center()) < CELL * 9.0:
				view.fx.burst(center, LivingTiles.FLESH, 5, 24.0, 0.1, 0.5)
				tip.call("TIP_HEAL", &"")
		MineSim.Ev.GLAND_WARN:
			Audio.play_sfx(&"swell")
			_say(center, "GAME_GLAND", LivingTiles.ACID)
			tip.call("TIP_GLAND", &"")
		MineSim.Ev.GLAND_BURST:
			Audio.play_sfx(&"burst")
			view.fx.burst(center, LivingTiles.ACID, 34, 120.0, 0.7, 0.8)
			_flash(LivingTiles.ACID, 0.3)
			shake.add_trauma(0.4)
		MineSim.Ev.VALVE_WARN:
			_near_sound(&"valve", center, 1.5, -14.0)
		MineSim.Ev.VALVE_SHUT:
			_near_sound(&"valve", center, 1.0, -4.0)
			if center.distance_to(_miner_center()) < CELL * 7.0:
				tip.call("TIP_VALVE", &"")
		MineSim.Ev.PINCHED:
			Audio.play_sfx(&"taut")
			view.actors.taut_flash = 1.0
			_say(center, "GAME_PINCHED", LivingTiles.FLESH)
			if sim.valves.has(sim.cell):
				_hurt(center, LivingTiles.FLESH)
		MineSim.Ev.HEART_TAKEN:
			Audio.play_sfx(&"station")
			_flash(Color("ff5a5a"), 0.6)
			shake.add_trauma(0.7)
			view.fx.burst(center, Color("ff8a78"), 60, 140.0, 0.1, 1.2)
			hud.show_banner(
				tree.root.tr("GAME_HEART"), tree.root.tr("GAME_HEART_SUB"), Color("ff8a78")
			)
			tip.call("TIP_HEART", &"action_primary")
		MineSim.Ev.HEART_LOST:
			hud.show_banner(tree.root.tr("GAME_HEART_LOST"), "", Palette.negative())
			tip.call("TIP_HEART_LOST", &"")
		MineSim.Ev.STRAIN_WARN:
			Audio.play_sfx(&"strain")
			_say(center, "GAME_STRAIN", Palette.negative())
		_:
			_handle_strand(kind, center, value)


## What the cable does on its own (see MineStrand), and the order of the mine.
func _handle_strand(kind: int, center: Vector2, value: int) -> void:
	match kind:
		MineSim.Ev.ROOTED:
			_near_sound(&"root", center, 0.9 + 0.06 * float(sim.strand.rooted()), -6.0)
			_float(center, tree.root.tr("GAME_ROOTED"), MineActors.cable_color(CableTable.ROOT))
			view.fx.burst(center, MineActors.cable_color(CableTable.ROOT), 10, 40.0, 0.2, 0.6)
			tip.call("TIP_ROOT", &"")
		MineSim.Ev.CRACK_WARN:
			Audio.play_sfx(&"crack_warn")
			_say(center, "GAME_CRACKING", Palette.negative())
			tip.call("TIP_CRACK", &"")
		MineSim.Ev.CRACKED:
			Audio.play_sfx(&"cracked")
			view.fx.burst(center, MineActors.cable_color(sim.cable), 26, 110.0, 0.7, 0.8)
		MineSim.Ev.GNAW_WARN:
			Audio.play_sfx(&"gnaw")
			_say(center, "GAME_GNAWING", LivingTiles.GRUB)
			tip.call("TIP_GNAW", &"")
		MineSim.Ev.GNAWED:
			Audio.play_sfx(&"gnawed")
			var lost: String = tree.root.tr("GAME_GNAWED").format({"count": value})
			_float(center - Vector2(0.0, 12.0), lost, Palette.negative())
			view.fx.burst(center, MineActors.cable_color(sim.cable), 14, 60.0, 0.8, 0.6)
			shake.add_trauma(0.15)
		MineSim.Ev.PIN_TORN:
			Audio.play_sfx(&"pin_torn")
			_say(center, "GAME_PIN_TORN", Palette.gold())
			view.fx.burst(center, Color("ffe38a"), 14, 90.0, 0.5, 0.4)
			shake.add_trauma(0.25)
		MineSim.Ev.ORDER_DONE:
			Audio.play_sfx(&"order")
			_flash(Palette.lamp(), 0.3)
		MineSim.Ev.ORDER_LOST:
			Audio.play_sfx(&"order_lost")


func _miner_center() -> Vector2:
	return (Vector2(sim.cell) + Vector2(0.5, 0.5)) * CELL


func _hurt(center: Vector2, color: Color) -> void:
	Audio.play_sfx(&"hurt")
	view.actors.hurt_left = MineActors.HURT_SECONDS
	_flash(color, 0.35)
	view.fx.burst(center, color, 12, 70.0, 0.1, 0.5)
	shake.add_trauma(0.28)


func _near_sound(sound: StringName, center: Vector2, pitch: float, volume_db: float) -> void:
	var distance: float = center.distance_to((Vector2(sim.cell) + Vector2(0.5, 0.5)) * CELL) / CELL
	if distance < 11.0:
		Audio.play_sfx_pitched(sound, pitch, volume_db - distance * 1.6)


static func dig_sound(kind: int) -> StringName:
	return DIG_SOUNDS.get(kind, &"dig_soft")


func _on_break(center: Vector2, kind: int) -> void:
	var color: Color = TileAtlas.dust_color(kind)
	var sound: StringName = dig_sound(kind)
	var crash: StringName = BREAK_SOUNDS.get(sound, &"break")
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
	shake.add_trauma(0.13 if sound == &"dig_basalt" else 0.1)


## A text that rises from a place in the mine, but never across the miner.
func _float(at: Vector2, text: String, color: Color, once: bool = false) -> void:
	var miner: Vector2 = _miner_center()
	if absf(at.x - miner.x) < CELL * 2.0 and absf(at.y - miner.y) < CELL * 1.55:
		at.y = miner.y - CELL * 1.55
	view.fx.float_text(at, text, color, once)


func _say(at: Vector2, key: String, color: Color) -> void:
	# At the right wall the text moves left, out from under the goal panel.
	var x: float = minf(at.x, (float(MineWorld.WIDTH) - SAY_EDGE) * MineView.CELL)
	_float(Vector2(x, at.y - 12.0), tree.root.tr(key), color, true)


func _flash(color: Color, amount: float) -> void:
	if Juice.fewer_flashes:
		amount *= 0.15
	elif Juice.reduced_motion:
		amount *= 0.3
	flash = maxf(flash, amount)
	flash_color = color


## The tile falls to pieces, dust rolls out of the hole and the cable feels the blow.
func _break_apart(center: Vector2, kind: int) -> void:
	var way: Vector2 = (
		Vector2(sim.facing) if center.distance_to(_miner_center()) < CELL * 1.6 else Vector2.ZERO
	)
	view.debris.shatter(center, kind, 9, way, 6.0, 78.0)
	view.debris.dust(
		center,
		4,
		Color(TileAtlas.dust_color(kind).lerp(MineActors.DUST, 0.5), 0.6),
		-way * 34.0,
		6.0
	)
	view.actors.pluck(0.35)
	view.push(way * 4.0)


func _on_dig_hit(at: Vector2i, center: Vector2, kind: int) -> void:
	var face: Vector2 = center - Vector2(sim.facing) * 7.0
	view.fx.burst(face, TileAtlas.dust_color(kind), 4, 48.0, 0.9, 0.45)
	view.fx.pop(face, TileAtlas.dust_color(kind), false)
	view.debris.shatter(face, kind, 2, Vector2(sim.facing), 3.0, 62.0)
	if dig_sound(kind) != &"dig_soft" and dig_sound(kind) != &"dig_flesh":
		view.debris.sparks(face, 3, Vector2(sim.facing), Color("ffd98a"))
	var health: float = sim.tile_health(at.x, at.y)
	var pitch: float = (0.85 + (1.0 - health) * 0.45) * randf_range(0.94, 1.06)
	Audio.play_sfx_pitched(dig_sound(kind), pitch, -4.0)
	if Tiles.is_hot(kind):
		view.fx.burst(face, Color("ffb35c"), 4, 60.0, -0.4, 0.6)
	view.actors.dig_shake = 1.0
	shake.add_trauma(0.035)
	if kind == Tiles.SEAL:
		tip.call("TIP_SEAL", &"")
	elif kind == Tiles.GATE:
		tip.call("TIP_GATE", &"")
	elif kind == Tiles.LOCK:
		tip.call("TIP_LOCK", &"")


func _on_blocked(center: Vector2, kind: int) -> void:
	if sim.ticks - _last_clang_tick < 14:
		return
	_last_clang_tick = sim.ticks
	Audio.play_sfx(&"clang", 0.05)
	view.debris.sparks(center - Vector2(sim.facing) * 7.5, 9, Vector2(sim.facing), Color("ffe38a"))
	view.push(-Vector2(sim.facing) * 3.0)
	view.actors.dig_shake = 1.0
	shake.add_trauma(0.06)
	if kind != Tiles.BEDROCK:
		tip.call("TIP_HARD", &"")


func _on_ore(center: Vector2, ore: int) -> void:
	ore_dug += 1
	var color: Color = TileAtlas.ore_color(ore)
	Audio.play_sfx_pitched(&"ore", MineSounds.streak_pitch(sim.ore_streak))
	view.fx.burst(center, color.lightened(0.3), 12, 85.0, -0.15, 0.8)
	view.fx.seek(center, color.lightened(0.15), 3 + mini(sim.ore_streak, 4))
	var value: int = roundi(float(Tiles.ORE_VALUE[ore]) * sim.gear.value_multiplier)
	_float(center - Vector2(0.0, 8.0), "+%d" % value, color.lightened(0.35))
	hud.punch_bag()
	shake.add_trauma(0.05 + 0.02 * float(mini(sim.ore_streak, 6)))
	if sim.ore_streak >= 3:
		HitStop.trigger(tree, 0.025, 0.2)
	tip.call("TIP_ORE", &"action_primary")


func _on_boom(center: Vector2) -> void:
	Audio.play_sfx(&"boom")
	shake.add_trauma(0.8)
	HitStop.trigger(tree, 0.07)
	_flash(Color("ffd9a8"), 0.6)
	view.fx.burst(center, Color("ff8a3c"), 50, 170.0, 0.2, 0.6)
	view.fx.burst(center, Color("55524e"), 24, 110.0, 1.0, 1.0)
	view.debris.shatter(center, Tiles.BOULDER, 14, Vector2.ZERO, 12.0, 150.0)
	view.debris.dust(center, 12, Color(0.4, 0.34, 0.3, 0.85), Vector2.UP * 22.0, 18.0)
	view.debris.sparks(center, 16, Vector2.ZERO, Color("ffb35c"))
	view.actors.pluck(1.0)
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
	var side: float = SOLD_SIDE if center.y < 0.0 else 0.0
	view.fx.float_text(center + Vector2(side, -18.0), "+%d" % value, Palette.gold())
	view.fx.burst(center, Palette.gold(), 22, 80.0, 0.7, 0.8)
	hud.punch_money()


func _on_layer(layer: int) -> void:
	if layer < 2:
		return
	Audio.play_sfx(&"layer")
	_banner("GAME_LAYER_%d" % layer, "GAME_LAYER_REACHED", layer)
	if layer == 2:
		tip.call("TIP_SHALE", &"action_primary")
	shake.add_trauma(0.25)


func _banner(title: String, sub: String, layer: int) -> void:
	var color: Color = LAYER_COLORS[clampi(layer - 1, 0, LAYER_COLORS.size() - 1)]
	hud.show_banner(tree.root.tr(title), tree.root.tr(sub).format({"layer": layer}), color)
	_flash(color, 0.25)
