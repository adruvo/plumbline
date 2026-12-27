class_name MineMusic
extends RefCounted
## What the music of MusicBook does while somebody digs: which theme belongs to the place he is
## in, how much of it is heard, and the danger over it. The tune is not there all the time:
## stretches with it, with a few far tones, with the bed alone and with nothing but the air of
## the layer follow each other (PLAN), because this is heard for hours. Plays, decides nothing.

## Seconds of one stretch, and what is heard in it: bed, tune, answer. Thirteen of them fit into
## no layer of any theme, so a stretch never starts at the same bar.
const STRETCH: float = 41.0
const PLAN: Array[Vector3] = [
	Vector3(1.0, 0.0, 0.0),
	Vector3(1.0, 1.0, 0.0),
	Vector3(0.8, 0.0, 0.0),
	Vector3(0.9, 0.0, 1.0),
	Vector3(0.0, 0.0, 0.0),
	Vector3(1.0, 0.9, 0.7),
	Vector3(0.7, 0.0, 0.0),
	Vector3(0.0, 0.0, 0.8),
	Vector3(1.0, 1.0, 0.0),
	Vector3(0.6, 0.0, 0.0),
	Vector3(0.0, 0.0, 0.0),
	Vector3(1.0, 0.0, 0.9),
	Vector3(0.9, 0.8, 0.0),
]
## Seconds he has to be in another place until the music follows, and how long it changes.
const PATIENCE: float = 1.2
const CHANGE: float = 4.5
## Seconds the winch has to pull before the way home is heard.
const PULLS: float = 0.8
## Seconds without any music after a blackout.
const SILENCE: float = 5.0
const LOW_AIR: float = 0.3
## Heat, wear or strain of the cable from which it is heard.
const STRAINED: float = 0.6

var _clock: float = 0.0
var _place: StringName = &""
var _waited: float = 0.0
var _pulling: float = 0.0
## Seconds since a blackout.
var _ended: float = 0.0


## The theme of a place. In a lower hall it stays that of the layer above, there is no yard.
static func theme_of(sim: MineSim, sees_the_heart: bool) -> StringName:
	if sim.carries_heart or sees_the_heart:
		return MusicBook.HEART
	if sim.cell.y <= MineWorld.SURFACE_ROW + 1:
		return MusicBook.YARD
	return MusicBook.MINE[clampi(MineWorld.layer_of(sim.cell.y), 1, MusicBook.MINE.size()) - 1]


## Air that runs out, a cable that gives up, something that hunts him: 0 to 1 each, in the
## layers of MusicBook.danger.
static func danger(sim: MineSim) -> Dictionary[StringName, float]:
	var levels: Dictionary[StringName, float] = {&"air": 0.0, &"strain": 0.0, &"hunter": 0.0}
	if sim.at_base() or sim.state != MineSim.State.PLAYING:
		return levels
	levels[&"air"] = clampf((LOW_AIR - sim.air_fraction()) / LOW_AIR * 1.6, 0.0, 1.0)
	if not sim.cable_cut:
		var worst: float = maxf(maxf(sim.heat, sim.fray), maxf(sim.tension, sim.strand.stress))
		levels[&"strain"] = clampf((worst - STRAINED) / (1.0 - STRAINED) * 1.4, 0.0, 1.0)
	for beast: MineHunter in HunterPack.both(sim):
		if beast.mood == MineHunter.Mood.SEEK:
			levels[&"hunter"] = maxf(levels[&"hunter"], 0.7)
		elif beast.hunts():
			levels[&"hunter"] = 1.0
	return levels


## How loud the layers of a theme are in a stretch, with this much danger and on the way home.
static func levels(
	stretch: int, worst: float, home: float, hooked: bool = false
) -> Dictionary[StringName, float]:
	var plan: Vector3 = PLAN[posmod(stretch, PLAN.size())]
	# Danger wants room, and nobody hums a tune with his last air.
	var calm: float = 1.0 - 0.85 * worst
	return {
		&"bed": maxf(plan.x, 0.7 * home) * (1.0 - 0.35 * worst),
		&"tune": plan.y * calm * (1.0 - 0.6 * home),
		&"answer": plan.z * calm,
		&"home": home * (1.0 - 0.5 * worst),
		&"pull": 1.0 if hooked else 0.0,
	}


## Share of all time in which a layer is meant to be heard.
static func share_of(layer: int) -> float:
	var heard: int = 0
	for plan: Vector3 in PLAN:
		heard += 1 if plan[layer] > 0.0 else 0
	return float(heard) / float(PLAN.size())


## Every frame of a descent.
func listen(delta: float, sim: MineSim, sees_the_heart: bool, playing: bool) -> void:
	_clock += delta
	var wanted: StringName = theme_of(sim, sees_the_heart)
	_waited = _waited + delta if wanted != _place else 0.0
	if _place == &"" or _waited > PATIENCE:
		_place = wanted
		_waited = 0.0
	Audio.music.play(_place, CHANGE)
	var pulls: bool = playing and sim.reeling and sim.cargo_count() > 0 and not sim.at_base()
	_pulling = minf(_pulling + delta, PULLS * 2.0) if pulls else maxf(_pulling - delta, 0.0)
	var threat: Dictionary[StringName, float] = danger(sim)
	var worst: float = 0.0
	for kind: StringName in threat:
		worst = maxf(worst, threat[kind])
	var home: float = 1.0 if _pulling >= PULLS else 0.0
	var stretch: int = int(_clock / STRETCH)
	Audio.music.set_levels(levels(stretch, worst, home, sim.carries_heart))
	Audio.music.shade(MusicBook.DANGER, threat)


## The descent is over. A win goes on into the ending; after a blackout it is still for a while,
## then the yard is there again, without a tune.
func end(delta: float, won: bool) -> void:
	if won:
		rest(MusicBook.ENDING, 0.0)
		return
	if _ended <= 0.0:
		Audio.music.stop(1.4)
	_ended += delta
	if _ended > SILENCE:
		rest(MusicBook.YARD, STRETCH, 6.0)


## In the menu, and on the last page of a descent.
static func rest(theme: StringName, seconds: float, fade: float = 2.5) -> void:
	Audio.music.play(theme, fade)
	Audio.music.shade(MusicBook.DANGER, {&"air": 0.0, &"strain": 0.0, &"hunter": 0.0})
	if theme == MusicBook.ENDING:
		Audio.music.set_levels({&"bed": 1.0, &"tune": 1.0, &"strings": 1.0})
		return
	# A player who opens the game hears the tune first.
	Audio.music.set_levels(levels(int(seconds / STRETCH) + 1, 0.0, 0.0))
