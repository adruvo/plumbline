class_name MineHalls
extends RefCounted
## The open halls between the layers and their winches. A lower winch takes over the cable
## of everybody who comes in, and is a second surface from then on. Static functions on a
## MineSim.


## Index in MineWorld.STATIONS of the running winch the miner stands at, -1 for none.
static func winch_near(sim: MineSim) -> int:
	for at: int in mini(sim.stations, MineWorld.STATIONS.size()):
		var winch: Vector2i = MineWorld.STATIONS[at]
		var gap: Vector2i = (sim.cell - winch).abs()
		if gap.x > 1 or gap.y > 2 or sim.cell.y < MineWorld.range_below(winch).x:
			continue
		if _is_open_up_to(sim, winch.y):
			return at
	return -1


## The winch he stands at, or the one at the surface.
static func winch_at(sim: MineSim) -> Vector2i:
	if _is_on_the_landing(sim):
		return MineWorld.LANDING
	var near: int = winch_near(sim)
	return MineSim.ANCHOR if near < 0 else MineWorld.STATIONS[near]


static func _is_on_the_landing(sim: MineSim) -> bool:
	var gap: Vector2i = (sim.cell - MineWorld.LANDING).abs()
	return sim.landing and gap.x <= 1 and MineRows.LANDING_AREA.has_point(sim.cell)


## First row under this winch that is no place to stand at it any more.
static func base_end(winch: Vector2i) -> int:
	return MineRows.LANDING_AREA.end.y if winch == MineWorld.LANDING else winch.y + 3


static func is_at_winch(sim: MineSim) -> bool:
	return _is_on_the_landing(sim) or winch_near(sim) >= 0


## A new layer: says so, and ends a descent whose goal it was. False when it is over.
static func descend(sim: MineSim) -> bool:
	var layer: int = MineWorld.layer_of(sim.cell.y) if sim.cell.y >= 0 else 0
	if layer <= sim.deepest_layer:
		return true
	sim.deepest_layer = layer
	sim.emit(MineSim.Ev.LAYER, sim.cell, layer)
	if layer >= 4:
		sim.count("gate" if layer == 4 else "lock")
	if layer < sim.goal_layer:
		return true
	var bonus: PackedInt32Array = [MineSim.WIN_BONUS, MineSim.GATE_BONUS, MineSim.CORE_BONUS]
	sim.win(bonus[clampi(layer - 3, 0, 2)])
	return false


## Nobody is at a winch through the floor: the rock under the last hall grows back.
static func _is_open_up_to(sim: MineSim, row: int) -> bool:
	for y: int in range(row, sim.cell.y):
		if sim.world.is_solid(sim.cell.x, y):
			return false
	return true


## Called for every cell the miner reaches: starts and hands over to the winch of a hall.
static func enter(sim: MineSim) -> void:
	if sim.world.has_landing and MineRows.LANDING_AREA.has_point(sim.cell):
		if not sim.landing:
			sim.landing = true
			sim.count("landing")
			sim.emit(MineSim.Ev.LANDING, sim.cell)
		_hand_over(sim, MineWorld.LANDING)
		return
	if sim.goal_layer <= 3:
		return
	for at: int in MineWorld.STATIONS.size():
		var winch: Vector2i = MineWorld.STATIONS[at]
		var top: int = MineWorld.range_below(winch).x
		if sim.cell.y < top or sim.cell.y >= top + MineWorld.HALL_ROWS:
			continue
		if sim.stations <= at:
			sim.stations = at + 1
			var bonus: int = [MineSim.WIN_BONUS, MineSim.GATE_BONUS, MineSim.CORE_BONUS][at]
			sim.drum_loss = 0.0
			sim.count("halls")
			sim.banked += bonus
			sim.emit(MineSim.Ev.STATION, sim.cell, bonus)
			PatentRules.sweep(sim, at)
		_hand_over(sim, winch)
	PatentRules.enter(sim)


static func _hand_over(sim: MineSim, winch: Vector2i) -> void:
	var comes_in: bool = sim.anchor != winch
	if comes_in or sim.cable_cut:
		var was_cut: bool = sim.cable_cut
		sim.runner.come_home(sim)
		sim.rigging.loads.come_home(sim, true)
		sim.cable_cut = false
		MineCable.restring(sim, winch)
		if was_cut:
			sim.emit(MineSim.Ev.CABLE_BACK, sim.cell)
	if sim.at_base():
		arrive(sim, comes_in)


## The miner stands at a winch: a whole cable, air, a sale and a new trip. comes_in: from another
## winch, so that a job that is still ahead of him goes on.
static func arrive(sim: MineSim, comes_in: bool = false) -> void:
	var winch: Vector2i = winch_at(sim)
	comes_in = comes_in or sim.anchor != winch
	if sim.cable_cut:
		sim.cable_cut = false
		MineCable.restring(sim, winch)
		sim.emit(MineSim.Ev.CABLE_BACK, sim.cell)
	elif sim.anchor != winch:
		MineCable.restring(sim, winch)
	var sent: bool = sim.runner.sent > 0
	sim.runner.come_home(sim)
	sim.rigging.loads.come_home(sim)
	sim.rigging.at_winch()
	sim.runner.sent = 0
	MineHeart.deliver(sim)
	if sim.state != MineSim.State.PLAYING:
		return
	sim.splice_loss = 0.0
	sim.heat = 0.0
	sim.fray = 0.0
	sim.peak("depth_home", sim.max_depth)
	if sim.carries_strongbox:
		sim.carries_strongbox = false
		sim.count("strongbox")
	var sold_before: int = sim.banked
	if sim.away >= MineSim.DIVE_REACH and not (comes_in and JobRules.lies_ahead(sim)):
		JobRules.settle(sim)
	MineItems.sell(sim)
	sim.strand.reset()
	sim.restock()
	sim.air = float(sim.gear.air_ticks)
	if sim.away > 0:
		# A step out and back is no dive: contracts count them.
		var pays: bool = sim.banked > sold_before or sent
		var is_dive: bool = sim.away >= MineSim.DIVE_REACH or pays
		sim.dives += 1 if is_dive else 0
		if is_dive and sim.shift >= ShiftTable.WORN_DRUM:
			sim.drum_loss += ShiftTable.DRUM_LOSS
		sim.away = 0
		if is_dive:
			sim.empty_dives = 0 if pays else sim.empty_dives + 1
		sim.ore_streak = 0
		# With the whole drum tied off he can never get far enough for a dive.
		if is_dive or sim.cable_left() < float(MineSim.DIVE_REACH + 1):
			RigHands.wind_in(sim)
		if is_dive:
			TripDealer.open_trip(sim)
			sim.rigging.behind = true
			sim.log.close()
		sim.emit(MineSim.Ev.SURFACE, sim.cell, sim.dives)
	TwistRules.at_winch(sim)
	RigFinds.at_winch(sim, winch_near(sim))
