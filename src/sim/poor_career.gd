class_name PoorCareer
extends Career
## A career of somebody who plays badly (PoorMiner) and has only so much patience. He quits when
## one blow after the other hits him, when nothing new happens for too long, or when he stands
## somewhere and does not know what to do. The numbers are a guess about people, not a
## measurement of them: they are for comparing two versions of the game, not for a forecast.

enum Quit { NEVER, ANGRY, BORED, LOST }

const QUIT_IDS: PackedStringArray = ["never", "angry", "bored", "lost"]
## What a blow costs of his patience and what a joy gives back; it also heals with time.
const PATIENCE: float = 10.0
const BLACKOUT: float = 3.0
const CUT: float = 1.5
const HEART_SANK: float = 2.5
const EMPTY_TRIP: float = 1.0
const BOUGHT: float = 2.0
const NEW_LAYER: float = 4.0
const SOMETHING_NEW: float = 1.0
## A look down the shaft is no trip.
const SHORT_TRIP: int = 60 * 12
const HEAL_TICKS: int = 60 * 60 * 2
## Without anything new for this long he has seen it all.
const DULL_TICKS: int = 60 * 60 * 6
## So long in one place away from the winch, and he does not know what to do.
const LOST_TICKS: int = 60 * 45

var kind: PoorMiner.Kind = PoorMiner.Kind.SLOW
var quit: Quit = Quit.NEVER
var anger: float = 0.0
## What cost him his patience, by the names of the blows.
var blows: Dictionary[String, int] = {}
## The layer and the row he was in when he quit.
var quit_layer: int = 1
var quit_row: int = 0
var cuts: int = 0

var _news_at: int = 0
var _record: int = 0
var _sold: int = 0
## Since when he is away from the winch.
var _left_at: int = 0
var _still: Vector3i = Vector3i(-9, -9, 0)
var _healed_at: int = 0
var _seen: Dictionary[int, bool] = {}
## Ticks of this career before the descent he is on.
var _before: int = 0
var _seed: int = 1


static func of_kind(which: PoorMiner.Kind) -> PoorCareer:
	var career: PoorCareer = PoorCareer.new()
	career.kind = which
	career.lifts = which != PoorMiner.Kind.AIMLESS
	return career


func has_enough() -> bool:
	return quit != Quit.NEVER


func _player() -> MineBot:
	_before = total_ticks
	_seed += 1
	return PoorMiner.who(kind, _seed + descents)


## He buys what his kind buys: the careful order, the cheapest thing, or what feels safe.
func _shop() -> Array[StringName]:
	var bought: Array[StringName] = []
	if kind == PoorMiner.Kind.SLOW:
		bought = super()
	else:
		var wish: StringName = _wish()
		while not wish.is_empty():
			profile.buy(wish)
			bought.append(wish)
			wish = _wish()
	if not bought.is_empty():
		_enjoy(BOUGHT)
	return bought


func _wish() -> StringName:
	var first: Array[StringName] = []
	if kind == PoorMiner.Kind.AFRAID:
		first = [UpgradeTable.TANK, UpgradeTable.SHEATH, UpgradeTable.BEACON]
	elif kind == PoorMiner.Kind.GREEDY:
		first = [UpgradeTable.BAG, UpgradeTable.DRILL]
	for id: StringName in first:
		if profile.can_buy(id):
			return id
	var best: StringName = &""
	for id: StringName in UpgradeTable.IDS:
		if not profile.can_buy(id):
			continue
		if best.is_empty() or profile.next_cost(id) < profile.next_cost(best):
			best = id
	return best


func _now(sim: MineSim) -> int:
	return _before + sim.ticks


func _enjoy(joy: float) -> void:
	anger = maxf(anger - joy, 0.0)
	_news_at = -1


func _suffer(sim: MineSim, what: String, pain: float) -> void:
	var before: int = blows.get(what, 0)
	blows[what] = before + 1
	anger += pain
	if anger >= PATIENCE:
		_leave(sim, Quit.ANGRY)


func _leave(sim: MineSim, why: Quit) -> void:
	if quit != Quit.NEVER:
		return
	quit = why
	quit_layer = _layer(sim.cell.y) + 1 if sim.cell.y >= 0 else profile.deepest_layer
	quit_row = maxi(sim.max_depth, 0)


func _on_event(sim: MineSim, event: Vector4i) -> void:
	super(sim, event)
	match event.x:
		MineSim.Ev.BLACKOUT:
			_suffer(sim, "blackout", BLACKOUT)
		MineSim.Ev.CUT, MineSim.Ev.BURN, MineSim.Ev.FRAYED:
			cuts += 1
			_suffer(sim, "cut", CUT)
		MineSim.Ev.HEART_LOST:
			_suffer(sim, "heart", HEART_SANK)
		MineSim.Ev.SOLD:
			_sold += event.w
		MineSim.Ev.SURFACE:
			if _sold == 0 and _now(sim) - _left_at > SHORT_TRIP:
				_suffer(sim, "empty", EMPTY_TRIP)
			_sold = 0
		MineSim.Ev.LAYER, MineSim.Ev.STATION:
			_enjoy(NEW_LAYER)
		MineSim.Ev.RELIC, MineSim.Ev.TALE, MineSim.Ev.HAUL_HOME, MineSim.Ev.ITEM:
			_enjoy(SOMETHING_NEW)
		MineSim.Ev.ROOM:
			if not _seen.has(event.w):
				_seen[event.w] = true
				_enjoy(SOMETHING_NEW)


## Called every tick by the descent.
func _watch(sim: MineSim) -> void:
	var now: int = _now(sim)
	if sim.max_depth > _record + 4:
		_record = sim.max_depth
		_news_at = -1
	if _news_at < 0:
		_news_at = now
	if now - _healed_at > HEAL_TICKS:
		_healed_at = now
		anger = maxf(anger - 1.0, 0.0)
	if now - _news_at > DULL_TICKS:
		_leave(sim, Quit.BORED)
	var here: Vector2i = sim.cell
	if sim.at_base():
		_left_at = now
	if here != Vector2i(_still.x, _still.y) or sim.dig_cooldown > 0 or sim.at_base():
		_still = Vector3i(here.x, here.y, now)
	elif now - _still.z > LOST_TICKS:
		_leave(sim, Quit.LOST)
