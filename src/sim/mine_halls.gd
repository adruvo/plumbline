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


## Nobody is at a winch through the floor: the rock under the last hall grows back.
static func _is_open_up_to(sim: MineSim, row: int) -> bool:
	for y: int in range(row, sim.cell.y):
		if sim.world.is_solid(sim.cell.x, y):
			return false
	return true


## Called for every cell the miner reaches: starts and hands over to the winch of a hall.
static func enter(sim: MineSim) -> void:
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
		if sim.anchor != winch or sim.cable_cut:
			var was_cut: bool = sim.cable_cut
			sim.runner.come_home(sim)
			sim.rigging.loads.come_home(sim, true)
			sim.cable_cut = false
			MineCable.restring(sim, winch)
			if was_cut:
				sim.emit(MineSim.Ev.CABLE_BACK, sim.cell)
		if sim.at_base():
			arrive(sim)


## The miner stands at a winch: a whole cable, air, a sale and a new trip.
static func arrive(sim: MineSim) -> void:
	var near: int = winch_near(sim)
	var winch: Vector2i = MineSim.ANCHOR if near < 0 else MineWorld.STATIONS[near]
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
	sim.tales.purse += TaleRules.settle(sim)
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
			var over: bool = sim.first.opening >= FirstDives.COUNT
			if near < 0:
				FirstDives.next(sim)
			if over:
				MineTales.next(sim)
			RigFinds.next(sim)
			sim.log.close()
		sim.emit(MineSim.Ev.SURFACE, sim.cell, sim.dives)
	RigFinds.at_winch(sim, near)
