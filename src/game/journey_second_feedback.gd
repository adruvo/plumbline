class_name JourneySecondFeedback
extends RefCounted
## What is seen and heard of the second half of a place. Static functions, called by
## JourneyFeedback.

const BRASS: Color = JourneyFeedback.BRASS
const WATER: Color = JourneyFeedbackDeep.WATER
## Sounds of what is the same everywhere, as (name, pitch, volume): what comes, what he got, and
## what went wrong.
const SOUNDS: Dictionary[int, Array] = {
	Journey.Second.COMES: [&"wobble", 1.6, -8.0],
	Journey.Second.TAKES: [&"rock_land", 1.7, -8.0],
	Journey.Second.LOST: [&"clang", 0.7, -8.0],
	Journey.Second.TURNS: [&"wobble", 0.8, -6.0],
	Journey.Second.FAILS: [&"clang", 0.6, -4.0],
	Journey.Second.WARNS: [&"wobble", 1.3, -5.0],
	Journey.Second.MISSES: [&"splash", 1.2, -8.0],
	Journey.Second.LAYS: [&"pan", 1.1, -4.0],
	Journey.Second.SHOOTS: [&"swap", 1.3, -4.0],
}
const HITS: Dictionary[int, StringName] = {
	JourneySecond.Kind.THIEVES: &"rock_land",
	JourneySecond.Kind.SMALL_PANS: &"level",
	JourneySecond.Kind.DIVE: &"seat",
	JourneySecond.Kind.EEL: &"splash",
	JourneySecond.Kind.TIDE_BELLS: &"gong",
	JourneySecond.Kind.CANNON: &"crane",
	JourneySecond.Kind.LURE: &"crane",
	JourneySecond.Kind.PULSE: &"pole",
	JourneySecond.Kind.ODD_ONE: &"level",
	JourneySecond.Kind.INGOTS: &"crane",
	JourneySecond.Kind.ROLLING: &"level",
	JourneySecond.Kind.TOAD: &"rock_land",
	JourneySecond.Kind.PEARLS: &"level",
	JourneySecond.Kind.MARK: &"seat",
	JourneySecond.Kind.VOLLEY: &"swap",
	JourneySecond.Kind.TOWERS: &"seat",
	JourneySecond.Kind.CRATES: &"seat",
	JourneySecond.Kind.IN_STEP: &"seat",
	JourneySecond.Kind.ONE_SIDE: &"gong",
	JourneySecond.Kind.SLAG: &"mould",
	JourneySecond.Kind.LADLE: &"cast",
	JourneySecond.Kind.BELLOWS: &"mould",
	JourneySecond.Kind.EBB: &"rock_land",
	JourneySecond.Kind.ANVIL: &"hammer",
	JourneySecond.Kind.QUENCH: &"hiss",
	JourneySecond.Kind.PLUG: &"rock_land",
	JourneySecond.Kind.LIFT: &"seat",
	JourneySecond.Kind.NERVES: &"drum",
	JourneySecond.Kind.MEND: &"level",
	JourneySecond.Kind.FALSE_BEAT: &"level",
	JourneySecond.Kind.BLIND: &"swallow",
}
## Where one of these has a sound of its own for what happens, by kind and event.
const OWN: Dictionary[Vector2i, StringName] = {
	Vector2i(JourneySecond.Kind.SLAG, Journey.Second.COMES): &"mould",
	Vector2i(JourneySecond.Kind.LADLE, Journey.Second.COMES): &"mould",
	Vector2i(JourneySecond.Kind.LADLE, Journey.Second.MISSES): &"hiss",
	Vector2i(JourneySecond.Kind.BELLOWS, Journey.Second.SHOOTS): &"blow",
	Vector2i(JourneySecond.Kind.EBB, Journey.Second.WARNS): &"surge",
	Vector2i(JourneySecond.Kind.EBB, Journey.Second.LAYS): &"hiss",
	Vector2i(JourneySecond.Kind.ANVIL, Journey.Second.MISSES): &"hiss",
	Vector2i(JourneySecond.Kind.ANVIL, Journey.Second.TURNS): &"clang",
	Vector2i(JourneySecond.Kind.LIFT, Journey.Second.COMES): &"hiss",
	Vector2i(JourneySecond.Kind.PLUG, Journey.Second.SHOOTS): &"pour",
	Vector2i(JourneySecond.Kind.STILL, Journey.Second.COMES): &"eyes",
	Vector2i(JourneySecond.Kind.ECHO, Journey.Second.COMES): &"echo",
	Vector2i(JourneySecond.Kind.VALVES, Journey.Second.COMES): &"thump",
	Vector2i(JourneySecond.Kind.NERVES, Journey.Second.MISSES): &"garble",
	Vector2i(JourneySecond.Kind.FALSE_BEAT, Journey.Second.COMES): &"thump",
	Vector2i(JourneySecond.Kind.FALSE_BEAT, Journey.Second.TURNS): &"thump",
}


static func handle(value: int, center: Vector2, to: MineFeedback) -> void:
	var what: int = value % Journey.SECOND_STEP
	var number: int = value / Journey.SECOND_STEP
	var second: JourneySecond = to.sim.journey.second
	if second == null:
		# The last stroke: the floor says the rest.
		return
	match what:
		Journey.Second.BEGINS:
			JourneyFeedback.announce(second.key(), second.key() + "_TEXT", to)
			return
		Journey.Second.HIT:
			var tone: float = 1.0 + 0.05 * float(number)
			var hit: StringName = HITS.get(second.kind(), &"level")
			Audio.play_sfx_pitched(hit, tone, -3.0)
			to.view.debris.sparks(center, 9, Vector2.UP, BRASS)
			to.view.moments.wave(center, BRASS, 0.7, 1.0)
			return
		Journey.Second.RUNS:
			if second.kind() == JourneySecond.Kind.PEARLS:
				Audio.play_sfx_pitched(&"splash", 1.6, -10.0)
			elif (
				second.kind() == JourneySecond.Kind.EBB or second.kind() == JourneySecond.Kind.PLUG
			):
				Audio.play_sfx_pitched(&"surge", 1.0, -4.0)
			elif (
				second.kind() == JourneySecond.Kind.DIVE
				or second.kind() == JourneySecond.Kind.FLOOD
			):
				Audio.play_sfx_pitched(&"wheel", 1.3, -10.0)
				to.view.debris.dust(center, 3, WATER, Vector2.UP * 24.0, 8.0)
			else:
				Audio.play_sfx_pitched(&"pan", 1.7, -22.0)
			return
		Journey.Second.FAILS:
			to.hurt(center, BRASS)
			to.say(center, second.key() + "_FAILS", Palette.negative())
			to.place.failed(to)
		Journey.Second.MISSES when second.kind() == JourneySecond.Kind.CANNON:
			to.say(center, second.key() + "_FAILS", BRASS)
	var sound: Array = SOUNDS[what]
	var usual: StringName = sound[0]
	var called: StringName = OWN.get(Vector2i(second.kind(), what), usual)
	var pitch: float = sound[1]
	var loud: float = sound[2]
	Audio.play_sfx_pitched(called, pitch, loud)
