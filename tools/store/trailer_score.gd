extends RefCounted
## The music of the trailer, written for it from the tune of the game (PLUMB in MusicBook): a line
## let down a long way and wound up again. One bar is 2.5 seconds, the same as a cut of the film.

const BAR: float = 2.5
const BARS: int = 16


static func theme() -> MusicTheme:
	var song: MusicTheme = MusicTheme.create(&"trailer", 45, MusicTheme.MINOR)
	song.tempo(96.0, 4.0)
	song.steps_per_bar = 16
	song.bar_count = BARS
	song.chords = [0, 0, 0, -2, 3, 3, -4, -2, -1, 0, -2, 3, -1, -4, 0, 0]
	song.loops = false
	song.loudness = 0.12
	song.room = 2.2
	song.layers = [
		MusicLayer.of(&"line", _line()),
		MusicLayer.of(&"drive", _drive()),
		MusicLayer.of(&"beat", _beat(), false),
	]
	return song


static func _part(voice: StringName, octave: int, gain: float, bars: Array[String]) -> MusicPart:
	return MusicPart.of(voice, octave, gain, PackedStringArray(bars))


static func _line() -> Array[MusicPart]:
	var tune: Array[String] = [
		"7! - - - - - - - 4 - - - 2 - - -",
		"3 - - - - - 2 - 0 - - - - - - -",
		"7! - - - 4 - 2 - 3 - - - 4 - - -",
		"7 - - - 4 - 1 - 2 - - - - - - -",
		"9! - - - 7 - 4 - 6 - - - 5 - 4 -",
		"2 - - - 3 - - - 1 - - - - - - -",
		"4! - - - 6 - - - 7 - - - 6 - 4 -",
		"2 - - - 4 - - - 6 - - - - - - -",
		"8! - - - 7 - 4 - 3 - - - 1 - - -",
		"7! - - - 9 - - - 11 - - - 9 - 7 -",
		"9 - - - 7 - - - 6 - - - 4 - - -",
		"10! - - - 9 - 7 - 6 - - - 7 - - -",
		"8 - - - 7 - - - 6 - - - 4 - - -",
		"9! - - - 7 - - - 4 - - - 6 - - -",
		"7! - - - - - - - 4 - - - 2 - - -",
		"0! - - - - - - - - - - - - - - -",
	]
	var high: Array[String] = []
	for bar: int in BARS:
		high.append(tune[bar] if bar in [9, 10, 11, 12, 13, 14, 15] else "")
	var pad: Array[String] = []
	for bar: int in BARS:
		pad.append("0+2+4 -*")
	return [
		_part(&"felt", 1, 0.6, tune).placed(0.1).wet(0.45),
		_part(&"bow", 1, 0.3, high).placed(-0.2).wet(0.5),
		_part(&"pad", 0, 0.22, pad).chordal().placed(0.0, 1.0).wet(0.4),
	]


static func _drive() -> Array[MusicPart]:
	var arp: Array[String] = ["", "0? . . . 2? . . . 4? . . . 2? . . ."]
	var bass: Array[String] = ["", ""]
	for bar: int in range(2, 14):
		arp.append("0 . 2? . 4 . 2? . 3 . 2? . 4 . 2? .")
		bass.append("0! . . 0 . . 0 . 0! . . 0 . . 2 .")
	arp.append("0 . 2 . 4 . 5 . 6 . 7? . . . . .")
	bass.append("0! - - - - - - - . . . . . . . .")
	arp.append("")
	bass.append("0! - - - - - - - - - - - . . . .")
	return [
		_part(&"pluck", 1, 0.3, arp).chordal().placed(0.35).wet(0.35),
		_part(&"bass", 0, 0.5, bass).chordal().wet(0.1),
	]


static func _beat() -> Array[MusicPart]:
	var kick: Array[String] = ["", "0? . . . . . . . 0? . . . . . . ."]
	var tick: Array[String] = ["", ""]
	var tom: Array[String] = ["", ". . . . . . . . . . . . 0 2 4! ."]
	for bar: int in range(2, 14):
		kick.append("0! . . . 0 . . . 0! . . . 0 . 0? .")
		tick.append(". . 0 . . . 0 0? . . 0 . . . 0 .")
		tom.append(". . . . . . . . . . . . 0 2 4 ." if bar % 4 == 1 else "")
	kick.append_array(["0! . . . . . . . . . . . . . . .", "0! . . . . . . . . . . . . . . ."])
	tick.append_array(["", ""])
	tom.append_array(["", "0! . . . . . . . . . . . . . . ."])
	return [
		_part(&"thump", 0, 0.9, kick).wet(0.12),
		_part(&"tick", 0, 0.3, tick).wet(0.2),
		_part(&"tom", 0, 0.6, tom).wet(0.4),
	]
