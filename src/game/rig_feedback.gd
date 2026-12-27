class_name RigFeedback
extends RefCounted
## What the player sees and hears of the fixed lines. Beside MineFeedback, which hands it every
## event first.

const TWINE: Color = RigLineView.TWINE
const SAW_EVERY: int = 40
const PIECES: PackedStringArray = ["", "HITCH", "HOIST", "WEIGHT"]

var _sawed_at: int = -1000


## True when the event was one of these.
func handle(event: Vector4i, to: MineFeedback) -> bool:
	if event.x == MineSim.Ev.RIG_FOUND:
		_on_found(event.w, to)
		return true
	if event.x != MineSim.Ev.RIG:
		return false
	var center: Vector2 = (Vector2(event.y, event.z) + Vector2(0.5, 0.5)) * MineFeedback.CELL
	match event.w:
		MineRigging.Sign.SAWED:
			_on_saw(Vector2i(event.y, event.z), center, to)
		MineRigging.Sign.WARN:
			to.near_sound(&"rig_warn", center, 1.0, -4.0)
			to.view.fx.burst(center, RigLineView.HOT, 10, 40.0, -0.4, 0.8)
		MineRigging.Sign.PARTED, MineRigging.Sign.BURNT:
			Audio.play_sfx(&"rig_part")
			to.view.fx.burst(center, TWINE, 20, 90.0, 0.6, 0.8)
			to.say(center, "GAME_RIG_PARTED", MineActors.ROPE_TAUT)
		_:
			if event.w >= MineRigging.Sign.TOO_HEAVY:
				_on_lump(event.w, center, to)
			else:
				_on_hands(event.w, center, to)
	return true


## A lump, see RigLodes.
func _on_lump(sign_of: int, center: Vector2, to: MineFeedback) -> void:
	match sign_of:
		MineRigging.Sign.TOO_HEAVY:
			Audio.play_sfx_pitched(&"rig_weight", 1.3, -8.0)
			to.say(center, "GAME_LUMP_HEAVY", TWINE)
		MineRigging.Sign.LUMP_HAND:
			to.say(center, "GAME_LUMP_HAND", Palette.gold())
		MineRigging.Sign.LUMP_UP:
			Audio.play_sfx(&"rig_weight")
			Audio.play_sfx(&"rig_hoist")
			to.view.actors.cheer(0.7)
			to.view.fx.burst(center, Palette.gold(), 18, 70.0, 0.4, 0.7)
			var more: bool = to.sim.rigging.lodes.veins.has(to.sim.cell)
			to.say(center, "GAME_LUMP_MORE" if more else "GAME_LUMP_UP", Palette.gold())
		MineRigging.Sign.HUNTED:
			Audio.play_sfx(&"rig_warn")
			to.say(center, "GAME_RIG_HUNTED", MineActors.ROPE_TAUT)
			var miner: Vector2 = to.view.miner_position() * MineFeedback.CELL
			if miner.distance_to(center) > MineFeedback.CELL * 6.0:
				to.say(miner, "GAME_RIG_HUNTED", TWINE)
			to.view.moments.wave(center, MineActors.ROPE_TAUT, 0.9, 1.4)
		MineRigging.Sign.PAID:
			to.say(center + Vector2(0.0, 22.0), "GAME_RIG_BILL", Palette.TEXT_DIM)
		MineRigging.Sign.LUMP_FELL:
			to.near_sound(&"rig_weight", center, 0.8, 0.0)
			to.view.fx.burst(center, RigArt.CLOTH[2], 16, 60.0, 0.8, 0.7)
			to.say(center, "GAME_LUMP_FELL", MineActors.ROPE_TAUT)
		_:
			Audio.play_sfx(&"rig_found")
			to.hud.show_banner_after(tr("GAME_LUMP_HOME"), "", Palette.gold())


## What he did himself.
func _on_hands(sign_of: int, center: Vector2, to: MineFeedback) -> void:
	match sign_of:
		MineRigging.Sign.TIED:
			Audio.play_sfx(&"rig_tie")
			to.view.actors.pluck(0.8)
			to.view.fx.burst(center, TWINE, 12, 50.0, 0.1, 0.5)
			to.say(center, "GAME_RIG_TIED", TWINE)
		MineRigging.Sign.UNTIED:
			Audio.play_sfx(&"rig_untie")
			to.say(center, "GAME_RIG_UNTIED", TWINE)
		MineRigging.Sign.CLIPPED:
			Audio.play_sfx_pitched(&"rig_clip", randf_range(0.96, 1.05), -5.0)
			to.view.fx.pop(center, RigView.BRASS[2], true)
		MineRigging.Sign.WEIGHTED:
			Audio.play_sfx(&"rig_weight")
			to.view.fx.burst(center + Vector2(0.0, 12.0), RigArt.CLOTH[3], 14, 45.0, 0.6, 0.6)
			to.say(center, "GAME_RIG_WEIGHT", TWINE)
		MineRigging.Sign.HOISTED:
			Audio.play_sfx(&"rig_hoist")
			to.view.fx.burst(center, Palette.gold(), 8, 60.0, 0.2, 0.4)
		MineRigging.Sign.PULLED_IN:
			Audio.play_sfx(&"rig_pull_in")
			to.say(center, "GAME_RIG_PULLED", TWINE)
		MineRigging.Sign.WOUND:
			Audio.play_sfx_pitched(&"rig_pull_in", 0.9, -4.0)
			to.say(center, "GAME_RIG_WOUND", TWINE)
		MineRigging.Sign.ASKED:
			Audio.play_sfx_pitched(&"rig_clip", 0.8, -4.0)
			to.say(center, "GAME_RIG_ASK", TWINE)
		MineRigging.Sign.REFUSED:
			Audio.play_ui(&"ui_error")
			to.say(center, "GAME_RIG_NO", Palette.TEXT_DIM)
		MineRigging.Sign.JOINED:
			Audio.play_sfx(&"rig_clip")
			to.view.actors.cheer(0.5)
			to.view.moments.wave(center, TWINE, 0.8, 1.0)


## A piece of the rigging is his.
func _on_found(piece: int, to: MineFeedback) -> void:
	Audio.play_sfx(&"rig_found")
	to.view.actors.cheer(0.9)
	var key: String = "RIG_" + PIECES[clampi(piece, 1, 3)]
	# At the winch of a new hall its name comes first.
	to.hud.show_banner_after(tr(key), tr(key + "_TEXT"), Palette.gold())
	# One tip for all of it. What the other pieces do is said with them and shown over the hitch.
	if piece == RigTable.HITCH:
		to.tip.call("TIP_RIG_HITCH", &"action_secondary")


func _on_saw(tile: Vector2i, center: Vector2, to: MineFeedback) -> void:
	to.view.rigging.bite(tile)
	to.view.fx.burst(center, Color("c8b89a"), 6, 30.0, 0.9, 0.7)
	if to.sim.ticks - _sawed_at >= SAW_EVERY:
		_sawed_at = to.sim.ticks
		to.near_sound(&"rig_saw", center, 1.0, -9.0)
