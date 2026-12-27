class_name Loadout
extends RefCounted
## The miner's gear as plain numbers, built from upgrade levels and the relics found in
## this descent. The sim reads these and never looks at levels itself.

const TICKS_PER_SECOND: int = 60

var cable_length: float = 20.0
var drill_power: int = 1
var air_ticks: int = 3000
var bag_size: int = 6
var lamp_radius: float = 4.0
var reel_speed: float = 8.0
var corner_friction: float = 0.22
var walk_ticks: int = UpgradeTable.WALK
var pitons: int = 0
var dynamite: int = 0
var sheath: int = 0
var value_multiplier: float = 1.0
var air_drain: float = 1.0
var gas_proof: bool = false
## The cable type (CableTable) and what it does.
var cable: int = CableTable.LINE
var stretch: float = 0.0
var saw_power: int = 1
var saws_any_rock: bool = false
var heat_rate: float = 1.0
var weight: float = 0.0
var lift: float = 0.0
var grip: float = 1.0
var fray: float = 0.0
var can_splice: bool = false
## How fast glands swell at this cable.
var acid_rate: float = 1.0
## Bends since the last piton from which the cable cracks, 0 for never.
var brittle: int = 0
## Bags the runner takes up on one trip, and tiles the tone of the tuning hammer carries.
var runner: int = 0
var fork: float = 0.0
## Pieces of the rigging he has, see RigTable.
var rig: int = 0
var relics: PackedInt32Array = PackedInt32Array()


static func from_levels(
	levels: Dictionary, found: PackedInt32Array, cable_type: int = CableTable.LINE, shift: int = 0
) -> Loadout:
	var gear: Loadout = Loadout.new()
	gear.relics = found.duplicate()
	gear.cable = cable_type
	gear.cable_length = _stat(levels, UpgradeTable.CABLE) * CableTable.LENGTH[cable_type]
	gear.drill_power = int(_stat(levels, UpgradeTable.DRILL))
	gear.air_ticks = int(_stat(levels, UpgradeTable.TANK) * float(TICKS_PER_SECOND))
	gear.bag_size = int(_stat(levels, UpgradeTable.BAG))
	gear.lamp_radius = _stat(levels, UpgradeTable.LAMP)
	gear.reel_speed = _stat(levels, UpgradeTable.WINCH)
	gear.corner_friction = UpgradeTable.FRICTION[level_of(levels, UpgradeTable.WINCH)]
	gear.pitons = int(_stat(levels, UpgradeTable.PITONS)) + CableTable.PITONS[cable_type]
	gear.dynamite = int(_stat(levels, UpgradeTable.DYNAMITE))
	gear.sheath = CableTable.ARMOR[cable_type]
	gear.heat_rate = UpgradeTable.HEATING[level_of(levels, UpgradeTable.CABLE)]
	gear.heat_rate *= CableTable.HEAT[cable_type]
	gear.runner = int(_stat(levels, UpgradeTable.RUNNER))
	gear.fork = _stat(levels, UpgradeTable.FORK)
	gear.rig = RigTable.level_of(levels)
	gear.pitons += RigTable.IRONS[gear.rig]
	gear.corner_friction *= CableTable.BEND[cable_type]
	gear.stretch = CableTable.STRETCH[cable_type]
	gear.saw_power = CableTable.SAW[cable_type]
	gear.weight = CableTable.WEIGHT[cable_type]
	gear.lift = CableTable.LIFT[cable_type]
	gear.grip = CableTable.GRIP[cable_type]
	gear.fray = CableTable.FRAY[cable_type]
	gear.can_splice = CableTable.SPLICE[cable_type] == 1
	gear.acid_rate = CableTable.ACID[cable_type]
	gear.brittle = CableTable.BRITTLE[cable_type]
	if shift >= ShiftTable.BRITTLE and gear.brittle == 0:
		gear.brittle = ShiftTable.BRITTLE_BENDS
	if shift >= ShiftTable.RUSTY_WINCH:
		gear.corner_friction *= ShiftTable.RUSTY_BENDS
	gear.value_multiplier = ShiftTable.pay(shift)
	gear._apply_relics()
	return gear


func has_relic(relic: int) -> bool:
	return relics.has(relic)


## The changes of the kit that stand in the records of relics and patents.
func _apply_relics() -> void:
	for relic: int in relics:
		var changes: Array = RelicTable.record(relic).get("gear", [])
		for change: Array in changes:
			_change(change)
	if has_relic(PatentTable.LONGDRUM):
		bag_size = mini(bag_size, PatentTable.DRUM_BAG)


## name, factor, plus. A yes or no is set by any change.
func _change(change: Array) -> void:
	var stat: StringName = str(change[0])
	var factor: float = change[1]
	var plus: float = change[2]
	var now: Variant = get(stat)
	if now is bool:
		set(stat, true)
	elif now is int:
		var whole: int = now
		set(stat, int(float(whole) * factor + plus))
	elif now is float:
		var number: float = now
		set(stat, number * factor + plus)


## Level of an upgrade line in a levels dictionary (missing or broken entries are 0).
static func level_of(levels: Dictionary, id: StringName) -> int:
	var raw: Variant = levels.get(String(id), levels.get(id, 0))
	if raw is int or raw is float:
		var number: float = raw
		return clampi(int(number), 0, UpgradeTable.max_level(id))
	return 0


## Ticks the winch needs per tile with this many corners on the cable.
func reel_ticks(corners: int) -> int:
	var speed: float = reel_speed / (1.0 + corner_friction * float(corners))
	return maxi(ceili(float(TICKS_PER_SECOND) / speed), 2)


static func _stat(levels: Dictionary, id: StringName) -> float:
	return UpgradeTable.value(id, level_of(levels, id))
