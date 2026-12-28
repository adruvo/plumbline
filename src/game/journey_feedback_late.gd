class_name JourneyFeedbackLate
extends RefCounted
## What is seen and heard of the moulds of the Burning mine and of the drums of the Living one.
## Static functions, called by JourneyFeedback.

const FIRE: Color = Color("ffa040")
const NERVE: Color = Color("74e4b8")
const HEART: Color = Color("ff7068")
const BRASS: Color = JourneyFeedback.BRASS
## Pitch of the drums: left, right, down.
const TONES: PackedFloat32Array = [1.0, 1.26, 0.8]


static func handle(sign: int, number: int, center: Vector2, to: MineFeedback) -> void:
	if to.sim.journey is JourneyForge:
		_forge(sign, number, center, to)
	else:
		_ear(sign, number, center, to)


static func _forge(sign: int, number: int, center: Vector2, to: MineFeedback) -> void:
	match sign:
		Journey.Sign.POURS:
			Audio.play_sfx(&"pour")
			to.view.debris.sparks(center, 5, Vector2.UP, BRASS)
		Journey.Sign.COOLS:
			Audio.play_sfx_pitched(&"hiss", 1.0, -16.0)
			to.view.debris.dust(center, 3, JourneyFeedback.STONE, Vector2.UP * 16.0, 8.0)
		Journey.Sign.BURNS:
			Audio.play_sfx_pitched(&"hiss", 0.8, -4.0)
			to.hurt(center, FIRE)
			to.say(center, "JOURNEY_BURNS", Palette.negative())
		Journey.Sign.FILLS:
			Audio.play_sfx_pitched(&"mould", 0.9 + 0.04 * float(number), -5.0)
			to.view.debris.sparks(center, 4, Vector2.UP, FIRE)
		Journey.Sign.CASTS:
			Audio.play_sfx_pitched(&"cast", 1.0 + 0.03 * float(number), -3.0)
			to.view.debris.sparks(center, 16, Vector2.UP, FIRE)
			to.view.moments.wave(center, FIRE, 0.8, 1.2)
		Journey.Sign.SPILLS:
			Audio.play_sfx_pitched(&"hiss", 0.9, -6.0)
			to.view.debris.dust(center, 10, JourneyFeedback.STONE, Vector2.UP * 20.0, 14.0)
			to.say(center, "JOURNEY_SPILLS", BRASS)
		Journey.Sign.CRACK:
			Audio.play_sfx_pitched(&"wall_crack", 1.3, -8.0)
			to.view.debris.dust(center, 6, JourneyFeedback.OCHRE, Vector2.UP * 10.0, 8.0)
		Journey.Sign.TUG when number == 1:
			Audio.play_sfx_pitched(&"wobble", 1.5, -5.0)
			to.say(center, "JOURNEY_FLARE", BRASS)
		Journey.Sign.TUG:
			Audio.play_sfx_pitched(&"surge", 1.5, -8.0)
		Journey.Sign.OPENS:
			if to.sim.journey.is_hall(number):
				Audio.play_sfx(&"surge")
				JourneyFeedback.announce("JOURNEY_FORGE_OPEN", "JOURNEY_FORGE_OPEN_SUB", to)
			else:
				Audio.play_sfx_pitched(&"surge", 1.2, -4.0)
				JourneyFeedback.opened(number, center, to)


static func _ear(sign: int, number: int, center: Vector2, to: MineFeedback) -> void:
	match sign:
		Journey.Sign.KNOCKS:
			var way: JourneyEar = to.sim.journey
			var place: int = way.place_at(Vector2i(center / MineFeedback.CELL))
			if to.sim.carries_heart or place == JourneyEar.PACE:
				Audio.play_sfx_pitched(&"thump", 1.0, -3.0)
				return
			var side: int = way.row.sides[clampi(number - 1, 0, way.row.many() - 1)]
			Audio.play_sfx_pitched(&"drum", TONES[side], -2.0)
			to.view.journey.things.ring(place, side)
			to.view.moments.wave(center, HEART, 0.5, 0.9)
		Journey.Sign.DRUMS when number > 3:
			Audio.play_sfx_pitched(&"drum", TONES[number - 4], -2.0)
			to.view.journey.things.ring(to.sim.journey.place_at(to.sim.cell), number - 4)
			to.view.moments.wave(center, HEART, 0.5, 0.9)
		Journey.Sign.DRUMS:
			Audio.play_sfx_pitched(&"drum", TONES[clampi(number, 0, 2)] * 1.5, -5.0)
			to.view.journey.things.ring(to.sim.journey.place_at(to.sim.cell), clampi(number, 0, 2))
			to.view.debris.dust(center, 4, NERVE, Vector2.UP * 10.0, 8.0)
		Journey.Sign.ANSWERS:
			var pace: bool = to.sim.journey.place_at(to.sim.cell) == JourneyEar.PACE
			if pace:
				to.view.moments.wave(center, NERVE, 0.4, 0.7)
				return
			Audio.play_sfx_pitched(&"level", 1.0 + 0.06 * float(number), -5.0)
			to.view.moments.wave(center, NERVE, 0.8, 1.2)
			if to.sim.journey.is_hall(to.sim.journey.place_at(to.sim.cell)):
				Audio.play_sfx(&"lids")
		Journey.Sign.GARBLED:
			Audio.play_sfx_pitched(&"garble", 1.0, -4.0)
			to.say(center, "JOURNEY_GARBLED", BRASS)
		Journey.Sign.TUG when number == 3:
			Audio.play_sfx_pitched(&"wobble", 1.3, -8.0)
		Journey.Sign.TUG:
			Audio.play_sfx_pitched(&"garble", 0.8, -2.0)
			to.hurt(center, HEART)
			to.say(center, "JOURNEY_HEARD", Palette.negative())
		Journey.Sign.OPENS:
			if to.sim.journey.is_hall(number):
				Audio.play_sfx(&"lids")
				JourneyFeedback.announce("JOURNEY_EAR_OPEN", "JOURNEY_EAR_OPEN_SUB", to)
			else:
				Audio.play_sfx(&"lids")
				JourneyFeedback.opened(number, center, to)
