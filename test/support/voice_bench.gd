class_name VoiceBench
extends RefCounted
## A MineVoice for tests, on a view and a HUD that are there already, and a clock for it.

const FRAME: float = 0.1


static func voice(sim: MineSim, view: MineView, hud: GameHud) -> MineVoice:
	var made: MineVoice = MineVoice.new()
	made.sim = sim
	made.hud = hud
	made.profile = hud.profile
	made.fx = view.fx
	return made


static func wait(of: MineVoice, seconds: float) -> void:
	for frame: int in roundi(seconds / FRAME):
		of.update(FRAME)
