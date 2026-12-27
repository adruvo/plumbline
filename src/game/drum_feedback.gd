class_name DrumFeedback
extends RefCounted
## What is seen and heard of the Old Drum and of what is different in a round of the endless mine.
## Static functions, called by DeepFeedback.

const ROPE: Color = Color("b9d8c4")


static func handle(kind: int, center: Vector2, value: int, to: MineFeedback) -> void:
	var root: Node = to.tree.root
	match kind:
		MineSim.Ev.TWIST:
			Audio.play_sfx(&"station")
			to.view.fx.burst(center, Palette.lamp(), 30, 95.0, -0.1, 0.9)
			var name_of_it: String = root.tr(RelicTable.name_key(value))
			to.hud.show_banner(name_of_it, root.tr("TWIST_TAKEN"), Palette.lamp())
			to.hud.show_tip(root.tr(RelicTable.text_key(value)))
		MineSim.Ev.LIGHT:
			Audio.play_sfx(&"taut")
			to.say(center, "GAME_TOO_LIGHT", Palette.gold())
			to.tip.call("TIP_TOO_LIGHT", &"")
		MineSim.Ev.UNWOUND:
			Audio.play_sfx(&"recoil", 0.08)
			to.view.fx.burst(center, ROPE, 16, 90.0, 0.4, 0.7)
			to.rise(center, root.tr("GAME_UNWOUND"), ROPE)
			to.tip.call("TIP_UNWOUND", &"")
		MineSim.Ev.HEART_TURN:
			var tone: Color = HeartTable.COLORS[value]
			Audio.play_sfx(&"station")
			to.light_up(tone, 0.4)
			to.view.fx.burst(center, tone, 40, 110.0, 0.1, 1.0)
			var name_of_it: String = root.tr(HeartTable.name_key(value))
			to.hud.show_banner(name_of_it, root.tr("GAME_DRUM_TURNS"), tone)
			to.hud.show_tip(root.tr(HeartTable.rule_key(value)))
