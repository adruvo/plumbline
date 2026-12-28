class_name JourneyFeedbackDeep
extends RefCounted
## What is seen and heard of the tubs of the Drowned mine and of the magnets of the Iron one. Static
## functions, called by JourneyFeedback.

const WATER: Color = Color("9ce8f4")
const BLUE: Color = Color("74bcff")
const RED: Color = Color("ff7a64")
const BRASS: Color = JourneyFeedback.BRASS


static func handle(sign: int, number: int, center: Vector2, to: MineFeedback) -> void:
	if to.sim.journey is JourneyLocks:
		_locks(sign, number, center, to)
	else:
		_poles(sign, number, center, to)


static func _locks(sign: int, number: int, center: Vector2, to: MineFeedback) -> void:
	var cell: Vector2i = Vector2i(center / MineFeedback.CELL)
	match sign:
		Journey.Sign.WHEEL:
			Audio.play_sfx_pitched(&"wheel", 1.0, -6.0)
			to.view.journey.things.spin(cell, 0.9)
		Journey.Sign.JAM:
			Audio.play_sfx_pitched(&"clang", 0.8, -14.0)
			if to.sim.journey.is_hall(to.sim.journey.place_at(cell)):
				to.say(center, "JOURNEY_LOCK_FULL", WATER)
		Journey.Sign.BRAKE:
			Audio.play_sfx_pitched(&"clang", 1.1, -8.0)
			to.view.journey.things.spin(cell, 1.6)
			to.view.debris.sparks(center, 4, Vector2.UP, BRASS)
		Journey.Sign.PUSH:
			Audio.play_sfx_pitched(&"splash", 1.6, -16.0)
			to.view.debris.dust(center, 3, WATER, Vector2.UP * 14.0, 8.0)
		Journey.Sign.SEAT:
			Audio.play_sfx(&"seat")
			to.view.debris.dust(center, 18, WATER, Vector2.UP * 26.0, 18.0)
			to.view.moments.wave(center, BRASS, 0.8, 1.2)
		Journey.Sign.GATE:
			Audio.play_sfx(&"gate")
			to.view.debris.dust(center, 26, WATER, Vector2.UP * 20.0, 50.0)
			to.light_up(WATER, 0.2)
		Journey.Sign.TUG when number > 0:
			Audio.play_sfx_pitched(&"wobble", 1.2, -4.0)
			to.view.moments.wave(center, WATER, 0.7, 1.0)
			to.say(center, "JOURNEY_TUG", WATER)
		Journey.Sign.TUG:
			Audio.play_sfx_pitched(&"splash", 0.8, -4.0)
			to.view.debris.dust(center, 14, WATER, Vector2.UP * 40.0, 14.0)
		Journey.Sign.OPENS:
			if to.sim.journey.is_hall(number):
				Audio.play_sfx(&"gate")
				JourneyFeedback.announce("JOURNEY_LOCKS_OPEN", "JOURNEY_LOCKS_OPEN_SUB", to)
			else:
				JourneyFeedback.opened(number, center, to)


static func _poles(sign: int, number: int, center: Vector2, to: MineFeedback) -> void:
	match sign:
		Journey.Sign.POLE:
			Audio.play_sfx_pitched(&"pole", 1.15 if number > 0 else 0.9, -2.0)
			to.view.debris.sparks(center, 10, Vector2.UP, BLUE if number > 0 else RED)
			to.view.moments.wave(to.miner_center(), BLUE if number > 0 else RED, 0.7, 1.0)
		Journey.Sign.SWAP:
			Audio.play_sfx_pitched(&"swap", 1.0, -6.0)
		Journey.Sign.CLAMP:
			Audio.play_sfx_pitched(&"seat", 1.3 + 0.1 * float(number), -3.0)
			to.view.debris.sparks(center, 8, Vector2.UP, BRASS)
			to.view.moments.wave(center, BRASS, 0.6, 1.0)
		Journey.Sign.OPENS:
			if to.sim.journey.is_hall(number):
				JourneyFeedback.announce("JOURNEY_CRANE_OPEN", "JOURNEY_CRANE_OPEN_SUB", to)
			else:
				JourneyFeedback.opened(number, center, to)
		Journey.Sign.GRAB, Journey.Sign.SET_DOWN:
			Audio.play_sfx_pitched(&"crane", 1.1 if sign == Journey.Sign.GRAB else 0.85, -2.0)
			to.view.debris.dust(center, 12, JourneyFeedback.STONE, Vector2.UP * 16.0, 40.0)
		Journey.Sign.JAM:
			Audio.play_sfx_pitched(&"clang", 0.8, -12.0)
		Journey.Sign.TUG when number == 1 or number == 3:
			Audio.play_sfx_pitched(&"wobble", 0.9 if number == 1 else 1.3, -4.0)
			to.say(center, "JOURNEY_LEAN_RIGHT" if number == 1 else "JOURNEY_LEAN_LEFT", BRASS)
		Journey.Sign.TUG:
			Audio.play_sfx_pitched(&"clang", 1.0 if number == 4 else 0.6, -5.0)
			to.view.debris.sparks(center, 3 if number == 4 else 12, Vector2.UP, BRASS)
		Journey.Sign.SNATCH:
			Audio.play_sfx(&"crane")
			to.light_up(RED, 0.4)
			to.view.moments.wave(center, RED, 1.2, 1.6)
			JourneyFeedback.announce("JOURNEY_SNATCH", "JOURNEY_SNATCH_SUB", to)
