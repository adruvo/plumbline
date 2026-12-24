class_name MineNotes
extends RefCounted
## Tells the play log for testers what happens in the mine, in the words of this game. The log
## itself (src/playtest) knows nothing of cables and layers.

## Seconds after the last pull of the winch in which running out of air means "too late".
const TOO_LATE: float = 3.0

## The log he writes into; null while there is none.
var book: PlaytestLog

var _sold: int = 0
## What took the cable last.
var _cut_by: String = "rock"
var _reeled_at: float = -1.0


## Every frame while the log is on. page: "mine" while he plays, else what lies over the mine.
func watch(delta: float, page: String, sim: MineSim, profile: Profile) -> void:
	book.tick(delta, page)
	if page == "mine":
		if sim.reeling:
			_reeled_at = book.clock
		var acts: bool = sim.reeling or sim.move_left > 0 or sim.dig_cooldown > 0
		acts = acts or sim.state != MineSim.State.PLAYING
		book.stand(delta, _area(sim), sim.cell, acts)
	book.own(_stock(profile), profile.money)


## Every event of the mine; without a log it is gone at once.
func hear(event: Vector4i, sim: MineSim) -> void:
	if book == null:
		return
	match event.x:
		MineSim.Ev.CUT:
			_cable_lost("rock")
		MineSim.Ev.BURN:
			_cable_lost("heat")
		MineSim.Ev.FRAYED:
			_cable_lost("worn")
		MineSim.Ev.SOLD:
			_sold += event.w
		MineSim.Ev.LAYER:
			book.reach(_area(sim))
		MineSim.Ev.HEART_TAKEN:
			book.note("heart taken")
		MineSim.Ev.HEART_LOST:
			book.setback("heart lost")
		MineSim.Ev.WIN:
			book.win()
		MineSim.Ev.SURFACE:
			_trip_over(sim)
		MineSim.Ev.BLACKOUT:
			book.lose(why_lost(sim))
			_trip_over(sim)


## What it was that he ran out of air of.
func why_lost(sim: MineSim) -> String:
	if sim.cable_cut:
		return "cable lost to %s" % _cut_by
	if sim.carries_heart:
		return "with the heart"
	if sim.in_gas():
		return "in gas"
	if _reeled_at >= 0.0 and book.clock - _reeled_at < TOO_LATE:
		return "turned back too late"
	return "did not turn back"


func _cable_lost(why: String) -> void:
	_cut_by = why
	book.setback("cable lost to %s" % why)


func _trip_over(sim: MineSim) -> void:
	var ended_by: PackedStringArray = PackedStringArray(TripLog.ids_of(sim.log.stops))
	book.round_over(maxi(sim.max_depth, 0), _sold, ended_by)
	_sold = 0


static func _area(sim: MineSim) -> String:
	if sim.cell.y < 0:
		return "yard"
	return "layer %d" % clampi(MineWorld.layer_of(sim.cell.y), 1, 5)


static func _stock(profile: Profile) -> Dictionary[String, int]:
	var stock: Dictionary[String, int] = {}
	for id: StringName in UpgradeTable.IDS:
		stock[String(id)] = profile.level(id)
	for id: StringName in profile.home.built:
		stock["yard " + id] = 1
	return stock
