class_name MineLiving
extends RefCounted
## The rule of the Living Rock: it grows back into every hole that was dug, except where the
## cable runs, a piton sits or the miner stands. With it the two hazards of the layer:
## glands that swell while the cable touches them and then burn it through, and valves that
## shut on a beat and pinch the cable. Static functions on a MineSim.

## Ticks between two heartbeats, and between two while the heart hangs on the cable.
const BEAT: int = 240
const BEAT_HAUL: int = 120
## Beats a hole stays open on its own.
const HEAL_BEATS: int = 3
## The same where the rock is only half alive: in a living mine above layer 5 and on the
## last shift.
const SLOW_BEATS: int = 9
## Tiles around the miner and around a piton that stay open.
const MINER_HOLD: int = 2
const PITON_HOLD: int = 3
const STEP: int = 6
## Swelling goes from 0 to this, then the gland bursts.
const SWELL_FULL: int = 1000
const SWELL_WARN: int = 450
const SWELL_STEP: int = 10
const SWELL_REST: int = 5
const SPLASH_AIR_LOSS: float = 0.08
const VALVE_PERIOD: int = 480
const VALVE_WARN: int = 60
const VALVE_SHUT: int = 96
const PINCH_AIR_LOSS: float = 0.1
## What sits in the beds: the share of the tank in a sac of air, how far a knot of nerves lights
## the rock up, and how long the resin of a comb lets the cable slide over its bends.
const SAC_AIR: float = 0.16
const KNOT_REACH: int = 8
const SLICK_TICKS: int = 1500
## Rows around the miner in which valves and glands matter.
const REACH: int = 40


static func update(sim: MineSim) -> void:
	sim.pinched = false
	if sim.cell.y < (0 if sim.world.nature == NatureTable.LIVING else MineWorld.LAYER3_ROW):
		if sim.cell.y >= 0 and sim.shift >= ShiftTable.CLOSING:
			_beat_of_the_rock(sim)
		return
	_update_valves(sim)
	if sim.ticks % STEP == 0:
		_update_glands(sim)
	_beat_of_the_rock(sim)


static func _beat_of_the_rock(sim: MineSim) -> void:
	var deep: bool = sim.cell.y >= MineWorld.LAYER5_ROW
	var slow: bool = sim.world.nature == NatureTable.LIVING or sim.shift >= ShiftTable.CLOSING
	if not (deep or slow) or sim.ticks % beat_ticks(sim) != 0:
		return
	if deep:
		sim.emit(MineSim.Ev.BEAT, sim.cell)
	heal(sim)
	MineHeart.kick(sim)


static func beat_ticks(sim: MineSim) -> int:
	return BEAT_HAUL if sim.carries_heart else BEAT


## True for rows where the rock grows back. The chamber of the heart is not rock.
static func is_alive(row: int) -> bool:
	return row >= MineWorld.LIVING_ROW and row < MineWorld.HEART_ROW - 1


## Beats a hole in this row stays open on its own, 0 when it never closes.
static func beats_open(sim: MineSim, row: int) -> int:
	if is_alive(row):
		return HEAL_BEATS
	var hall: bool = row < 2 or row >= MineWorld.HEART_ROW - 1
	if sim.world.has_landing:
		hall = hall or absi(row - MineWorld.LANDING.y) <= 2
	for winch: Vector2i in MineWorld.STATIONS:
		hall = hall or (row >= winch.y - 5 and row <= winch.y)
	if hall:
		return 0
	if sim.shift >= ShiftTable.CLOSING:
		return SLOW_BEATS
	if sim.tales.roused > 0 and row <= TaleTable.ROWS[1].y + GroundRules.ROUSED_REACH.y:
		return HEAL_BEATS
	var living: bool = sim.world.nature == NatureTable.LIVING
	return SLOW_BEATS if living and row >= MineWorld.LAYER2_ROW else 0


## A tile was dug away: from now on the hole wants to close.
static func wound(sim: MineSim, at: Vector2i) -> void:
	if beats_open(sim, at.y) > 0 and not sim.drops.has(MineWorld.index(at.x, at.y)):
		sim.scars[MineWorld.index(at.x, at.y)] = 0


## 0 open .. 1 about to close, for the view.
static func closing(sim: MineSim, x: int, y: int) -> float:
	var beats: int = sim.scars.get(MineWorld.index(x, y), 0)
	return float(beats) / float(maxi(beats_open(sim, y), 1))


## Cells that stay open: along the cable (or the stump of it), at pitons and the miner.
static func held_open(sim: MineSim) -> Dictionary[int, bool]:
	var held: Dictionary[int, bool] = sim.rigging.open_cells().duplicate()
	var rope: CableRope = sim.rope
	if sim.cable_cut:
		rope = sim.stump
	if rope != null:
		for cell: Vector2i in rope.cells():
			hold(held, cell, 1)
		for at: int in rope.points.size():
			if rope.kinds[at] == CableRope.PITON:
				hold(held, rope.points[at] / CableRope.UNIT, PITON_HOLD)
	hold(held, sim.cell, MINER_HOLD)
	return held


## Every cell this near is kept open.
static func hold(held: Dictionary[int, bool], cell: Vector2i, reach: int) -> void:
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			held[MineWorld.index(cell.x + dx, cell.y + dy)] = true


## One beat for every hole: it closes a little, and in the end the rock is whole again.
static func heal(sim: MineSim) -> void:
	if sim.scars.is_empty() or sim.tales.calm or HunterPack.sews(sim):
		return
	var held: Dictionary[int, bool] = held_open(sim)
	for key: int in sim.scars.keys():
		var cell: Vector2i = MineWorld.cell_of(key)
		if sim.world.is_solid(cell.x, cell.y):
			sim.scars.erase(key)
			continue
		if held.has(key) or sim.drops.has(key) or sim.items.has(key) or sim.rock_at(cell):
			if sim.scars[key] != 0:
				sim.scars[key] = 0
				if sim.rigging.open_cells().has(key):
					RigRules.note(sim, "line", "living")
				sim.dirty_cells.append(cell)
			continue
		sim.scars[key] += 1
		sim.dirty_cells.append(cell)
		if sim.scars[key] < beats_open(sim, cell.y):
			continue
		sim.scars.erase(key)
		# A drill of the first trips does not bite a bud.
		sim.world.set_tile(cell.x, cell.y, Tiles.DIRT if sim.tales.roused > 0 else Tiles.BUD)
		sim.light_dirty = true
		sim.count("healed")
		sim.emit(MineSim.Ev.HEAL, cell)


## Where a valve stands in its beat: 0 open, 1 about to shut, 2 shut.
static func valve_phase(sim: MineSim, valve: Vector2i) -> int:
	return 0 if holds_still(sim) else beat_phase(sim, valve)


## The gardener or a fresh tone has asked valves and glands to hold still.
static func holds_still(sim: MineSim) -> bool:
	return sim.tales.calm or sim.fork.calm_left > 0


## The same without asking whether they listen to it right now.
static func beat_phase(sim: MineSim, valve: Vector2i) -> int:
	var beat: int = _beat(sim, valve)
	if beat >= VALVE_PERIOD - VALVE_SHUT:
		return 2
	return 1 if beat >= VALVE_PERIOD - VALVE_SHUT - VALVE_WARN else 0


static func _beat(sim: MineSim, valve: Vector2i) -> int:
	return posmod(sim.ticks + valve.x * 61 + valve.y * 43, VALVE_PERIOD)


## True when a shut valve is in the way.
static func blocks(sim: MineSim, target: Vector2i) -> bool:
	if not sim.valves.has(target) or valve_phase(sim, target) != 2:
		return false
	return not RigRules.props(sim, target)


static func _update_valves(sim: MineSim) -> void:
	if holds_still(sim):
		return
	for valve: Vector2i in sim.valves:
		if absi(valve.y - sim.cell.y) > REACH:
			continue
		var beat: int = _beat(sim, valve)
		if beat == VALVE_PERIOD - VALVE_SHUT - VALVE_WARN:
			sim.emit(MineSim.Ev.VALVE_WARN, valve)
		if beat < VALVE_PERIOD - VALVE_SHUT:
			continue
		if not sim.cable_cut and sim.rope.crosses_cell(valve):
			sim.pinched = true
		if beat != VALVE_PERIOD - VALVE_SHUT:
			continue
		sim.emit(MineSim.Ev.VALVE_SHUT, valve)
		if sim.cell == valve:
			sim.air = maxf(sim.air - float(sim.gear.air_ticks) * PINCH_AIR_LOSS, 1.0)
			sim.emit(MineSim.Ev.PINCHED, valve)


static func _update_glands(sim: MineSim) -> void:
	if sim.glands.is_empty() or holds_still(sim):
		return
	var touched: Dictionary[int, Vector2i] = {}
	if not sim.cable_cut:
		for cell: Vector2i in sim.rope.cells():
			if not sim.world.beside(cell.x, cell.y, Tiles.GLAND):
				continue
			for dir: Vector2i in MineSim.DIRS:
				var near: Vector2i = cell + dir
				if sim.world.tile(near.x, near.y) == Tiles.GLAND:
					touched[MineWorld.index(near.x, near.y)] = cell
	for key: int in sim.swell.keys():
		if not touched.has(key):
			sim.swell[key] -= SWELL_REST
			if sim.swell[key] <= 0:
				sim.swell.erase(key)
	for key: int in touched:
		var before: int = sim.swell.get(key, 0)
		var after: int = before + roundi(float(SWELL_STEP) * sim.gear.acid_rate)
		sim.swell[key] = after
		if before < SWELL_WARN and after >= SWELL_WARN:
			sim.emit(MineSim.Ev.GLAND_WARN, MineWorld.cell_of(key))
		if after >= SWELL_FULL:
			_burst(sim, MineWorld.cell_of(key), touched[key])
			return


static func _burst(sim: MineSim, gland: Vector2i, cable: Vector2i) -> void:
	sim.break_tile(gland, false)
	if not sim.cable_cut:
		sim.cut_cable(cable)


## A gland was opened, by the drill or by its own acid. A swollen one splashes.
static func open_gland(sim: MineSim, at: Vector2i) -> void:
	var key: int = MineWorld.index(at.x, at.y)
	var swollen: int = sim.swell.get(key, 0)
	sim.swell.erase(key)
	sim.glands.erase(at)
	if swollen < SWELL_WARN:
		return
	sim.count("bursts")
	sim.emit(MineSim.Ev.GLAND_BURST, at)
	var gap: Vector2i = (at - sim.cell).abs()
	if maxi(gap.x, gap.y) <= 1:
		sim.air = maxf(sim.air - float(sim.gear.air_ticks) * SPLASH_AIR_LOSS, 1.0)


## The drill or a bomb has opened something that sits in a bed of the Living Rock.
static func open_pocket(sim: MineSim, at: Vector2i, kind: int) -> void:
	match kind:
		Tiles.AIRSAC:
			MineAir.gain(sim, SAC_AIR)
		Tiles.KNOT:
			var ores: PackedInt32Array = TaleRules.ore_tiles()
			ores.append(Tiles.RELIC)
			LateRoom.chart_around(sim, at, KNOT_REACH, ores)
			sim.light_dirty = true
		Tiles.RESIN:
			sim.strand.slick = SLICK_TICKS
	sim.count("pockets")
	sim.emit(MineSim.Ev.POCKET, at, kind)
