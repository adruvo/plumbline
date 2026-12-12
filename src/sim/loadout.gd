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
var walk_ticks: int = 9
var pitons: int = 0
var dynamite: int = 0
var scanner_radius: float = 0.0
var sheath: int = 0
var value_multiplier: float = 1.0
var air_drain: float = 1.0
var gas_proof: bool = false


static func from_levels(levels: Dictionary, relics: PackedInt32Array) -> Loadout:
	var gear: Loadout = Loadout.new()
	gear.cable_length = _stat(levels, UpgradeTable.CABLE)
	gear.drill_power = int(_stat(levels, UpgradeTable.DRILL))
	gear.air_ticks = int(_stat(levels, UpgradeTable.TANK) * float(TICKS_PER_SECOND))
	gear.bag_size = int(_stat(levels, UpgradeTable.BAG))
	gear.lamp_radius = _stat(levels, UpgradeTable.LAMP)
	gear.reel_speed = _stat(levels, UpgradeTable.WINCH)
	gear.corner_friction = _stat(levels, UpgradeTable.GREASE)
	gear.walk_ticks = int(_stat(levels, UpgradeTable.BOOTS))
	gear.pitons = int(_stat(levels, UpgradeTable.PITONS))
	gear.dynamite = int(_stat(levels, UpgradeTable.DYNAMITE))
	gear.scanner_radius = _stat(levels, UpgradeTable.SCANNER)
	gear.sheath = int(_stat(levels, UpgradeTable.SHEATH))
	if relics.has(RelicTable.LODESTONE):
		gear.value_multiplier = RelicTable.LODESTONE_VALUE
	if relics.has(RelicTable.SPOOL):
		gear.corner_friction *= RelicTable.SPOOL_FRICTION
	if relics.has(RelicTable.LUNG):
		gear.air_ticks = int(float(gear.air_ticks) * RelicTable.LUNG_AIR)
	if relics.has(RelicTable.BIT):
		gear.drill_power += RelicTable.BIT_POWER
		gear.air_drain = RelicTable.BIT_AIR_DRAIN
	gear.gas_proof = relics.has(RelicTable.CANARY)
	return gear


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
