class_name DeepFeedback
extends RefCounted
## What the player sees and hears of the cable types, the set pieces and the layers under the shale.
## Beside MineFeedback, which hands it every event that is not one of its own.


## The events of the cable types, the set pieces and the Kiln.
func handle(event: Vector4i, to: MineFeedback) -> void:
	var kind: int = event.x
	var value: int = event.w
	var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * MineFeedback.CELL
	match kind:
		MineSim.Ev.SAW:
			Audio.play_sfx_pitched(&"saw", randf_range(0.85, 1.2), -9.0)
			to.view.fx.burst(center, TileAtlas.dust_color(value), 3, 40.0, 0.8, 0.4)
			to.view.fx.burst(center, Color("ffe38a"), 2, 55.0, 0.6, 0.2)
		MineSim.Ev.SAWN:
			Audio.play_sfx(&"sawn", 0.06)
			to.say(center, "GAME_SAWN", MineActors.cable_color(to.sim.cable))
			to.voice.tip("TIP_SAW")
		MineSim.Ev.SPLICE:
			Audio.play_sfx(&"splice")
			to.voice.take_back("TIP_CUT")
			to.view.actors.cheer(0.9)
			to.say(center, "GAME_SPLICED", MineActors.cable_color(to.sim.cable))
			to.view.fx.burst(center, MineActors.cable_color(to.sim.cable), 20, 70.0, 0.1, 0.6)
		MineSim.Ev.HEAT_WARN:
			Audio.play_sfx(&"heat")
			to.say(center, "GAME_HOT_CABLE", MineActors.ROPE_HOT)
			to.voice.tip("TIP_HEAT_HIGH", &"action_primary")
		MineSim.Ev.BURN:
			Audio.play_sfx(&"hiss")
			to.view.fx.burst(center, MineActors.ROPE_HOT, 26, 90.0, -0.2, 0.8)
		MineSim.Ev.LAVA:
			Audio.play_sfx(&"lava")
			to.view.fx.burst(center, Color("ff7a1e"), 34, 95.0, 0.9, 0.9)
			to.light_up(Color("ff8a3c"), 0.3)
			to.voice.tip("TIP_LAVA")
		MineSim.Ev.HARDEN:
			to.view.fx.burst(center, Color("a89a8c"), 6, 22.0, -0.4, 0.8)
			Audio.play_sfx_pitched(&"hiss", 1.2, -16.0)
		MineSim.Ev.VENT_WARN:
			to.near_sound(&"hiss", center, 0.7, -10.0)
		MineSim.Ev.VENT:
			to.near_sound(&"vent", center, 1.0, -4.0)
			if center.distance_to(to.miner_center()) < MineFeedback.CELL * 7.0:
				to.voice.tip("TIP_VENT")
		MineSim.Ev.SCALD:
			Audio.play_sfx(&"hurt")
			to.view.actors.hurt_left = MineActors.HURT_SECONDS
			to.light_up(Color("ff8a3c"), 0.35)
			to.view.fx.burst(center, Color("e6eef2"), 10, 50.0, -0.4, 0.6)
		MineSim.Ev.ITEM:
			Audio.play_sfx(&"item")
			to.say(center, RoomTable.item_key(value), Palette.lamp())
			to.view.fx.burst(center, Palette.lamp(), 22, 75.0, -0.1, 0.8)
		MineSim.Ev.ROOM:
			Audio.play_sfx(&"room")
			to.voice.banner(
				to.tree.root.tr(RoomTable.name_key(value)),
				to.tree.root.tr(RoomTable.text_key(value)),
				Palette.lamp(),
				MineVoice.Rank.NEWS,
				RoomTable.name_key(value)
			)
		MineSim.Ev.STATION:
			Audio.play_sfx(&"station")
			to.view.actors.cheer(1.6)
			to.view.fx.burst(center, Palette.lamp(), 50, 120.0, -0.2, 1.2)
			to.rise(center - Vector2(0.0, 24.0), "+%d" % value, Palette.gold())
			to.hud.punch_money()
			to.voice.tip("TIP_STATION", &"open_shop")
		MineSim.Ev.PATENT:
			PatentView.on_taken(to, center, value)
		MineSim.Ev.TWIST, MineSim.Ev.LIGHT, MineSim.Ev.UNWOUND, MineSim.Ev.HEART_TURN:
			DrumFeedback.handle(kind, center, value, to)
		MineSim.Ev.JOURNEY:
			JourneyFeedback.handle(Vector2i(center / MineFeedback.CELL), value, to)
		MineSim.Ev.RESCUE:
			Audio.play_sfx(&"relic")
			to.light_up(Palette.ACCENT_BRIGHT, 0.7)
			to.say(center, "GAME_PULLED_UP" if value > 0 else "GAME_RESCUED", Palette.ACCENT_BRIGHT)
		MineSim.Ev.SHATTER:
			Audio.play_sfx(&"shatter", 0.08)
			to.view.fx.burst(center, Color("e3a5ff"), 18, 100.0, 0.5, 0.8)
		MineSim.Ev.RECOIL:
			Audio.play_sfx(&"recoil", 0.08)
		_:
			_handle_vault(kind, center, value, to)


## The Magnet Vault, the ways the cables fail and the rules of the harder shifts.
func _handle_vault(kind: int, center: Vector2, value: int, to: MineFeedback) -> void:
	match kind:
		MineSim.Ev.PULSE_WARN:
			to.near_sound(&"hum", center, 1.0, -8.0)
		MineSim.Ev.PULSE:
			to.near_sound(&"pulse", center, 1.0, -4.0)
			if center.distance_to(to.miner_center()) < MineFeedback.CELL * 8.0:
				to.voice.tip("TIP_PULSE")
		MineSim.Ev.PULSE_HIT:
			to.hurt(center, Color("ffb35c"))
		MineSim.Ev.SPARK:
			Audio.play_sfx(&"spark", 0.08)
			to.hurt(to.miner_center(), Color("7df9ff"))
			to.view.fx.burst(center, Color("7df9ff"), 14, 100.0, 0.1, 0.35)
			to.view.vault.shock = 1.0
			to.voice.tip("TIP_SPARK")
		MineSim.Ev.GRIPPED:
			Audio.play_sfx(&"grip")
			to.say(center, "GAME_GRIPPED", Color("a99aff"))
			to.voice.tip("TIP_GRIP")
		MineSim.Ev.FRAY_WARN:
			Audio.play_sfx(&"fray")
			to.say(center, "GAME_FRAYING", MineActors.cable_color(CableTable.HEMP))
			to.voice.tip("TIP_FRAY")
		MineSim.Ev.FRAYED:
			Audio.play_sfx(&"fray")
			to.view.fx.burst(center, MineActors.cable_color(CableTable.HEMP), 24, 70.0, 0.5, 0.8)
		MineSim.Ev.SPILL:
			Audio.play_sfx(&"spill")
			to.say(center, "GAME_SPILLED", Palette.gold())
			to.view.fx.burst(center, Palette.gold(), 8 + value * 2, 110.0, 1.0, 0.7)
			to.voice.tip("TIP_SPILL")
		MineSim.Ev.QUAKE_WARN:
			Audio.play_sfx(&"rumble")
			var words: String = "GAME_TREMOR" if value == GroundRules.TREMOR else "GAME_QUAKE"
			to.voice.banner(to.tree.root.tr(words), "", Palette.lamp())
		MineSim.Ev.QUAKE:
			Audio.play_sfx(&"boom")
			for pebble: int in 14:
				var spot: Vector2 = to.miner_center() + Vector2(randf_range(-110.0, 110.0), -60.0)
				to.view.fx.burst(spot, Color("918a80"), 4, 30.0, 1.4, 0.9)
		_:
			_handle_living(kind, center, value, to)


## The Living Rock and the heart on the cable.
func _handle_living(kind: int, center: Vector2, value: int, to: MineFeedback) -> void:
	match kind:
		MineSim.Ev.BEAT:
			to.view.living.beat = 1.0
			Audio.play_sfx_pitched(&"heartbeat", 1.0, -4.0 if to.sim.carries_heart else -13.0)
		MineSim.Ev.HEAL:
			to.near_sound(&"heal", center, randf_range(0.85, 1.2), -12.0)
			if center.distance_to(to.miner_center()) < MineFeedback.CELL * 9.0:
				to.view.fx.burst(center, LivingTiles.FLESH, 5, 24.0, 0.1, 0.5)
				if to.sim.cell.y >= MineWorld.LIVING_ROW:
					to.voice.tip("TIP_HEAL")
		MineSim.Ev.GLAND_WARN:
			Audio.play_sfx(&"swell")
			to.say(center, "GAME_GLAND", LivingTiles.ACID)
			to.voice.tip("TIP_GLAND")
		MineSim.Ev.GLAND_BURST:
			Audio.play_sfx(&"burst")
			to.view.fx.burst(center, LivingTiles.ACID, 34, 120.0, 0.7, 0.8)
			to.light_up(LivingTiles.ACID, 0.3)
		MineSim.Ev.VALVE_WARN:
			to.near_sound(&"valve", center, 1.5, -14.0)
		MineSim.Ev.VALVE_SHUT:
			to.near_sound(&"valve", center, 1.0, -4.0)
			if center.distance_to(to.miner_center()) < MineFeedback.CELL * 7.0:
				to.voice.tip("TIP_VALVE")
		MineSim.Ev.PINCHED:
			Audio.play_sfx(&"taut")
			to.view.actors.taut_flash = 1.0
			to.say(center, "GAME_PINCHED", LivingTiles.FLESH)
			if to.sim.valves.has(to.sim.cell):
				to.hurt(center, LivingTiles.FLESH)
		MineSim.Ev.HEART_TAKEN:
			Audio.play_sfx(&"station")
			to.light_up(Color("ff5a5a"), 0.6)
			to.view.fx.burst(center, Color("ff8a78"), 60, 140.0, 0.1, 1.2)
			_say_heart(to, "GAME_HEART_SUB")
			var heart: int = MineHeart.kind(to.sim)
			if heart == NatureTable.PLAIN:
				to.voice.tip("TIP_HEART", &"action_primary")
			else:
				to.voice.rule(to.tree.root.tr(to.sim.journey.rule_key(to.sim)))
		MineSim.Ev.HEART_BROKEN:
			Audio.play_sfx(&"cracked")
			to.light_up(HeartTable.COLORS[NatureTable.FAULTED], 0.5)
			to.view.fx.burst(center, HeartTable.COLORS[NatureTable.FAULTED], 50, 120.0, 0.2, 1.0)
			var weighs: bool = to.sim.journey.kind() == NatureTable.FAULTED
			_say_heart(to, "GAME_HEART_WEIGHED" if weighs else "GAME_HEART_BROKEN")
		MineSim.Ev.HEART_HALF:
			Audio.play_sfx(&"station")
			if value < HeartTable.HALVES:
				_say_heart(to, "GAME_HEART_HALF")
		MineSim.Ev.HEART_LOST:
			to.voice.banner(to.tree.root.tr("GAME_HEART_LOST"), "", Palette.negative())
			to.voice.tip("TIP_HEART_LOST")
		MineSim.Ev.STRAIN_WARN:
			Audio.play_sfx(&"strain")
			to.say(center, "GAME_STRAIN", Palette.negative())
		_:
			_handle_strand(kind, center, value, to)


## Its name, and under it what just happened to it.
func _say_heart(to: MineFeedback, words: String) -> void:
	var heart: int = MineHeart.kind(to.sim)
	var root: Node = to.tree.root
	var title: String = root.tr(HeartTable.name_key(heart))
	to.voice.banner(title, root.tr(words), HeartTable.COLORS[heart], MineVoice.Rank.RULE)


## What the cable does on its own (see MineStrand), and the order of the mine.
func _handle_strand(kind: int, center: Vector2, value: int, to: MineFeedback) -> void:
	match kind:
		MineSim.Ev.ROOTED:
			to.near_sound(&"root", center, 0.9 + 0.06 * float(to.sim.strand.rooted()), -6.0)
			to.say(center, "GAME_ROOTED", MineActors.cable_color(CableTable.ROOT))
			to.view.fx.burst(center, MineActors.cable_color(CableTable.ROOT), 10, 40.0, 0.2, 0.6)
			to.voice.tip("TIP_ROOT")
		MineSim.Ev.CRACK_WARN:
			Audio.play_sfx(&"crack_warn")
			to.say(center, "GAME_CRACKING", Palette.negative())
			to.voice.tip("TIP_CRACK")
		MineSim.Ev.CRACKED:
			Audio.play_sfx(&"cracked")
			to.view.fx.burst(center, MineActors.cable_color(to.sim.cable), 26, 110.0, 0.7, 0.8)
		MineSim.Ev.GNAW_WARN:
			Audio.play_sfx(&"gnaw")
			to.say(center, "GAME_GNAWING", LivingTiles.GRUB)
			to.voice.tip("TIP_GNAW")
		MineSim.Ev.GNAWED:
			Audio.play_sfx(&"gnawed")
			var lost: String = to.tree.root.tr("GAME_GNAWED").format({"count": value})
			to.rise(center - Vector2(0.0, 12.0), lost, Palette.negative())
			to.view.fx.burst(center, MineActors.cable_color(to.sim.cable), 14, 60.0, 0.8, 0.6)
		MineSim.Ev.PIN_TORN:
			Audio.play_sfx(&"pin_torn")
			to.say(center, "GAME_PIN_TORN", Palette.gold())
			to.view.fx.burst(center, Color("ffe38a"), 14, 90.0, 0.5, 0.4)
		MineSim.Ev.ORDER_DONE:
			Audio.play_sfx(&"order")
			to.light_up(Palette.lamp(), 0.3)
		MineSim.Ev.ORDER_LOST:
			Audio.play_sfx(&"order_lost")
