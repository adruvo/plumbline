class_name PlaytestBot
extends PoorCareer
## A bad player whose game is written down like that of a tester.

var notes: MineNotes = MineNotes.new()


func _on_event(sim: MineSim, event: Vector4i) -> void:
	super(sim, event)
	notes.hear(event, sim)


func _watch(sim: MineSim) -> void:
	super(sim)
	notes.watch(1.0 / float(Loadout.TICKS_PER_SECOND), "mine", sim, profile)
