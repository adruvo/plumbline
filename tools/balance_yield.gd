extends SceneTree
## Money per minute in the mines of the layers 2 to 5 with fixed lines used well, badly and never,
## on the same mines with the same gear: nobody buys anything and nobody goes through the next
## door. See docs/rigging.md.
## Run: tools\balance.cmd yield [mines] [layer 2-5, 0 all] [use, -1 all]
## Use: 0 never, 1 well, 2 badly, 3 in mines that know nothing of it, no lodes either.

const MINUTES: int = 8
const FIRST_LAYER: int = 2
const NAMES: PackedStringArray = ["never", "well", "badly", "bare"]
const BARE: int = 3
## What a miner owns in the middle of each layer.
const KITS: Array[Dictionary] = [
	{"cable": 3, "drill": 2, "tank": 2, "bag": 2, "lamp": 1, "winch": 1, "pitons": 1, "rig": 1},
	{
		"cable": 3,
		"drill": 3,
		"tank": 3,
		"bag": 2,
		"lamp": 2,
		"winch": 2,
		"grease": 1,
		"boots": 1,
		"pitons": 1,
		"runner": 1,
		"rig": 2
	},
	{
		"cable": 4,
		"drill": 4,
		"tank": 4,
		"bag": 3,
		"lamp": 2,
		"winch": 3,
		"grease": 2,
		"boots": 2,
		"pitons": 2,
		"jacket": 1,
		"runner": 1,
		"rig": 3
	},
	{
		"cable": 2,
		"drill": 5,
		"tank": 4,
		"bag": 4,
		"lamp": 3,
		"winch": 4,
		"grease": 2,
		"boots": 2,
		"pitons": 2,
		"jacket": 2,
		"runner": 2,
		"fork": 1,
		"rig": 3
	}
]
const DOORS: PackedInt32Array = [Tiles.SEAL, Tiles.GATE, Tiles.LOCK]


class Shift:
	extends Career
	var layer: int = FIRST_LAYER

	func _shop() -> Array[StringName]:
		return []

	func play(career_seed: int) -> void:
		profile.levels = KITS[layer - FIRST_LAYER].duplicate()
		profile.first_dives = TaleTable.OPENINGS
		profile.deepest_layer = layer
		profile.tales_told = PackedInt32Array(TaleTable.FIRST)
		profile.tales_known = PackedInt32Array(TaleTable.FIRST)
		var seeds: SimRng = SimRng.new(career_seed)
		var budget: int = MINUTES * 60 * Loadout.TICKS_PER_SECOND
		while total_ticks < budget:
			var sim: MineSim = open_mine(seeds)
			for at: int in sim.world.tiles.size():
				if DOORS.has(sim.world.tiles[at]):
					sim.world.tiles[at] = Tiles.BEDROCK
			if layer > FIRST_LAYER:
				sim.begin_at_station(layer - FIRST_LAYER)
			var bot: MineBot = _player()
			bot.rigs = rigs
			play_descent(sim, bot, budget - total_ticks)

	func per_minute() -> float:
		var money: int = 0
		for sum: int in income:
			money += sum
		return float(money) / minutes()


func _init() -> void:
	var numbers: Array[int] = [24, 0, -1]
	var at: int = 0
	for raw: String in OS.get_cmdline_user_args():
		if raw.is_valid_int() and at < numbers.size():
			numbers[at] = raw.to_int()
			at += 1
	for layer: int in range(FIRST_LAYER, FIRST_LAYER + KITS.size()):
		if numbers[1] != 0 and numbers[1] != layer:
			continue
		var base: PackedFloat32Array = PackedFloat32Array()
		for use: int in NAMES.size():
			if numbers[2] >= 0 and numbers[2] != use:
				continue
			var found: PackedFloat32Array = _measure(numbers[0], layer, use)
			base = found if base.is_empty() else base
			print("   against the first: %s" % _against(found, base))
	quit(0)


func _measure(count: int, layer: int, use: int) -> PackedFloat32Array:
	var shifts: Array[Shift] = []
	for number: int in count:
		var shift: Shift = Shift.new()
		shift.layer = layer
		shift.bare = use == BARE
		shift.rigs = RigCraft.Use.NONE if shift.bare else use as RigCraft.Use
		shifts.append(shift)
	BalancePool.run(func(who: int) -> void: shifts[who].play(who + 1), count)
	var found: PackedFloat32Array = PackedFloat32Array()
	var trips: int = 0
	var lost: int = 0
	var totals: Dictionary[String, int] = {}
	for shift: Shift in shifts:
		found.append(shift.per_minute())
		trips += shift.dives
		lost += shift.losses
		for key: String in shift.rigged:
			if not key.begins_with(RigRules.PAIR):
				var before: int = totals.get(key, 0)
				totals[key] = before + shift.rigged[key]
	var parts: PackedStringArray = PackedStringArray()
	for key: String in totals:
		parts.append("%s %.1f" % [key.trim_prefix("rig_"), float(totals[key]) / float(count)])
	print(
		(
			"LAYER %d %-6s %7.0f a minute (middle %.0f), %.1f trips, %.2f blackouts; %s"
			% [
				layer,
				NAMES[use],
				BalancePool.mean(found),
				BalancePool.middle(found),
				float(trips) / float(count),
				float(lost) / float(count),
				", ".join(parts)
			]
		)
	)
	return found


## The difference of the means, and how sure it is: mine by mine, one standard error.
static func _against(found: PackedFloat32Array, base: PackedFloat32Array) -> String:
	var mean: float = BalancePool.mean(base)
	var gaps: PackedFloat32Array = PackedFloat32Array()
	for at: int in found.size():
		gaps.append((found[at] - base[at]) / maxf(mean, 0.01) * 100.0)
	var middle: float = BalancePool.mean(gaps)
	var spread: float = 0.0
	for gap: float in gaps:
		spread += (gap - middle) * (gap - middle)
	var count: float = float(maxi(gaps.size(), 2))
	return "%+.1f %% (+-%.1f)" % [middle, sqrt(spread / (count - 1.0) / count)]
