class_name TimelineCareer
extends Career
## A bot career that notes the minute at which every new rule, tool, enemy or place is met first,
## and what became of the slips on the board. For tools/balance_timeline.gd.

## The events that are something new the first time they happen, and what they are called.
const FIRSTS: Dictionary[MineSim.Ev, String] = {
	MineSim.Ev.TAUT: "the end of the cable",
	MineSim.Ev.ROCK_HIT: "falling rock",
	MineSim.Ev.GAS: "gas",
	MineSim.Ev.CUT: "a cut",
	MineSim.Ev.PITON_SET: "a piton",
	MineSim.Ev.BOOM: "dynamite",
	MineSim.Ev.RIFT: "the rift",
	MineSim.Ev.KNOCK: "knocking",
	MineSim.Ev.HAUL: "something heavy",
	MineSim.Ev.LANDING: "Slate Landing",
	MineSim.Ev.RUNNER: "the runner at work",
	MineSim.Ev.OFFER: "two relics",
	MineSim.Ev.HEAT_WARN: "a hot cable",
	MineSim.Ev.LAVA: "lava",
	MineSim.Ev.SCALD: "steam",
	MineSim.Ev.PULSE_WARN: "a pulse stone",
	MineSim.Ev.GRIPPED: "the grip of a magnet",
	MineSim.Ev.SPARK: "a spark vein",
	MineSim.Ev.HEAL: "rock that heals",
	MineSim.Ev.GLAND_WARN: "a gland",
	MineSim.Ev.VALVE_SHUT: "a valve",
	MineSim.Ev.POCKET: "a bed that answers",
	MineSim.Ev.ORDER_DONE: "an order",
	MineSim.Ev.HEART_TAKEN: "the heart",
}

const WATCHED: PackedStringArray = [
	"beat_",
	"ride_",
	"eel_",
	"heart_",
	"held_",
	"still_",
	"missed_",
	"pair_",
	"stitches",
	"melted",
	"mole_dug",
	"stake",
	"pack"
]

## Minute of every first.
var seen: Dictionary[String, float] = {}
## By kind of JobTable: slips offered, taken and done, coins paid, and ticks on the way with them.
var hung: PackedInt32Array = _zeros()
var took: PackedInt32Array = _zeros()
var done: PackedInt32Array = _zeros()
var paid: PackedInt32Array = _zeros()
var spent: PackedInt32Array = _zeros()
## Trips with the same kind of job as the one before.
var repeated: int = 0
var gap_end: String = ""
## How the beasts were beaten, what they did to each other and what was at stake, by counter of
## MineSim.tally.
var beasts: Dictionary[String, int] = {}

## Ticks with a heart on the cable, and of every mine its nature, its ticks, those with the heart on
## the cable, those of what is done in this mine only, and the purse at its end.
var hanging: int = 0
var mines: Array[PackedInt32Array] = []

## Every time he hooks a heart: how many hang already, nature of the mine, and what cost him the
## heart, "" for nothing.
var tries: Array[Dictionary] = []

## Where and how every mine ended that ended in the dark.
var ends: PackedStringArray = PackedStringArray()

## The cable and the drill of the trip in which he got from one winch to the next, or up with the
## heart: the least there was by the row of the winch it began at, only in mines that are journeys.
var poorest: Dictionary[int, Vector2i] = {}

var _cut: String = ""
var _trip: Vector2i = Vector2i(-1, -1)
var _last: int = JobTable.NONE
var _slip: JobSlip
var _from: int = 0
var _kit: Vector2i = Vector2i.ZERO


func play_descent(sim: MineSim, bot: MineBot, budget: int) -> void:
	var before: Vector2i = Vector2i(total_ticks, hanging)
	_from = sim.anchor.y
	super(sim, bot, budget)
	var own: int = sim.tally.get("journey_ticks", 0)
	mines.append(
		PackedInt32Array(
			[sim.world.nature, total_ticks - before.x, hanging - before.y, own, profile.money]
		)
	)
	for key: String in sim.tally:
		for start: String in WATCHED:
			if key.begins_with(start):
				beasts[key] = beasts.get(key, 0) + sim.tally[key]


func _on_lost(sim: MineSim) -> void:
	if tries.is_empty():
		return
	var last: Dictionary = tries[-1]
	var why: String = ""
	var held: int = sim.tally.get("heart_held", 0)
	var strained: int = sim.tally.get("heart_strained", 0)
	if held > last["held"]:
		why = "held by a beast"
	elif strained > last["strained"]:
		why = "strain"
	else:
		for event: Vector4i in sim.events:
			if event.x != MineSim.Ev.HEART_LOST and event.x != MineSim.Ev.HEART_TAKEN:
				why += " " + str(MineSim.Ev.keys()[event.x]).to_lower()
	last["why"] = "%s at row %d" % [why.strip_edges(), sim.cell.y]


## A trip that got him further says that its kit was enough.
func _note_kit(sim: MineSim) -> void:
	if sim.anchor.y > _from or sim.state == MineSim.State.WON:
		if sim.tally.has(Journey.EXPEDITION):
			var had: Vector2i = poorest.get(_from, _kit)
			poorest[_from] = had.min(_kit)
		_from = sim.anchor.y
	if sim.at_base():
		_kit = Vector2i(profile.level(UpgradeTable.CABLE), profile.level(UpgradeTable.DRILL))


static func _zeros() -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	list.resize(JobTable.COUNT)
	return list


## Every time without anything new that is longer than this: how long, when it ended and with what.
func gaps(least: float, until: float = INF) -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray()
	var before: float = 0.0
	for name: String in seen:
		if seen[name] > until:
			break
		if seen[name] - before > least:
			all.append("%.1f at %.0f before %s" % [seen[name] - before, seen[name], name])
		before = seen[name]
	return all


## The longest time without anything new before this minute. gap_end tells what ended it.
func longest_gap(until: float = INF) -> float:
	var most: float = 0.0
	var before: float = 0.0
	for name: String in seen:
		if before >= until:
			break
		if seen[name] - before > most:
			most = seen[name] - before
			gap_end = name
		before = seen[name]
	return most


func _meet(what: String, sim: MineSim) -> void:
	if not seen.has(what):
		seen[what] = float(total_ticks + sim.ticks) / float(Loadout.TICKS_PER_SECOND) / 60.0


func _on_event(sim: MineSim, event: Vector4i) -> void:
	super(sim, event)
	var kind: MineSim.Ev = event.x as MineSim.Ev
	if FIRSTS.has(kind):
		_meet(FIRSTS[kind], sim)
	match kind:
		MineSim.Ev.LAYER:
			_meet("layer %d" % event.w, sim)
		MineSim.Ev.ROOM:
			_meet("room %s" % RoomTable.IDS[event.w], sim)
		MineSim.Ev.HUNTER:
			_meet(
				"hunter %s" % TaleTable.id_of(TaleTable.hunter_of(MineHunter.kind_of(event.w))), sim
			)
		MineSim.Ev.ITEM:
			if event.w == RoomTable.Item.RUNNER or event.w == RoomTable.Item.FORK:
				_meet("tool %s" % ("runner" if event.w == RoomTable.Item.RUNNER else "hammer"), sim)
		MineSim.Ev.SURFACE:
			for id: StringName in UpgradeTable.IDS:
				if profile.level(id) > 0:
					_meet("part %s" % id, sim)
		MineSim.Ev.TWIST:
			_meet("twist %s" % TwistTable.LIST[event.w - TwistTable.FIRST]["id"], sim)
		MineSim.Ev.JOURNEY:
			_meet("journey %s" % Journey.Sign.keys()[event.w % Journey.STEP], sim)
			if event.w == Journey.Sign.SECOND and sim.journey.second != null:
				_meet("place %s" % JourneySecond.IDS[sim.journey.second.kind()], sim)
		MineSim.Ev.JOB:
			_on_job(sim, event.w)
		MineSim.Ev.HEART_TAKEN:
			var held: int = sim.tally.get("heart_held", 0)
			var strained: int = sim.tally.get("heart_strained", 0)
			tries.append(
				{
					"hung": sim.gifts.size(),
					"nature": sim.world.nature,
					"held": held,
					"strained": strained,
					"why": ""
				}
			)
		MineSim.Ev.HEART_LOST:
			_on_lost(sim)
		MineSim.Ev.CUT:
			var with: PackedStringArray = PackedStringArray()
			for other: Vector4i in sim.events:
				if other.x != MineSim.Ev.CUT:
					with.append(str(MineSim.Ev.keys()[other.x]).to_lower())
			_cut = "%s at row %d" % [" ".join(with), sim.cell.y]
		MineSim.Ev.BLACKOUT:
			var why: String = "after %s" % _cut if sim.cable_cut else "on the cable"
			ends.append(
				"%s row %d %s" % [NatureTable.IDS[sim.world.nature].left(4), sim.cell.y, why]
			)


func _on_job(sim: MineSim, sign: int) -> void:
	if sign == JobRules.Sign.PAID:
		done[sim.board.last] += 1
		paid[sim.board.last] += sim.board.last_pay


func _watch(sim: MineSim) -> void:
	_note_kit(sim)
	hanging += 1 if sim.carries_heart else 0
	if sim.ticks == 1:
		_meet("mine %s" % NatureTable.IDS[natures[natures.size() - 1]], sim)
	if sim.at_base():
		return
	var slip: JobSlip = sim.board.job()
	var trip: Vector2i = Vector2i(descents, sim.tales.trip)
	if trip != _trip and slip != null and slip == _slip:
		# He came in at another winch and goes on with it.
		_trip = trip
	if trip != _trip and (sim.board.built or slip == null):
		_trip = trip
		_leave_with(sim, slip)
		_slip = slip
	if slip != null:
		spent[slip.kind] += 1


## He leaves the winch: what hung there, and what he has with him.
func _leave_with(sim: MineSim, slip: JobSlip) -> void:
	for one: JobSlip in sim.board.slips:
		hung[one.kind] += 1
	if slip == null:
		_last = JobTable.NONE
		return
	took[slip.kind] += 1
	repeated += 1 if slip.kind == _last else 0
	_last = slip.kind
	_meet("job %s" % JobTable.id_of(slip.kind), sim)
